// What the game needs to know about the song (scripts/song.gd, scripts/trip.gd). Run it again
// whenever audio/song.* is replaced:
//   node tools/gen_song.mjs            (needs ffmpeg with rubberband and libvorbis; about a minute)
//
//  audio/song.json          which note it is on and how loud, 20 times a second: the game paints with it
//  audio/song_voice_1..5.ogg  the same song with more of her: she sings with herself, in four parts and
//                           an echo of angels, going round your head (for headphones). One verse pair,
//                           AGAIN[1]..AGAIN[0], that loops. They are made of her own voice and nothing
//                           else: audio/song_clean.* if there is one (the voice alone, on the same
//                           timeline as song.*), or else the song itself.
import { execFile, execFileSync } from 'node:child_process';
import { existsSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const AGAIN = [49.5, 17.64]; // s: the same as in scripts/song.gd
const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
const find = (name) => ['ogg', 'mp3', 'wav'].map((k) => join(audio, `${name}.${k}`)).find(existsSync);
const floats = (b) => new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + (b.length & ~3)));
const args = (file, rate, af) => ['-v', 'error', '-i', file, ...(af ? ['-af', af] : []), '-ac', '1', '-ar', `${rate}`, '-f', 'f32le', '-'];

// --- The notes ---------------------------------------------------------------------------
const file = find('song');
const SR = 8000, RATE = 20, W = 480, LOW = 80, HIGH = 900;
function pitches(x) { // [note or null, loudness], 20 a second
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
	return rows;
}
const rows = pitches(floats(execFileSync('ffmpeg', args(file, SR), { maxBuffer: 1 << 30 })));
const loudest = Math.max(...rows.map((r) => r[1]));
let note = rows.find((r) => r[0] !== null && r[1] > loudest * 0.15)?.[0] ?? 60;
const out = rows.map(([p, l]) => { // between the notes the last one hangs on, dying away
	if (p !== null && l > loudest * 0.1) note += (p - note) * 0.45;
	return [Math.round(note * 10) / 10, p !== null ? Math.round(Math.min(1, l / loudest) * 100) / 100 : 0];
});
const sung = out.filter((r) => r[1] > 0.15).map((r) => r[0]).sort((a, b) => a - b);
const at = (q) => sung[Math.floor(q * (sung.length - 1))];
writeFileSync(join(audio, 'song.json'), JSON.stringify({ about: 'made by tools/gen_song.mjs: [note, how loud], 20 a second', rate: RATE, low: at(0.05), high: at(0.95), notes: out }));
console.log(file, 'from', at(0.05), 'to', at(0.95));

// --- The other voices --------------------------------------------------------------------
const R = 44100, N = Math.round((AGAIN[0] - AGAIN[1]) * R), START = Math.round(AGAIN[1] * R);
const clean = find('song_clean') ?? file;
const voiceRows = pitches(floats(execFileSync('ffmpeg', args(clean, SR), { maxBuffer: 1 << 30 })));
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
const noteAt = (i) => runs.find((r) => i < r.to)?.n ?? runs.at(-1).n;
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
const chordAt = (i) => path[Math.min(hops - 1, Math.floor(i / HOP))];
// where nothing changes: [from, to, note, chord], and what the others sing there (semitones from her)
const parts = [];
for (let i = 0; i < frames; i++) { const n = noteAt(i), c = chordAt(i), p = parts.at(-1); if (p && p.n === n && p.c === c) p.to = i + 1; else parts.push({ from: i, to: i + 1, n, c }); }
const line = (lo, hi, start, tones) => { let was = null; return parts.map((p) => { let best = null; for (let s = lo; s <= hi; s++) if (tones(p.c).includes((p.n + s + 1200) % 12)) { const d = Math.abs(p.n + s - (was ?? p.n + start)); if (best === null || d < best[0]) best = [d, s]; } was = p.n + (best?.[1] ?? start); return best?.[1] ?? start; }); };
const HIGHER = line(3, 9, 4, (c) => c.tones), LOWER = line(-10, -3, -5, (c) => c.tones), FLOOR = line(-21, -10, -13, (c) => [c.root]);
console.log('key', NAMES[key], '| chords', path.map((c) => c.name).filter((c, i, a) => c !== a[i - 1]).join(' '));

const run = promisify(execFile);
const moved = {}; // semitones -> her voice, moved by as much, its own size
const need = [...new Set([0, 12, ...HIGHER, ...LOWER, ...FLOOR])];
const envelope = (x) => { const e = []; for (let i = 0; i + 441 < x.length; i += 441) { let s = 0; for (let k = 0; k < 441; k += 3) s += Math.abs(x[i + k]); e.push(s); } return e; };
async function move(s) {
	const { stdout } = await run('ffmpeg', args(clean, R, s ? `rubberband=pitch=${2 ** (s / 12)}:formant=preserved:pitchq=quality:transients=smooth:window=long` : ''), { maxBuffer: 1 << 30, encoding: 'buffer' });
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

// --- Round your head ---------------------------------------------------------------------
// A voice at an angle: it gets to one ear later than to the other, and the far ear hears it through
// the head (Brown and Duda's sphere). `turns` whole circles in the loop; behind you it is duller.
const WARM = 3 * R; // (every filter starts a little before the beginning, on the end of the loop)
function round(x, { turns = 0, start = 0, near = 1, sway = 0, late = 0 }) {
	const L = new Float32Array(N), Rr = new Float32Array(N), HEAD = 0.0875 / 343;
	for (const [ear, y] of [[-1, L], [1, Rr]]) {
		let xz = 0, yz = 0, dull = 0; const beta = 2 / HEAD, K = 2 * R;
		for (let i = -WARM; i < N; i++) {
			const u = i / N, a = start + 2 * Math.PI * turns * u, far = near * (1 + sway * Math.sin(2 * Math.PI * (Math.abs(turns) + 1) * u + start));
			// angle between where it is (a: 0 ahead, clockwise) and this ear (100 degrees round)
			const inc = Math.acos(Math.cos(a - ear * 1.745));
			const delay = (inc < Math.PI / 2 ? HEAD * (1 - Math.cos(inc)) : HEAD * (inc - Math.PI / 2 + 1)) * R + late * R + 8;
			const q = i - delay, k = Math.floor(q), f = q - k, m = ((k % N) + N) % N;
			const s = x[m] * (1 - f) + x[(m + 1) % N] * f;
			const alpha = 1.05 + 0.95 * Math.cos(inc / 2.618 * Math.PI); // the head's shadow, one pole and one zero
			const v = ((beta + alpha * K) * s + (beta - alpha * K) * xz - (beta - K) * yz) / (beta + K);
			xz = s; yz = v;
			const behind = Math.max(0, -Math.cos(a));
			dull += (v - dull) * (1 - Math.exp(-2 * Math.PI * (14000 - 9500 * behind) / R));
			if (i >= 0) y[i] = dull * (1 - 0.15 * behind) / far * 10 ** ((turns ? 4.5 : 0) * ear * Math.sin(a) / 20); // (and more than a real head would: it is a dream)
		}
	}
	return [L, Rr];
}
// A big, soft room round it: eight echoes that feed each other
function room(sends, seconds = 4.2) {
	const D = [1687, 1933, 2269, 2503, 2851, 3163, 3511, 3907], lines = D.map((d) => new Float32Array(d)), at = D.map(() => 0), low = D.map(() => 0);
	const gain = D.map((d) => 10 ** (-3 * d / R / seconds)), L = new Float32Array(N), Rr = new Float32Array(N), pre = Math.round(0.035 * R);
	for (let i = -Math.round(seconds * 1.6 * R); i < N; i++) {
		const m = (((i - pre) % N) + N) % N, a = sends[0][m], b = sends[1][m]; let sum = 0; const v = [];
		for (let k = 0; k < 8; k++) { const o = lines[k][at[k]]; low[k] += (o - low[k]) * 0.52; v[k] = low[k] * gain[k]; sum += v[k]; }
		for (let k = 0; k < 8; k++) { lines[k][at[k]] = v[k] - sum / 4 + (k % 2 ? a : b) * 0.35; at[k] = (at[k] + 1) % D[k]; }
		if (i >= 0) { L[i] = v[0] - v[2] + v[4] - v[6]; Rr[i] = v[1] - v[3] + v[5] - v[7]; }
	}
	return [L, Rr];
}
// One long note out of a short one: slices of it, put together again without their beginnings
function fft(re, im, inverse) {
	const n = re.length;
	for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
	for (let len = 2; len <= n; len <<= 1) {
		const a = (inverse ? 2 : -2) * Math.PI / len, wr = Math.cos(a), wi = Math.sin(a);
		for (let i = 0; i < n; i += len) { let cr = 1, ci = 0; for (let k = 0; k < len / 2; k++) {
			const p = i + k, q = p + len / 2, xr = re[q] * cr - im[q] * ci, xi = re[q] * ci + im[q] * cr;
			re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi; const t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t; } }
	}
}
function hold(x, length) {
	const F = 8192, H = F / 2, y = new Float32Array(length + F), re = new Float64Array(F), im = new Float64Array(F), win = Float64Array.from({ length: F }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / F));
	for (let o = 0, n = 0; o < length; o += H, n++) {
		const from = Math.floor((0.5 - 0.5 * Math.cos(n * 0.13)) * Math.max(0, x.length - F));
		for (let i = 0; i < F; i++) { re[i] = (x[from + i] ?? 0) * win[i]; im[i] = 0; }
		fft(re, im);
		for (let i = 1; i < F / 2; i++) { const m = Math.hypot(re[i], im[i]), p = Math.random() * 2 * Math.PI; re[i] = m * Math.cos(p); im[i] = m * Math.sin(p); re[F - i] = re[i]; im[F - i] = -im[i]; }
		re[0] = im[0] = re[F / 2] = im[F / 2] = 0;
		fft(re, im, true);
		for (let i = 0; i < F; i++) y[o + i] += re[i] * win[i] / F * 1.6;
	}
	return y;
}
const longest = runs.filter((r) => r.to - r.from > 6).sort((a, b) => (b.to - b.from) - (a.to - a.from))[0];
const steady = plain.slice(START + Math.round((longest.from + 2) * R / RATE), START + Math.round((longest.to - 2) * R / RATE));
const resample = (x, k) => Float32Array.from({ length: Math.floor(x.length / k) }, (_, i) => { const p = i * k, q = Math.floor(p); return x[q] + ((x[q + 1] ?? 0) - x[q]) * (p - q); });
const pad = [new Float32Array(N), new Float32Array(N)];
{
	const spans = []; for (let h = 0; h < hops; h++) { const s = spans.at(-1); if (s && s.c === path[h]) s.to = h + 1; else spans.push({ c: path[h], from: h, to: h + 1 }); }
	for (const s of spans) for (const pc of s.c.tones) for (const base of [48, 60]) {
		const n = base + ((pc - base % 12) + 12) % 12;
		if (n > 68) continue;
		const a = Math.round(s.from * HOP * R / RATE), len = Math.round((s.to - s.from) * HOP * R / RATE), edge = Math.round(0.9 * R), x = resample(steady, 2 ** ((n - longest.n) / 12));
		for (const y of pad) { const t = hold(x, len + 2 * edge); for (let i = 0; i < len + 2 * edge; i++) y[(a - edge + i + 2 * N) % N] += t[i] * Math.min(1, i / (2 * edge), (len + 2 * edge - i) / (2 * edge)) * (n > 60 ? 0.55 : 1); }
	}
}

const scale = (xs, g) => xs.map((x) => x.map((v) => v * g));
const sum = (...xs) => [0, 1].map((c) => { const y = new Float32Array(N); for (const x of xs) for (let i = 0; i < N; i++) y[i] += x[c][i]; return y; });
const rms = (xs) => Math.sqrt(xs.reduce((a, x) => a + x.reduce((s, v) => s + v * v, 0), 0) / (2 * N));
const level = (xs, db) => scale(xs, 10 ** (db / 20) / rms(xs));
const lowpass = (x, hz) => { const k = 1 - Math.exp(-2 * Math.PI * hz / R); let a = 0, b = 0; for (let i = N - R; i < N; i++) { a += (x[i] - a) * k; b += (a - b) * k; } return x.map((v) => { a += (v - a) * k; b += (a - b) * k; return b; }); };
const wet = (xs, dry, w) => sum(scale(xs, dry), scale(room(xs), w));

const her = sing(all(0)), above = sing(HIGHER), below = sing(LOWER), ground = lowpass(sing(FLOOR), 700), angel = sing(all(12));
const voices = [
	level(wet(sum(round(her, { turns: 3, near: 0.8, sway: 0.25 }), scale(round(her, { turns: 3, start: 0.5, near: 1.4, late: 0.021 }), 0.4)), 1, 0.5), -19),
	level(wet(sum(round(above, { turns: -4, start: 2.1, near: 1, sway: 0.3, late: 0.012 }), scale(round(above, { turns: -4, start: 3.0, near: 1.5, late: 0.034 }), 0.5)), 1, 0.8), -22),
	level(wet(sum(round(below, { turns: 4, start: 4.2, near: 1, sway: 0.3, late: 0.016 }), scale(round(below, { turns: 4, start: 5.0, near: 1.5, late: 0.03 }), 0.5)), 1, 0.7), -22),
	sum(level(round(ground, { near: 1 }), -23), level(pad, -25)),
	level(wet(sum(round(angel, { turns: 5, start: 1, near: 1.4, late: 0.45 }), scale(round(angel, { turns: -5, start: 4, near: 1.6, late: 0.9 }), 0.7)), 0.35, 1.2), -26),
];
let peak = 0; const together = sum(...voices); for (const x of together) for (const v of x) peak = Math.max(peak, Math.abs(v));
voices.forEach((v, i) => {
	const y = new Float32Array(2 * N); for (let k = 0; k < N; k++) { y[2 * k] = v[0][k] * 0.8 / peak; y[2 * k + 1] = v[1][k] * 0.8 / peak; }
	execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 'f32le', '-ar', `${R}`, '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', join(audio, `song_voice_${i + 1}.ogg`)], { input: Buffer.from(y.buffer), maxBuffer: 1 << 30 });
});
console.log('five voices,', (N / R).toFixed(2), 's; all of them together peaked at', peak.toFixed(2));
