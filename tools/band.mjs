// What plays behind their mother's voice (gen_song.mjs): a slow waltz on a music box. She hums a line,
// and while she draws breath the box answers it. Nothing in it is made by a computer: the box is the
// bell of a school after its last stroke, at other speeds; the plucking is a dripping tap; the choir
// is she herself.
//
// It knows one tune only, hers. For any other song gen_song.mjs leaves it out.
//
//   node tools/band.mjs      presses the record again: audio/song.wav and audio/song_clean.ogg (she alone), out
//                            of audio/band/ (her voice as it was recorded, the bell, the crackle). Then
//                            node tools/gen_song.mjs for everything the game makes of it.
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, between, closely, loudest, level, read, rms, room, round, scale, sum, write } from './sound.mjs';

const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
const V = 15.93;                        // s: one verse...
export const START = 2.35;              // ...the first of them begins here...
export const BEAT = V / 30;             // ...and has ten bars of three
const OFF = 0.143;                      // she is tuned 14 cents above everybody else, and so are they
const hz = (n) => 440 * 2 ** ((n + OFF - 69) / 12);

// What she means to sing: [from, to (s, in the verse), note]. (By herself she sinks: by the end of a verse a whole semitone.)
const HERS = [[0, 0.71, 56], [0.76, 1.46, 56], [1.78, 2.1, 58], [2.28, 3.68, 54], [5.18, 6.34, 58], [6.55, 7.24, 63], [7.38, 8.26, 61],
	[8.7, 9.26, 58], [9.6, 10.34, 56], [11.32, 11.9, 61], [12.1, 12.82, 58], [13.04, 13.66, 54], [13.98, 14.42, 54]];
const BREATHS = [-0.12, 4.4, 8.47, 10.9, V - 0.12]; // (her four lines lie between these)
// She does not sing like a clock, so the box does not go like one: it waits for her a little, and
// makes up for it while she breathes. WHEN[b]: when beat b of a verse falls (s).
const WHEN = (() => {
	const late = Array(31).fill(null);
	late[0] = late[30] = 0;
	for (const [a] of HERS) { const b = Math.round(a / BEAT); if (b % 30) late[b] = Math.max(-0.12, Math.min(0.2, a - b * BEAT)) * 0.6; }
	for (let b = 1; b < 30; b++) if (late[b] === null) { let i = b, j = b; while (late[i] === null) i--; while (late[j] === null) j++; late[b] = late[i] + (late[j] - late[i]) * (b - i) / (j - i); }
	const soft = late.map((_, b) => [0.1, 0.2, 0.4, 0.2, 0.1].reduce((q, w, k) => q + w * (late[Math.min(30, Math.max(0, b + k - 2))] ?? 0), 0));
	soft[0] = soft[30] = 0;
	return soft.map((d, b) => b * BEAT + d);
})();
const when = (b) => { const i = Math.min(29, Math.floor(b)); return WHEN[i] + (WHEN[i + 1] - WHEN[i]) * (b - i); };
/** When every beat of the record falls (s): the dancing goes by it. */
export const beats = () => [0, 1, 2].flatMap((v) => WHEN.slice(0, 30).map((s) => START + v * V + s));

/** Is this the tune the band has learned? `rows`: notes, 20 a second (sound.mjs, pitches). */
export function knows(rows) {
	const right = HERS.filter(([a, b, n]) => {
		const here = rows.slice(Math.round((START + a + 0.05) * 20), Math.round((START + b) * 20)).map((r) => r[0]).filter((p) => p !== null).sort((x, y) => x - y);
		return here.length > 0 && Math.abs(here[here.length >> 1] - n) < 1.3;
	});
	return right.length >= HERS.length - 1;
}

/** Her voice, as she meant it: a hand on the reel, that turns it a little faster wherever she sinks. */
export function tuned(x) {
	const rows = closely(x), at = (s) => rows[Math.round((START + s) * 100)] ?? [null, 0], drawn = [];
	for (const [a, b, n] of HERS) {
		const off = []; for (let s = a; s < b; s += 0.01) { const p = at(s)[0]; off.push(p === null || Math.abs(p - n) > 1.8 ? null : n + OFF - p); }
		const mid = off.filter((v) => v !== null).reduce((q, v) => q + v, 0) / (off.filter((v) => v !== null).length || 1);
		off.forEach((_, i) => { let q = 0, w = 0; for (let k = -14; k <= 14; k++) { const v = off[i + k]; if (v == null) continue; const g = 1 + Math.cos(k / 15 * Math.PI); q += v * g; w += g; } drawn.push([a + i * 0.01, w ? q / w : mid]); });
	}
	const by = (s) => { // how many semitones up, there
		if (s <= drawn[0][0]) return drawn[0][1];
		for (let i = 1; i < drawn.length; i++) if (s < drawn[i][0]) { const [a, p] = drawn[i - 1], [b, q] = drawn[i]; return p + (q - p) * (s - a) / (b - a); }
		return drawn.at(-1)[1];
	};
	const verse = new Float32Array(Math.round(V * R)), soft = 0.03 * R;
	for (let l = 0; l < 4; l++) {
		const a = BREATHS[l], b = BREATHS[l + 1], n = (b - a) * R;
		for (let o = 0, p = 0; p < n; o++) {
			const g = Math.min(1, p / soft, (n - p) / soft);
			verse[(Math.round(a * R) + o + verse.length) % verse.length] += between(x, (START + a) * R + p) * g;
			p += 2 ** (by(a + p / R) / 12);
		}
	}
	const y = new Float32Array(x.length), from = Math.round(START * R), first = Math.round(0.12 * R);
	for (let i = from - first; i < Math.min(y.length, from + 3 * verse.length - first); i++) y[i] = verse[(i - from + verse.length) % verse.length];
	return y;
}

// --- The tune underneath -----------------------------------------------------------------
// [what it is built on, its three tones, bass, what the choir holds, what the left hand plays: six to a bar]
const Gm = { root: 8, tones: [8, 11, 3], bass: 44, pad: [59, 63, 66], run: [68, 71, 75, 78, 75, 71] };
const FA = { root: 6, tones: [6, 10, 1], bass: 46, pad: [58, 61, 66], run: [70, 73, 78, 82, 78, 73] };
const Dm = { root: 3, tones: [3, 6, 10], bass: 39, pad: [58, 61, 66], run: [66, 70, 73, 75, 73, 70] };
const F = { root: 6, tones: [6, 10, 1], bass: 42, pad: [58, 61, 66], run: [66, 70, 73, 78, 73, 70] };
const B = { root: 11, tones: [11, 3, 6], bass: 47, pad: [58, 63, 66], run: [71, 75, 78, 82, 78, 75] };
const Am = { root: 10, tones: [10, 1, 5], bass: 46, pad: [56, 61, 65], run: [68, 73, 77, 80, 77, 73] };
const Gm2 = { ...Gm, pad: [54, 59, 63], run: [66, 71, 75, 80, 75, 71] };
const Bm6 = { root: 11, tones: [11, 2, 6], bass: 47, pad: [54, 59, 62], run: [66, 71, 74, 80, 74, 71] }; // (the one that hurts)
const Cs = { root: 1, tones: [1, 6, 8], bass: 37, pad: [54, 56, 61], run: [66, 68, 73, 78, 0, 0] };
const FC = { root: 6, tones: [6, 10, 1], bass: 37, pad: [54, 58, 61], run: [66, 70, 73, 78, 0, 0] };
const C7 = { root: 1, tones: [1, 5, 8], bass: 37, pad: [53, 59, 61], run: [0, 0, 0, 0, 71, 65] };
const F9 = { root: 6, tones: [6, 10, 1], bass: 42, pad: [56, 58, 61], run: [68, 73, 78, 80, 0, 0] };
const Cx = { root: 1, tones: [1, 6, 8], bass: 37, pad: [54, 59, 61], run: [0, 0, 0, 0, 71, 66] };
const LIGHT = [Gm, FA, Dm, F, B, Am, Gm2, [Cs, C7], F, [F9, Cx]];
const DARK = [Gm, FA, Dm, F, B, Am, Bm6, [FC, C7], F, [F9, Cx]];
// What the box sings against her: [beat, note, how long (beats)]
const ANSWER = [[0, 83, 2], [2, 82, 1], [3, 78, 2], [5, 80, 1], [6, 82, 1], [7, 80, 1], [8, 78, 1], [9, 73, 3], [12, 78, 2], [14, 82, 1], [15, 80, 2], [17, 77, 1],
	[18, 78, 2], [20, 75, 1], [21, 78, 1], [22, 77, 2], [24, 73, 2], [26, 75, 1], [27, 82, 1], [28, 80, 1], [29, 73, 1]];
const ANSWER2 = [[0, 75, 1], [1, 78, 1], [2, 83, 1], [3, 82, 2], [5, 78, 1], [6, 80, 0.5], [6.5, 82, 0.5], [7, 85, 1], [8, 82, 1], [9, 78, 3], [12, 87, 2], [14, 85, 1],
	[15, 82, 2], [17, 80, 1], [18, 86, 2], [20, 83, 1], [21, 82, 2], [23, 77, 1], [24, 73, 2], [26, 75, 1], [27, 82, 1], [28, 80, 1], [29, 73, 1]];
const VERSES = [LIGHT, LIGHT, DARK];
/** What is under her at that second of the record. */
export function chord(s) {
	const t = (((s - START) % (3 * V)) + 3 * V) % (3 * V), v = Math.min(2, Math.floor(t / V)), b = Math.max(0, WHEN.findLastIndex((w) => t - v * V >= w - 1e-6)) % 30;
	const bar = VERSES[v][Math.floor(b / 3)];
	return Array.isArray(bar) ? bar[b % 3 === 2 ? 1 : 0] : bar;
}
const PICK_UP = [[-2, 78], [-1, 80]]; // two notes, and she comes in
/** What the box sings, and when: [s, note], for whoever wants to see it. */
export const bells = () => PICK_UP.map(([b, m]) => [START + b * BEAT, m]).concat(VERSES.flatMap((_, v) => (v === 2 ? ANSWER2 : ANSWER).filter(([b]) => v > 0 || b >= 6).map(([b, m]) => [START + v * V + when(b), m])));
/** Which note she means at that second (or the last one she sang). */
export function note(s) {
	const t = (((s - START) % V) + V) % V;
	return (HERS.findLast(([a]) => t >= a - 0.04) ?? HERS.at(-1))[2];
}

// --- Who plays it ------------------------------------------------------------------------
const BELL = read(join(audio, 'band', 'bell.wav')), RINGS = 2636.09, TAPS = [1, 3].map((i) => read(join(audio, `drop_${i}.wav`))), DRIPS = 1778;
let dice = 7; const luck = () => (dice = (dice * 16807) % 2147483647) / 2147483647;
/** One stroke, `long`: until nothing is left of it (s). */
function stroke(n, long, bright = 1) {
	const f = hz(n), y = new Float32Array(Math.round(long * 1.05 * R)), k = 1 - Math.exp(-2 * Math.PI * f * (1.5 + 3 * bright) / R); let a = 0;
	for (let i = 0; i < y.length; i++) {
		const s = between(BELL, i * f / RINGS), t = i / R;
		a += (s - a) * k;
		y[i] = a * Math.min(1, i / 60) * 10 ** (-3 * t / long) * Math.min(1, (y.length - i) / 800) * 5;
	}
	return y;
}
function drip(n) {
	const k = hz(n) / DRIPS, x = TAPS[Math.floor(luck() * 2)], y = new Float32Array(Math.floor(x.length / k));
	for (let i = 0; i < y.length; i++) y[i] = between(x, i * k) * Math.min(1, (y.length - i) / 600);
	return y;
}
function deep(n, long) { // the bell again, so slow that it is hardly more than a breath against your chest
	const y = stroke(n, long, 0), k = 1 - Math.exp(-2 * Math.PI * hz(n) * 1.1 / R); let a = 0, b = 0;
	return y.map((v, i) => { a += (v - a) * k; b += (a - b) * k; return Math.tanh(b * 2.6) * 0.7 * Math.min(1, i / 500); });
}
const put = (y, x, s, g) => { const o = Math.round(s * R), N = y.length; for (let i = 0; i < x.length; i++) y[(((o + i) % N) + N) % N] += x[i] * g; };
const late = () => (luck() - 0.5) * 0.016; // (it is an old box)

/** What is on the record itself, under her: one channel, `n` samples. She has the front; the box is behind her. */
export function behind(n) {
	const y = new Float32Array(n), put1 = (x, s, g) => { const o = Math.round(s * R); for (let i = 0; i < x.length && o + i < n; i++) if (o + i >= 0) y[o + i] += x[i] * g; };
	for (const [b, m] of PICK_UP) put1(stroke(m, 2.2), START + b * BEAT, 0.7);
	for (let v = 0; v < 3; v++) {
		const at = (b) => START + v * V + when(b) + late();
		for (const [b, m, long] of v === 2 ? ANSWER2 : ANSWER) if (v > 0 || b >= 6) put1(stroke(m, 1.5 + 0.9 * long), at(b), 0.9 + 0.1 * luck());
		VERSES[v].forEach((c, bar) => {
			for (let q = 0; q < 3; q++) {
				const { bass, pad, run } = Array.isArray(c) ? c[q === 2 ? 1 : 0] : c, b = bar * 3 + q;
				if (q === 0) put1(stroke(bass + 12, 1.5, 0.6), at(b), 0.6);
				else if (v === 0) for (const m of pad.slice(1)) put1(stroke(m + 12, 0.9, 0.4), at(b), 0.26);
				if (v > 0) for (const h of [0, 1]) if (run[2 * q + h]) put1(stroke(run[2 * q + h], 1.2, 0.5), at(b + h / 2), h ? 0.26 : 0.38);
			}
		});
	}
	return y;
}

/** Everything that stands round you when the room lets go: three lots of two channels, `from` .. `from` + n samples of the record, that go round. */
export function round_you(from, n) {
	const bus = () => new Float32Array(n), box = bus(), left = [bus(), bus(), bus()], ground = bus(), taps = [bus(), bus(), bus(), bus()], back = [bus(), bus()];
	for (const v of [1, 2]) {
		const at = (b) => START + v * V + when(b) + late() - from;
		for (const [b, m, long] of v === 2 ? ANSWER2 : ANSWER) put(box, stroke(m, 2 + 1.1 * long), at(b), 0.9 + 0.1 * luck());
		let h = 0;
		VERSES[v].forEach((c, bar) => { for (let q = 0; q < 3; q++) {
			const { bass, pad, run } = Array.isArray(c) ? c[q === 2 ? 1 : 0] : c, b = bar * 3 + q;
			for (const e of [0, 1]) if (run[2 * q + e]) put(left[h++ % 3], stroke(run[2 * q + e], 1.7, 0.6), at(b + e / 2), e ? 0.6 : 0.8);
			if (q === 0) put(ground, deep(bass, 1.6), at(b), 1);
			if (q === 2 && bar % 2) put(ground, deep(bass + (bass < 42 ? 7 : -5), 0.7), at(b), 0.6);
			if (q > 0) put(taps[Math.floor(luck() * 4)], drip(pad[q] + (v === 2 ? 24 : 12)), at(b), 0.5);
			if (v === 2 && q > 0) put(taps[Math.floor(luck() * 4)], drip(pad[2 - q] + 24), at(b + 0.5), 0.3);
		} });
		for (const [b, m] of v === 2 ? [[0, 75], [6, 82], [12, 87], [18, 86], [24, 78]] : [[0, 83], [12, 78], [21, 78]]) put(back[(b / 6 | 0) % 2], stroke(m, 2.4).reverse().map((x) => x * 0.8), at(b) - 2.4 * 1.05, 1); // (a stroke that comes from the future)
	}
	const wet = (xs, dry, w) => sum(scale(xs, dry), scale(room(xs), w));
	const turning = (list, how) => sum(...list.map((x, i) => round(x, how(i))));
	return [
		sum(level(wet(round(box, { turns: 1, near: 0.8 }), 1, 0.7), -20), level(wet(turning(left, (i) => ({ turns: 2, start: i * 2.094, near: 1 })), 1, 0.5), -24)),
		sum(level([ground, ground], -21), level(wet(turning(taps, (i) => ({ start: [-1.2, 1.2, 2.5, -2.5][i], near: 1 })), 1, 0.9), -29)),
		level(wet(turning(back, (i) => ({ turns: i ? -2 : 2, start: 3.14, near: 0.8 })), 0.7, 1.1), -25),
	];
}

// --- The record itself -------------------------------------------------------------------
const AGAIN = [49.5, 17.64]; // s: the same as in scripts/song.gd
// (a small old gramophone: a horn, a needle that chatters, a disc that is not quite round)
const HORN = 'highpass=f=230:p=2,highpass=f=230:p=1,lowpass=f=3700:p=2,equalizer=f=1250:t=q:w=1.1:g=4,equalizer=f=2600:t=q:w=1.4:g=3,acompressor=threshold=0.06:ratio=3.2:attack=12:release=180:makeup=3,asoftclip=type=tanh:threshold=0.8,vibrato=f=0.56:d=0.85,aecho=0.85:0.6:19|41:0.22|0.14';
function press() {
	const groove = read(join(audio, 'band', 'groove.ogg')), n = groove.length;
	const she = new Float32Array(n), raw = read(join(audio, 'band', 'voice.ogg'));
	she.set(tuned(raw).subarray(0, n));
	const [voice] = level([she], -17), [box] = level([behind(n)], -17 - 8);
	console.log('she peaks at', loudest([voice]).toFixed(2), 'and the box at', loudest([box]).toFixed(2));
	const played = read(voice.map((v, i) => v + box[i]), { af: HORN });
	const y = new Float32Array(n), g = 10 ** (-19.2 / 20) / rms([played]);
	for (let i = 0; i < n; i++) { const v = (played[i] ?? 0) * g + groove[i] * 1.6; y[i] = Math.abs(v) > 0.68 ? Math.sign(v) * (0.68 + 0.29 * Math.tanh((Math.abs(v) - 0.68) / 0.29)) : v; }
	// where it goes round again, both ends are the same moment
	const a = Math.round(AGAIN[0] * R), b = Math.round(AGAIN[1] * R), soft = Math.round(0.25 * R);
	const same = y.slice(b - 2 * soft, b + R);
	for (let i = 0; i < same.length; i++) { const k = Math.min(1, i / soft); y[a - 2 * soft + i] = y[a - 2 * soft + i] * Math.cos(k * Math.PI / 2) ** 2 + same[i] * Math.sin(k * Math.PI / 2) ** 2; }
	for (let i = 0; i < 0.4 * R; i++) y[n - 1 - i] *= i / (0.4 * R);
	write(join(audio, 'song.wav'), y);
	write(join(audio, 'song_clean.ogg'), level([she], -15)[0]);
	console.log('song.wav', (n / R).toFixed(2), 's, peaks at', loudest([y]).toFixed(2), 'loud', (20 * Math.log10(rms([y]))).toFixed(1), 'dB');
}
if (process.argv[1] === fileURLToPath(import.meta.url)) press();
