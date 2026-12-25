// Which lines still have no recording (they are subtitles with a made-up mouth).
//   node tools/lines.mjs            how many, for each character
//   node tools/lines.mjs father     his lines, and the file each one is waiting for
//   node tools/lines.mjs father all also those that have a recording (to replace a voice)
// Then: put the files in audio/voice/, run `node tools/gen_mouths.mjs`, and `godot --headless --path . --import`.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const source = fs.readFileSync(path.join(root, 'scripts/voice.gd'), 'utf8');
const lines = [...source.matchAll(/^\s*"([a-z0-9_]+)"\s*:\s*\[\s*"(\w+)"\s*,\s*"((?:[^"\\]|\\.)*)"/gm)]
  .map(([, id, who, text]) => ({ id, who, text: text.replace(/\\(.)/g, '$1'), recorded: fs.existsSync(path.join(root, 'audio/voice', id + '.mp3')) }));
const [who, all] = process.argv.slice(2);
if (!who) {
  for (const name of new Set(lines.map(l => l.who))) {
    const his = lines.filter(l => l.who === name), open = his.filter(l => !l.recorded);
    console.log(`${name.padEnd(10)} ${String(open.length).padStart(4)} of ${his.length} have no recording`);
  }
} else {
  for (const l of lines) if (l.who === who && (all || !l.recorded)) console.log(`${(l.id + '.mp3').padEnd(20)} ${l.recorded ? '* ' : '  '}${l.text}`);
}
