// What the game needs to know about the song (scripts/song.gd, scripts/trip.gd). Run it again
// whenever audio/song.* is replaced:
//   node tools/gen_song.mjs            (needs ffmpeg with rubberband and libvorbis; about a minute)
//
//  audio/song.json          which note it is on and how loud, 20 times a second: the game paints with it.
//                           (and if it is their mother's tune: every beat of it, and every note of the box)
//  audio/song_voice_1..5.ogg  the same song with more of her: she sings with herself, in four parts and
//                           an echo of angels, going round your head (for headphones). One verse pair,
//                           AGAIN[1]..AGAIN[0], that loops. They are made of her own voice and nothing
//                           else: audio/song_clean.* if there is one (the voice alone, on the same
//                           timeline as song.*), or else the song itself.
//  audio/song_band_1..3.ogg  what plays behind her (band.mjs), going round your head too: the box, the
//                           ground and the dripping, the notes that come from the future. It only knows
//                           their mother's tune: with any other song these three are silent.
//  audio/song_slow.ogg      all of them together, five times as long: slow motion (scripts/letters.gd)
import { execFile } from 'node:child_process';
import { existsSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import * as band from './band.mjs';
import { R, floats, hold, level, loudest, lowpass, pitches, read, resample, room, round, scale, stretch, sum, write } from './sound.mjs';

const AGAIN = [49.5, 17.64]; // s: the same as in scripts/song.gd
const SLOW = 0.2;            // the same as in scripts/letters.gd
const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
const find = (name) => ['ogg', 'mp3', 'wav'].map((k) => join(audio, `${name}.${k}`)).find(existsSync);

// --- The notes ---------------------------------------------------------------------------
const file = find('song');
const RATE = 20, AT = { rate: 8000 };
const clean = find('song_clean') ?? file, voiceRows = pitches(read(clean, AT)), rows = voiceRows; // (what she sings: nothing else has a colour of its own)
const OURS = band.knows(voiceRows);
const most = Math.max(...rows.map((r) => r[1]));
let note = rows.find((r) => r[0] !== null && r[1] > most * 0.15)?.[0] ?? 60;
const out = rows.map(([p, l]) => { // between the notes the last one hangs on, dying away
	if (p !== null && l > most * 0.1) note += (p - note) * 0.45;
	return [Math.round(note * 10) / 10, p !== null ? Math.round(Math.min(1, l / most) * 100) / 100 : 0];
});
const sung = out.filter((r) => r[1] > 0.15).map((r) => r[0]).sort((a, b) => a - b);
const at = (q) => sung[Math.floor(q * (sung.length - 1))];
writeFileSync(join(audio, 'song.json'), JSON.stringify({ about: 'made by tools/gen_song.mjs: [note, how loud], 20 a second', rate: RATE, low: at(0.05), high: at(0.95), notes: out,
	...(OURS && { beats: band.beats().map((s) => Math.round(s * 1000) / 1000), bells: band.bells().map(([s, m]) => [Math.round(s * 1000) / 1000, m]) }) }));
console.log(clean, 'from', at(0.05), 'to', at(0.95), OURS ? '| it is their mother' : '| the band does not know this one');

// --- The other voices --------------------------------------------------------------------
const N = Math.round((AGAIN[0] - AGAIN[1]) * R), START = Math.round(AGAIN[1] * R);
const top = Math.max(...voiceRows.map((r) => r[1]));
const first = Math.round(AGAIN[1] * RATE), frames = Math.round((AGAIN[0] - AGAIN[1]) * RATE);
// which semitone she is on; what lasts less than a tenth of a second belongs to its neighbour
let runs = [], last = 0;
for (let i = 0; i < frames; i++) {
	const [p, l] = voiceRows[first + i] ?? [null, 0];
	const n = p !== null && l > top * 0.08 ? Math.round(p) : last;
	if (!last && n) for (const r of runs) r.n = n;
	last = n;
	if (runs.length && runs.at(-1).n === n) runs.at(-1).to = i + 1; else runs.push({ n, from: i, to: i + 1 });
}
for (let i = 1; i < runs.length; i++) if (runs[i].to - runs[i].from < 3) { runs[i - 1].to = runs[i].to; runs.splice(i--, 1); }
for (let i = 1; i < runs.length; i++) if (runs[i].n === runs[i - 1].n) { runs[i - 1].to = runs[i].to; runs.splice(i--, 1); }
const noteAt = OURS ? (i) => band.note(AGAIN[1] + i / RATE) : (i) => runs.find((r) => i < r.to)?.n ?? runs.at(-1).n;
// the key: which of the 24 fits what she sings
const pcs = Array(12).fill(0);
for (let i = 0; i < frames; i++) pcs[noteAt(i) % 12] += voiceRows[first + i]?.[1] ?? 0;
const MAJOR = [6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88];
let key = 0, fits = -1e9;
for (let k = 0; k < 12; k++) { const s = MAJOR.reduce((a, v, i) => a + (v - 3.48) * pcs[(k + i) % 12], 0); if (s > fits) { fits = s; key = k; } }
// the chords: whatever holds what she sings, stays in the key, and does not change all the time
const NAMES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const HOME = { 0: 'M', 2: 'm', 4: 'm', 5: 'M', 7: 'M', 9: 'm' }, BORROWED = { 5: 'm', 8: 'M', 10: 'M' };
const chords = [];
for (let r = 0; r < 12; r++) for (const kind of ['M', 'm']) {
	const d = (r - key + 12) % 12, cost = HOME[d] === kind ? 0 : BORROWED[d] === kind ? 0.22 : 0.7;
	if (cost < 0.5) chords.push({ name: NAMES[r] + (kind === 'm' ? 'm' : ''), root: r, tones: [r, (r + (kind === 'M' ? 4 : 3)) % 12, (r + 7) % 12], cost });
}
const HOP = 5, hops = Math.floor(frames / HOP); // four a second
let score = chords.map(() => 0); const back = [];
for (let h = 0; h < hops; h++) {
	const here = chords.map((c) => { let s = -c.cost; for (let i = h * HOP; i < (h + 1) * HOP; i++) { const n = noteAt(i) % 12, l = (voiceRows[first + i]?.[1] ?? 0) / top; s += l * (c.tones.includes(n) ? (n === c.root ? 0.5 : 0.4) : -0.35); } return s; });
	const from = [], next = chords.map((_, j) => { let b = -1e9, w = 0; score.forEach((s, i) => { const v = s - (i === j ? 0 : 2.0); if (v > b) { b = v; w = i; } }); from.push(w); return b + here[j]; });
	back.push(from); score = next;
}
let j = score.indexOf(Math.max(...score)); const path = [];
for (let h = hops - 1; h >= 0; h--) { path[h] = chords[j]; j = back[h][j]; }
if (OURS) path.forEach((_, h) => { path[h] = band.chord(AGAIN[1] + (h + 0.5) * HOP / RATE); });
const chordAt = OURS ? (i) => band.chord(AGAIN[1] + i / RATE) : (i) => path[Math.min(hops - 1, Math.floor(i / HOP))];
// where nothing changes: [from, to, note, chord], and what the others sing there (semitones from her)
const parts = [];
for (let i = 0; i < frames; i++) { const n = noteAt(i), c = chordAt(i), p = parts.at(-1); if (p && p.n === n && p.c === c) p.to = i + 1; else parts.push({ from: i, to: i + 1, n, c }); }
const line = (lo, hi, start, tones) => { let was = null; return parts.map((p) => { let best = null; for (let s = lo; s <= hi; s++) if (tones(p.c).includes((p.n + s + 1200) % 12)) { const d = Math.abs(p.n + s - (was ?? p.n + start)); if (best === null || d < best[0]) best = [d, s]; } was = p.n + (best?.[1] ?? start); return best?.[1] ?? start; }); };
const HIGHER = line(3, 9, 4, (c) => c.tones), LOWER = line(-10, -3, -5, (c) => c.tones), FLOOR = line(-21, -10, -13, (c) => [c.root]);
console.log('key', NAMES[key], '| chords', path.map((c) => c.name ?? NAMES[c.root]).filter((c, i, a) => c !== a[i - 1]).join(' '));

const run = promisify(execFile);
const moved = {}; // semitones -> her voice, moved by as much, its own size
const need = [...new Set([0, 12, ...HIGHER, ...LOWER, ...FLOOR])];
const envelope = (x) => { const e = []; for (let i = 0; i + 441 < x.length; i += 441) { let s = 0; for (let k = 0; k < 441; k += 3) s += Math.abs(x[i + k]); e.push(s); } return e; };
async function move(s) {
	const af = s ? ['-af', `rubberband=pitch=${2 ** (s / 12)}:formant=preserved:pitchq=quality:transients=smooth:window=long`] : [];
	const { stdout } = await run('ffmpeg', ['-v', 'error', '-i', clean, ...af, '-ac', '1', '-ar', `${R}`, '-f', 'f32le', '-'], { maxBuffer: 1 << 30, encoding: 'buffer' });
	return floats(stdout);
}
const plain = moved[0] = await move(0), want = envelope(plain);
const todo = need.filter((s) => s);
await Promise.all([0, 1, 2, 3].map(async () => { while (todo.length) {
	const s = todo.pop(), x = await move(s), e = envelope(x);
	let lag = 0, best = -1; // (the filter may start late)
	for (let l = -12; l <= 12; l++) { let c = 0; for (let i = 20; i < want.length - 20; i++) c += want[i] * (e[i + l] ?? 0); if (c > best) { best = c; lag = l; } }
	const y = new Float32Array(plain.length);
	for (let i = 0; i < y.length; i++) y[i] = x[i + lag * 441] ?? 0;
	moved[s] = y;
} }));
// one voice, from the pieces: at every change one gives way to the next in 60 ms
function sing(moves) {
	const y = new Float32Array(N), soft = Math.round(0.03 * R);
	parts.forEach((p, i) => {
		const x = moved[moves[i]], a = Math.round(p.from * R / RATE), b = Math.round(p.to * R / RATE);
		for (let k = a - soft; k < b + soft; k++) {
			const g = Math.min(1, (k - a + soft) / (2 * soft), (b + soft - k) / (2 * soft));
			y[(k + N) % N] += (x[START + k] ?? 0) * Math.sin(g * Math.PI / 2) ** 2;
		}
	});
	return y;
}
const all = (s) => parts.map(() => s);

// --- What holds it: a choir that never breathes, out of the longest note she sings -----------
const longest = runs.filter((r) => r.to - r.from > 6).sort((a, b) => (b.to - b.from) - (a.to - a.from))[0];
const steady = plain.slice(START + Math.round((longest.from + 2) * R / RATE), START + Math.round((longest.to - 2) * R / RATE));
const pad = [new Float32Array(N), new Float32Array(N)];
{
	const spans = []; for (let h = 0; h < hops; h++) { const s = spans.at(-1); if (s && s.c === path[h]) s.to = h + 1; else spans.push({ c: path[h], from: h, to: h + 1 }); }
	const held = (c) => c.pad ?? c.tones.flatMap((pc) => [48, 60].map((base) => base + ((pc - base % 12) + 12) % 12)).filter((n) => n <= 68);
	for (const s of spans) for (const n of held(s.c)) {
		const a = Math.round(s.from * HOP * R / RATE), len = Math.round((s.to - s.from) * HOP * R / RATE), edge = Math.round((OURS ? 0.35 : 0.9) * R), x = resample(steady, 2 ** ((n - longest.n) / 12));
		for (const y of pad) { const t = hold(x, len + 2 * edge); for (let i = 0; i < len + 2 * edge; i++) y[(a - edge + i + 2 * N) % N] += t[i] * Math.min(1, i / (2 * edge), (len + 2 * edge - i) / (2 * edge)) * (n > 60 ? 0.55 : 1); }
	}
}

const wet = (xs, dry, w) => sum(scale(xs, dry), scale(room(xs), w));

const her = sing(all(0)), above = sing(HIGHER), below = sing(LOWER), ground = lowpass(sing(FLOOR), 700), angel = sing(all(12));
const voices = [
	level(wet(sum(round(her, { turns: 3, near: 0.8, sway: 0.25 }), scale(round(her, { turns: 3, start: 0.5, near: 1.4, late: 0.021 }), 0.4)), 1, 0.5), -19),
	level(wet(sum(round(above, { turns: -4, start: 2.1, near: 1, sway: 0.3, late: 0.012 }), scale(round(above, { turns: -4, start: 3.0, near: 1.5, late: 0.034 }), 0.5)), 1, 0.8), -22),
	level(wet(sum(round(below, { turns: 4, start: 4.2, near: 1, sway: 0.3, late: 0.016 }), scale(round(below, { turns: 4, start: 5.0, near: 1.5, late: 0.03 }), 0.5)), 1, 0.7), -22),
	sum(level(round(ground, { near: 1 }), -23), level(pad, -25)),
	level(wet(sum(round(angel, { turns: 5, start: 1, near: 1.4, late: 0.45 }), scale(round(angel, { turns: -5, start: 4, near: 1.6, late: 0.9 }), 0.7)), 0.35, 1.2), -26),
];
const behind = OURS ? band.round_you(AGAIN[1], N) : [0, 1, 2].map(() => [new Float32Array(N), new Float32Array(N)]);
const every = [...voices, ...behind], peak = loudest(sum(...every));
every.forEach((v, i) => write(join(audio, i < 5 ? `song_voice_${i + 1}.ogg` : `song_band_${i - 4}.ogg`), ...scale(v, 0.8 / peak)));
const slow = level(stretch(sum(...voices.slice(0, 4), scale(voices[4], 1.5), ...behind), 1 / SLOW), -17.5);
write(join(audio, 'song_slow.ogg'), ...slow);
console.log('and slowly:', (slow[0].length / R).toFixed(1), 's, peak', loudest(slow).toFixed(2));
console.log('five voices and three of the band,', (N / R).toFixed(2), 's; all of them together peaked at', peak.toFixed(2));
