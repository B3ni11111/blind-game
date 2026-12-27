// The tune of the house, and everybody who hums it. Their mother sang it (band.mjs presses the record
// out of this), Ruth has it from her, and their father took it: it is how you know where he is.
//
//   the call   low, a long way up, and two steps down       G#  D#--  C#  A#
//   the call   once more, from a step higher                A#  F#--  D#  C#
//   the sigh                                                C#  A#  G#--
//   the call   and home                                     G#  D#--  C#  A#  F#---
//
// Nothing is made up out of nothing: every note is a note somebody really hummed (audio/band/), cut
// out, made longer or shorter and moved to where it has to be.
//
//   node tools/motif.mjs     audio/hum_ruth.wav, hum_back.wav, hum_loop.wav (him) and hum_last.wav
//                            (then, for the record itself: band.mjs, and gen_song.mjs)
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, between, read, write } from './sound.mjs';

const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
export const OFF = 0.143; // she is tuned 14 cents above everybody else, and so are they

// [from, to (s, in a verse of 15.93), note (69 = 440 Hz), how strongly]
export const CALL = [56, 63, 61, 58];
export const HERS = [
	[0.00, 0.50, 56, 0.9], [0.56, 1.58, 63, 1.15], [1.64, 2.10, 61, 1.0], [2.16, 3.70, 58, 0.95],
	[4.78, 5.28, 58, 0.9], [5.34, 6.34, 66, 1.2], [6.40, 6.88, 63, 1.0], [6.94, 8.24, 61, 0.95],
	[8.50, 9.00, 61, 0.9], [9.04, 9.54, 58, 0.9], [9.60, 10.70, 56, 0.95],
	[11.16, 11.64, 56, 0.9], [11.70, 12.72, 63, 1.15], [12.78, 13.24, 61, 1.0], [13.30, 13.80, 58, 0.95], [13.86, 15.30, 54, 0.85],
];

// The notes there are to take from: [from, to (s, in the recording), the note it is]
export const VOICE = [[2.33, 2.96, 56.1], [3.16, 3.85, 55.8], [4.09, 4.35, 57.7], [4.69, 5.00, 54.0], [5.64, 5.98, 53.8], [7.54, 8.70, 58.1],
	[9.04, 9.56, 62.7], [9.93, 10.55, 60.4], [11.11, 11.66, 58.1], [12.04, 12.67, 55.2], [13.65, 14.30, 60.5], [14.47, 15.15, 57.3]];
const RUTH = [[0.65, 1.24, 56.2], [1.46, 2.14, 55.9], [2.38, 2.65, 57.7], [2.98, 3.48, 53.9], [5.84, 6.98, 58.1], [7.23, 7.87, 62.7],
	[8.00, 8.92, 60.5], [9.33, 9.93, 58.1], [11.95, 12.60, 60.5]];
const HIM = [[0.65, 1.95, 44.2], [2.70, 3.95, 42.1], [5.35, 6.30, 46.3], [6.55, 7.05, 50.9], [7.28, 7.85, 48.6], [8.45, 9.00, 46.4], [10.82, 11.30, 48.8], [12.35, 13.55, 41.4]];

/** One note of `source`, `need` seconds long, at `to` (a note): the one that has to be moved and
 *  stretched the least. */
function take(source, notes, to, need) {
	const cost = ([a, b, n]) => Math.abs(n - to) + 1.6 * Math.max(0, need / (b - a) - 1.7);
	const [a, b, n] = notes.reduce((q, s) => (cost(s) < cost(q) ? s : q));
	const cut = source.slice(Math.round((a - 0.03) * R), Math.round((b + 0.04) * R));
	const tempo = (b - a) / need;
	const moved = read(cut, { af: `rubberband=pitch=${2 ** ((to - n) / 12)}:tempo=${tempo}:formant=preserved:pitchq=quality:transients=smooth:window=long` });
	let top = 0;
	for (const v of moved) top = Math.max(top, Math.abs(v));
	let first = 0;
	while (first < moved.length && Math.abs(moved[first]) < top * 0.12) first++;
	return moved.subarray(Math.max(0, first - Math.round(0.012 * R)));
}

/** `notes` hummed one after the other out of `source`, `length` seconds of it. A note that follows
 *  close on another slides up or down into its place, as a throat does. */
export function sing(source, from, notes, length, db = -17) {
	const y = new Float32Array(Math.round(length * R)), GLIDE = Math.round(0.07 * R);
	notes.forEach(([a, b, note, much = 1, slide], i) => {
		const before = notes[i - 1], after = notes[i + 1];
		const close = before && a - before[1] < 0.12, on = after && after[0] - b < 0.12;
		const need = b - a + (on ? 0.09 : 0.14);
		const x = take(source, from, note + OFF, need + 0.1);
		const n = Math.round(need * R), out = new Float32Array(n);
		for (let k = 0, p = 0; k < n; k++) {
			out[k] = between(x, p);
			const up = close && k < GLIDE ? (before[2] - note) * 0.75 * (1 - k / GLIDE) ** 2 : slide ? slide * (k / n) ** 2 : 0;
			p += 2 ** (up / 12);
		}
		let e = 0;
		const l = Math.floor(n * 0.2), h = Math.floor(n * 0.8);
		for (let k = l; k < h; k++) e += out[k] ** 2;
		const g = 10 ** (db / 20) / (Math.sqrt(e / (h - l)) || 1) * much;
		const rise = (close ? 0.06 : 0.11) * R, fall = (on ? 0.09 : 0.22) * R, at = Math.round(a * R);
		for (let k = 0; k < n && at + k < y.length; k++) {
			const env = Math.min(1, k / rise, (n - k) / fall);
			y[at + k] += out[k] * g * Math.sin(env * Math.PI / 2) ** 2;
		}
	});
	return y;
}

const shift = (notes, by) => notes.map(([a, b, ...rest]) => [a + by, b + by, ...rest]);

function hum() {
	const ruth = read(join(audio, 'band', 'ruth_hum.wav')), him = read(join(audio, 'band', 'his_hum.wav'));
	write(join(audio, 'hum_ruth.wav'), sing(ruth, RUTH, shift(HERS, 0.45), 16.4, -19));
	// what she does when he has stopped one note short: she begins with it, and goes home
	const home = [[0.3, 1.8, 58, 0.95], ...shift(HERS.slice(8), -6.2)];
	write(join(audio, 'hum_back.wav'), sing(ruth, RUTH, home, 10.6, -19));
	// him: an octave under her, in no hurry, and never to the end
	const his = [
		[0.60, 1.20, 44, 0.9], [1.28, 2.56, 51, 1.1], [2.64, 3.20, 49, 0.95], [3.28, 4.55, 46, 0.9],
		[5.55, 6.15, 49, 0.85], [6.22, 6.85, 46, 0.85], [6.92, 8.30, 44, 0.9],
		[9.35, 9.95, 44, 0.9], [10.02, 11.30, 51, 1.1], [11.38, 11.95, 49, 0.95], [12.02, 13.40, 46, 0.85],
	];
	write(join(audio, 'hum_loop.wav'), sing(him, HIM, his, 14.3, -17));
	// the last time: three notes of the four, the third of them giving way under him
	const last = [[0.4, 1.3, 44, 0.8], [1.4, 3.1, 51, 0.95], [3.2, 4.3, 49, 0.6, -1.6]];
	write(join(audio, 'hum_last.wav'), sing(him, HIM, last, 4.6, -19));
	// when he burns (story/knife.gd, smoke.gd): the same tune, higher, harder and shaking, and he does not stop
	const shaking = 'vibrato=f=6:d=0.45,tremolo=f=7.5:d=0.4,acompressor=threshold=0.1:ratio=4:makeup=2';
	const burns = [
		[0.15, 0.75, 47, 1.0], [0.80, 2.05, 54, 1.25, -0.4], [2.10, 2.65, 52, 1.1], [2.70, 4.10, 49, 1.05, -1.2],
		[4.45, 5.00, 52, 1.0], [5.05, 6.20, 57, 1.3, -0.8], [6.25, 6.75, 54, 1.1], [6.80, 8.10, 52, 1.05, -1.5],
		[8.40, 9.00, 47, 1.0], [9.05, 10.50, 54, 1.35, -0.6], [10.55, 11.10, 52, 1.1], [11.15, 12.60, 49, 0.95, -2.0],
	];
	write(join(audio, 'hum_burn.wav'), read(sing(him, HIM, burns, 12.9, -15), { af: shaking }));
	// and the end of it: three notes, the third gives way, and there is no fourth
	const die = [[0.15, 1.25, 47, 1.1, -0.3], [1.35, 3.10, 54, 1.3, -0.8], [3.20, 4.90, 52, 0.9, -5.0]];
	write(join(audio, 'hum_die.wav'), read(sing(him, HIM, die, 5.2, -15), { af: shaking }));
	console.log('hum_ruth.wav, hum_back.wav, hum_loop.wav, hum_last.wav, hum_burn.wav, hum_die.wav');
}
if (process.argv[1] === fileURLToPath(import.meta.url)) hum();
