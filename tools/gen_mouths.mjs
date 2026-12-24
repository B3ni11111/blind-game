// Listens to every recording and writes down what the game needs to know about it:
//   audio/voice/mouths.json  how open the mouth is while a line is said (0 = shut .. z = wide open)
//   audio/loudness.json      how loud every other sound is from moment to moment: what you hear is
//                            what you see, so the light of a sound rises and falls with it
// One character per 1/40 s. Run after adding or replacing any recording:
//   node tools/gen_mouths.mjs      (needs ffmpeg)
//
// Vowels open the mouth and are loud between 250 and 1100 Hz; s, f and sh are loud above that
// and are said with the teeth nearly closed, so only that band counts for a mouth.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const RATE = 40, AUDIO = path.join(import.meta.dirname, '..', 'audio');

/** Loudness (RMS) of a recording, one value per 1/40 s. */
function levels(file, hz, filter) {
  const r = spawnSync('ffmpeg', ['-v', 'error', '-i', file, '-ac', '1', '-ar', String(hz), ...(filter ? ['-af', filter] : []), '-f', 's16le', '-'], { maxBuffer: 1 << 28 });
  if (r.status) { console.error(file, String(r.stderr)); process.exitCode = 1; return []; }
  const s = new Int16Array(r.stdout.buffer, r.stdout.byteOffset, r.stdout.length >> 1), win = hz / RATE, e = [];
  for (let i = 0; i < s.length; i += win) { let a = 0; const n = Math.min(win, s.length - i); for (let k = 0; k < n; k++) a += s[i + k] ** 2; e.push(Math.sqrt(a / n)); }
  return e;
}
const write = m => m.map(v => Math.min(35, Math.round(v * 35)).toString(36)).join('');
const recordings = dir => fs.readdirSync(dir).filter(f => /\.(mp3|wav|ogg)$/.test(f)).sort();

const mouths = {};
for (const f of recordings(path.join(AUDIO, 'voice'))) {
  const e = levels(path.join(AUDIO, 'voice', f), 8000, 'highpass=f=250,lowpass=f=1100');
  const loud = [...e].sort((a, b) => a - b)[Math.floor(e.length * .93)] || 1;
  const m = e.map(v => Math.min(1, Math.max(0, v / loud - .06) ** .75));
  mouths[path.parse(f).name] = write(m.map((v, i) => .5 * v + .25 * (m[i - 1] ?? v) + .25 * (m[i + 1] ?? v)));
}
fs.writeFileSync(path.join(AUDIO, 'voice', 'mouths.json'), JSON.stringify(mouths, null, 1) + '\n');

const loudness = {};
for (const f of recordings(AUDIO)) {
  const e = levels(path.join(AUDIO, f), 16000), top = Math.max(1, ...e);
  loudness[path.parse(f).name] = write(e.map(v => v / top));
}
fs.writeFileSync(path.join(AUDIO, 'loudness.json'), JSON.stringify(loudness, null, 1) + '\n');
console.log(`${Object.keys(mouths).length} lines, ${Object.keys(loudness).length} sounds`);
