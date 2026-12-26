// What the tools need to work on sounds (gen_song.mjs, band.mjs). Everything here changes recordings;
// nothing here makes a sound out of nothing. Needs ffmpeg.
import { execFileSync } from 'node:child_process';

export const R = 44100;
export const floats = (b) => new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + (b.length & ~3)));
const from = (what) => typeof what === 'string' ? ['-i', what] : ['-f', 'f32le', '-ar', `${R}`, '-ac', '1', '-i', '-'];
const bytes = (x) => typeof x === 'string' ? undefined : Buffer.from(x.buffer, x.byteOffset, x.byteLength);
/** A file, or one channel of samples (44.1 kHz), through a filter of ffmpeg's: one channel of samples again. */
export function read(what, { rate = R, af = '' } = {}) {
	return floats(execFileSync('ffmpeg', ['-v', 'error', ...from(what), ...(af ? ['-af', af] : []), '-ac', '1', '-ar', `${rate}`, '-f', 'f32le', '-'], { input: bytes(what), maxBuffer: 1 << 30 }));
}
/** One channel, or two, into a file: .ogg, or a .wav of 16 bits. */
export function write(file, ...channels) {
	const n = channels[0].length, y = new Float32Array(channels.length * n);
	channels.forEach((x, c) => { for (let i = 0; i < n; i++) y[channels.length * i + c] = x[i]; });
	const kind = file.endsWith('.ogg') ? ['-c:a', 'libvorbis', '-q:a', '4'] : ['-c:a', 'pcm_s16le'];
	execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 'f32le', '-ar', `${R}`, '-ac', `${channels.length}`, '-i', '-', ...kind, file], { input: Buffer.from(y.buffer), maxBuffer: 1 << 30 });
}

// --- What is in it -----------------------------------------------------------------------
/** [note (69 = 440 Hz) or null, loudness], `rate` times a second, of a voice alone (`x`: at 8 kHz). */
export function pitches(x, rate = 20, SR = 8000) {
	const W = 480, LOW = 80, HIGH = 900, rows = [];
	for (let t = 0; t * SR / rate + 2 * W < x.length; t++) {
		const i = Math.round(t * SR / rate);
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

export function fft(re, im, inverse) {
	const n = re.length;
	for (let i = 1, j = 0; i < n; i++) { let b = n >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
	for (let len = 2; len <= n; len <<= 1) {
		const a = (inverse ? 2 : -2) * Math.PI / len, wr = Math.cos(a), wi = Math.sin(a);
		for (let i = 0; i < n; i += len) { let cr = 1, ci = 0; for (let k = 0; k < len / 2; k++) {
			const p = i + k, q = p + len / 2, xr = re[q] * cr - im[q] * ci, xi = re[q] * ci + im[q] * cr;
			re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi; const t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t; } }
	}
}

// --- Faster and slower -------------------------------------------------------------------
/** So many times as long, and no deeper: every moment of it hangs in the air (its waves stay, and
 *  forget when they began). Two channels, and it goes round without a seam. */
export function stretch([left, right], times, F = 16384) {
	const N = left.length, M = Math.round(N * times), hops = Math.round(4 * M / F), re = new Float64Array(F), im = new Float64Array(F), out = [new Float32Array(M), new Float32Array(M)];
	const win = Float64Array.from({ length: F }, (_, i) => Math.sin(Math.PI * (i + 0.5) / F) ** 2);
	for (let h = 0; h < hops; h++) {
		const o = Math.round(h * M / hops) - F / 2 + M, from = Math.round(h * N / hops) - F / 2 + N;
		for (let i = 0; i < F; i++) { re[i] = left[(from + i) % N] * win[i]; im[i] = right[(from + i) % N] * win[i]; }
		fft(re, im);
		for (let k = 1; k < F / 2; k++) { // (both ears by as much: what was on the left stays there)
			const t = Math.random() * 2 * Math.PI, c = Math.cos(t), s = Math.sin(t), q = F - k;
			[re[k], im[k]] = [re[k] * c - im[k] * s, re[k] * s + im[k] * c];
			[re[q], im[q]] = [re[q] * c + im[q] * s, im[q] * c - re[q] * s];
		}
		fft(re, im, true);
		for (let i = 0; i < F; i++) { const g = win[i] / F; out[0][(o + i) % M] += re[i] * g; out[1][(o + i) % M] += im[i] * g; }
	}
	return out;
}
/** What `x` is between its samples (a curve through four of them). */
export function between(x, p) {
	const i = Math.floor(p), f = p - i, a = x[i - 1] ?? 0, b = x[i] ?? 0, c = x[i + 1] ?? 0, d = x[i + 2] ?? 0;
	return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
}
export const resample = (x, k) => Float32Array.from({ length: Math.floor(x.length / k) }, (_, i) => between(x, i * k));

// One long note out of a short one: slices of it, put together again without their beginnings
export function hold(x, length) {
	const F = 8192, H = F / 2, y = new Float32Array(length + F), re = new Float64Array(F), im = new Float64Array(F), win = Float64Array.from({ length: F }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / F));
	for (let o = 0, n = 0; o < length; o += H, n++) {
		const at = Math.floor((0.5 - 0.5 * Math.cos(n * 0.13)) * Math.max(0, x.length - F));
		for (let i = 0; i < F; i++) { re[i] = (x[at + i] ?? 0) * win[i]; im[i] = 0; }
		fft(re, im);
		for (let i = 1; i < F / 2; i++) { const m = Math.hypot(re[i], im[i]), p = Math.random() * 2 * Math.PI; re[i] = m * Math.cos(p); im[i] = m * Math.sin(p); re[F - i] = re[i]; im[F - i] = -im[i]; }
		re[0] = im[0] = re[F / 2] = im[F / 2] = 0;
		fft(re, im, true);
		for (let i = 0; i < F; i++) y[o + i] += re[i] * win[i] / F * 1.6;
	}
	return y;
}

// --- Round your head (two ears; `x` is a loop) --------------------------------------------
// A voice at an angle: it gets to one ear later than to the other, and the far ear hears it through
// the head (Brown and Duda's sphere). `turns` whole circles in the loop; behind you it is duller.
export function round(x, { turns = 0, start = 0, near = 1, sway = 0, late = 0 }) {
	const N = x.length, WARM = 3 * R; // (every filter starts a little before the beginning, on the end of the loop)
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
export function room(sends, seconds = 4.2) {
	const N = sends[0].length, D = [1687, 1933, 2269, 2503, 2851, 3163, 3511, 3907], lines = D.map((d) => new Float32Array(d)), at = D.map(() => 0), low = D.map(() => 0);
	const gain = D.map((d) => 10 ** (-3 * d / R / seconds)), L = new Float32Array(N), Rr = new Float32Array(N), pre = Math.round(0.035 * R);
	for (let i = -Math.round(seconds * 1.6 * R); i < N; i++) {
		const m = (((i - pre) % N) + N) % N, a = sends[0][m], b = sends[1][m]; let sum = 0; const v = [];
		for (let k = 0; k < 8; k++) { const o = lines[k][at[k]]; low[k] += (o - low[k]) * 0.52; v[k] = low[k] * gain[k]; sum += v[k]; }
		for (let k = 0; k < 8; k++) { lines[k][at[k]] = v[k] - sum / 4 + (k % 2 ? a : b) * 0.35; at[k] = (at[k] + 1) % D[k]; }
		if (i >= 0) { L[i] = v[0] - v[2] + v[4] - v[6]; Rr[i] = v[1] - v[3] + v[5] - v[7]; }
	}
	return [L, Rr];
}

// --- Louder and softer, together (lists of channels) ---------------------------------------
export const scale = (xs, g) => xs.map((x) => x.map((v) => v * g));
export const sum = (...xs) => xs[0].map((_, c) => { const y = new Float32Array(xs[0][0].length); for (const x of xs) for (let i = 0; i < y.length; i++) y[i] += x[c][i] ?? 0; return y; });
export const rms = (xs) => Math.sqrt(xs.reduce((a, x) => a + x.reduce((s, v) => s + v * v, 0), 0) / (xs.length * xs[0].length));
export const level = (xs, db) => scale(xs, 10 ** (db / 20) / (rms(xs) || 1));
export const loudest = (xs) => { let p = 0; for (const x of xs) for (const v of x) p = Math.max(p, Math.abs(v)); return p; };
/** Only what is below `hz`, of a loop. */
export const lowpass = (x, hz) => { const N = x.length, k = 1 - Math.exp(-2 * Math.PI * hz / R); let a = 0, b = 0; for (let i = Math.max(0, N - R); i < N; i++) { a += (x[i] - a) * k; b += (a - b) * k; } return x.map((v) => { a += (v - a) * k; b += (a - b) * k; return b; }); };
/** The same as `pitches`, much closer: 100 times a second, to a cent or two. */
export function closely(x) { // (x: at 44.1 kHz)
	const SR = 11025, W = 420, rows = [], y = read(x, { rate: SR, af: 'highpass=f=90,lowpass=f=1400' });
	for (let t = 0; t * SR / 100 + 2 * W + 130 < y.length; t++) {
		const i = Math.round(t * SR / 100), c = [];
		let e = 0, best = 0, lag = 0;
		for (let k = 0; k < W; k++) e += y[i + k] ** 2;
		for (let l = 14; l <= 90; l++) { let s = 0, a = 0; for (let k = 0; k < W; k++) { s += y[i + k] * y[i + k + l]; a += y[i + k + l] ** 2; } c[l] = s / Math.sqrt(e * a + 1e-12); }
		for (let l = 15; l < 90; l++) if (c[l] > c[l - 1] && c[l] >= c[l + 1] && c[l] > best + 0.03) { best = c[l]; lag = l; }
		if (best < 0.72 || !lag) { rows.push([null, Math.sqrt(e / W)]); continue; }
		const d = (c[lag - 1] - c[lag + 1]) / (2 * (c[lag - 1] - 2 * c[lag] + c[lag + 1]));
		rows.push([69 + 12 * Math.log2(SR / (lag + d) / 440), Math.sqrt(e / W)]);
	}
	return rows;
}
