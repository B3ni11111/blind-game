// A car on a wet road (story/rain.gd). Its engine is the washing machine's motor, slowed down, and what
// its tyres throw up is the heavy rain, filtered. Only recordings, changed.
//
//   node tools/car.mjs     audio/car_loop.wav
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { R, read, write } from './sound.mjs';

const audio = join(dirname(dirname(fileURLToPath(import.meta.url))), 'audio');
const LONG = 6.0, OVER = 0.7; // seconds, and how much of the end is laid over the beginning, so that it goes round

const engine = read(join(audio, 'washer_loop.wav'), { af: 'asetrate=44100*0.7,aresample=44100,lowpass=f=600,bass=g=9:f=85' });
const tyres = read(join(audio, 'rain_out_loop.wav'), { af: 'asetrate=44100*0.86,aresample=44100,highpass=f=900,lowpass=f=5200' });
const rms = (x) => Math.sqrt(x.reduce((s, v) => s + v * v, 0) / x.length) || 1;
const all = Math.round((LONG + OVER) * R), y = new Float32Array(all);
const e = 0.11 / rms(engine), t = 0.085 / rms(tyres);
for (let i = 0; i < all; i++) y[i] = engine[i % engine.length] * e + tyres[i % tyres.length] * t;
const n = Math.round(LONG * R), over = Math.round(OVER * R), out = y.slice(0, n);
for (let i = 0; i < over; i++) out[i] = y[i] * Math.sin(Math.PI / 2 * i / over) + y[n + i] * Math.cos(Math.PI / 2 * i / over);
let top = 0;
for (const v of out) top = Math.max(top, Math.abs(v));
if (top > 0.9) for (let i = 0; i < out.length; i++) out[i] *= 0.9 / top;
write(join(audio, 'car_loop.wav'), out);
console.log('car_loop.wav');
