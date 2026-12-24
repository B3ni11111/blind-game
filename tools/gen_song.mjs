// The colours of a song: which note it is on and how loud, 20 times a second, so that the game can
// paint with it (scripts/song.gd). Run it again whenever audio/song.* is replaced:
//   node tools/gen_song.mjs
import { execFileSync } from 'node:child_process';
import { existsSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
const file = ['song.ogg', 'song.mp3', 'song.wav'].map((f) => join(audio, f)).find(existsSync);
const SR = 8000, RATE = 20, W = 480, LOW = 80, HIGH = 900;
const raw = execFileSync('ffmpeg', ['-v', 'error', '-i', file, '-ac', '1', '-ar', `${SR}`, '-f', 'f32le', '-'], { maxBuffer: 1 << 30 });
const x = new Float32Array(raw.buffer.slice(raw.byteOffset, raw.byteOffset + (raw.length & ~3)));
const rows = [];
for (let t = 0; t * SR / RATE + 2 * W < x.length; t++) {
	const i = Math.round(t * SR / RATE);
	let e = 0;
	for (let k = 0; k < W; k++) e += x[i + k] ** 2;
	let best = 0, lag = 0;
	for (let l = Math.floor(SR / HIGH); l <= SR / LOW; l++) {
		let s = 0, a = 0;
		for (let k = 0; k < W; k++) { s += x[i + k] * x[i + k + l]; a += x[i + k + l] ** 2; }
		const c = s / Math.sqrt(e * a + 1e-12);
		if (c > best + 0.02) { best = c; lag = l; }
	}
	rows.push([best > 0.6 && lag ? 69 + 12 * Math.log2(SR / lag / 440) : null, Math.sqrt(e / W)]);
}
const loudest = Math.max(...rows.map((r) => r[1]));
let note = rows.find((r) => r[0] !== null && r[1] > loudest * 0.15)?.[0] ?? 60;
const out = rows.map(([p, l]) => { // between the notes the last one hangs on, dying away
	if (p !== null && l > loudest * 0.1) note += (p - note) * 0.45;
	return [Math.round(note * 10) / 10, p !== null ? Math.round(Math.min(1, l / loudest) * 100) / 100 : 0];
});
const sung = out.filter((r) => r[1] > 0.15).map((r) => r[0]).sort((a, b) => a - b);
const at = (q) => sung[Math.floor(q * (sung.length - 1))];
writeFileSync(join(audio, 'song.json'), JSON.stringify({ about: 'made by tools/gen_song.mjs: [note, how loud], 20 a second', rate: RATE, low: at(0.05), high: at(0.95), notes: out }));
console.log(file, `${(x.length / SR).toFixed(1)}s`, 'from', at(0.05), 'to', at(0.95));
