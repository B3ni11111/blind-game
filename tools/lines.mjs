// Which lines still have no recording (they are subtitles with a made-up mouth).
//   node tools/lines.mjs            how many, for each character
//   node tools/lines.mjs father     his lines, and the file each one is waiting for
//   node tools/lines.mjs father all also those that have a recording (to replace a voice)
//   node tools/lines.mjs story      all of the text in the order it is heard, into docs/temporary/all-the-text.md
//                                   (the order comes from the last `node tools/check.mjs`: run that first)
// Then: put the files in audio/voice/, run `node tools/gen_mouths.mjs`, and `godot --headless --path . --import`.
import fs from 'node:fs';
import { tmpdir } from 'node:os';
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
} else if (who === 'story') {
  story();
} else {
  for (const l of lines) if (l.who === who && (all || !l.recorded)) console.log(`${(l.id + '.mp3').padEnd(20)} ${l.recorded ? '* ' : '  '}${l.text}`);
}

// What the bot heard, chapter by chapter; after it what is only said when you do something else.
function story() {
  const names = ['The first click', 'The last lesson', 'The guest', 'Hide and seek', 'Supper', 'The wood', 'The fire', 'Her room', 'The house at night', 'The axe', 'The smoke', 'The rain'];
  const files = { school: 0, lesson: 1, guest: 2, cake: 4, supper: 4, wood: 5, hearth: 6, her_song: 7, records: 7, night: 8, knife: 9, smoke: 10, rain: 11 };
  const code = Object.keys(files).map(n => [files[n], fs.readFileSync(path.join(root, 'scripts/story', n + '.gd'), 'utf8')]);
  const rest = fs.readdirSync(path.join(root, 'scripts')).filter(n => n.endsWith('.gd') && n !== 'voice.gd').map(n => fs.readFileSync(path.join(root, 'scripts', n), 'utf8')).join('\n')
    + fs.readFileSync(path.join(root, 'scripts/story/stage.gd'), 'utf8');
  const heard = new Set();
  const row = (l) => `- **${l.who}**: ${l.text} \`${l.id}\``;
  const order = names.map((_, c) => {
    const log = path.join(tmpdir(), 'echo-check/logs', c + '.log');
    const said = [];
    if (!fs.existsSync(log)) { console.log('no log of chapter ' + c + ': run node tools/check.mjs first'); return said; }
    for (const m of fs.readFileSync(log, 'utf8').matchAll(/^\[(\w+)\] (.*?)\r?$/gm)) {
      const l = lines.find(l => l.who === m[1] && l.text === m[2]);
      if (l && !said.includes(l)) { said.push(l); heard.add(l.id); }
    }
    return said;
  });
  const left = lines.filter(l => !heard.has(l.id));
  const at = (l) => (code.find(([, text]) => text.includes(`"${l.id}"`)) ?? code.find(([, text]) => /\d$/.test(l.id) && text.includes(`"${l.id.replace(/\d+$/, '')}"`)))?.[0];
  const out = ['> Purpose: Every line of the game in the order it is heard, to go over together. Written by `node tools/lines.mjs story`; change the lines in `scripts/voice.gd`, not here.', ''];
  names.forEach((name, c) => {
    out.push(`## ${c}. ${name}`, '', ...order[c].map(row), '');
    const more = left.filter(l => at(l) === c);
    if (more.length) out.push('Only if you do something else, or wait:', '', ...more.map(row), '');
  });
  const loose = left.filter(l => at(l) === undefined);
  const named = (l) => rest.includes(`"${l.id}"`) || [rest, ...code.map(c => c[1])].some(t => t.includes(`"${l.id.replace(/\d+$/, '')}"`)); // ("f_warm" + "1")
  const used = loose.filter(named), never = loose.filter(l => !used.includes(l));
  if (used.length) out.push('## At any time', '', ...used.map(row), '');
  if (never.length) out.push('## Found by no name in the code (perhaps not used)', '', ...never.map(row), '');
  fs.writeFileSync(path.join(root, 'docs/temporary/all-the-text.md'), out.join('\n'));
  console.log(`${heard.size} heard, ${left.length - loose.length} only sometimes, ${used.length} at any time, ${never.length} by no name`);
}
