// Synthesizes the story's sounds (weather, dread, impacts) into audio/*.wav.
// Run:  node tools/gen_story_audio.mjs     then once:  godot --headless --path . --import
// Placeholders like the rest: swap any file for a real recording with the same name.
import fs from 'node:fs';
import path from 'node:path';
const SR = 44100, OUT = path.join(import.meta.dirname, '..', 'audio');
let seed = 4242;
const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const nz = () => rnd() * 2 - 1;
const buf = s => new Float32Array(Math.round(s * SR));
const TAU = Math.PI * 2;

function save(name, x, peakTo = 0.9) {
  let p = 1e-4; for (const v of x) p = Math.max(p, Math.abs(v));
  const b = Buffer.alloc(44 + x.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + x.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28);
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(x.length * 2, 40);
  for (let i = 0; i < x.length; i++) b.writeInt16LE(Math.round(x[i] / p * peakTo * 32767), 44 + i * 2);
  fs.writeFileSync(path.join(OUT, name + '.wav'), b);
}
// RBJ biquad
function filt(x, type, f, q = 0.707) {
  const y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0, b0, b1, b2, a1, a2;
  const set = fr => { const w = TAU * Math.min(fr, SR * .45) / SR, c = Math.cos(w), al = Math.sin(w) / (2 * q), a0 = 1 + al;
    if (type === 'lp') { b0 = (1 - c) / 2 / a0; b1 = (1 - c) / a0; b2 = b0; }
    else if (type === 'hp') { b0 = (1 + c) / 2 / a0; b1 = -(1 + c) / a0; b2 = b0; }
    else { b0 = al / a0; b1 = 0; b2 = -al / a0; }
    a1 = -2 * c / a0; a2 = (1 - al) / a0; };
  const dyn = typeof f === 'function'; set(dyn ? f(0) : f);
  for (let i = 0; i < x.length; i++) {
    if (dyn && i % 64 === 0) set(f(i / SR));
    const v = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v;
  } return y;
}
const noise = s => { const b = buf(s); for (let i = 0; i < b.length; i++) b[i] = nz(); return b; };
const mix = (d, s, g = 1, at = 0) => { const o = Math.round(at * SR); for (let i = 0; i < s.length && i + o < d.length; i++) if (i + o >= 0) d[i + o] += s[i] * g; return d; };
const env = (x, f) => { for (let i = 0; i < x.length; i++) x[i] *= f(i / SR); return x; };
const exp = k => t => Math.exp(-t * k);
function reverb(x, len = 1.6, wet = .3) { // Schroeder
  const y = new Float32Array(x.length);
  for (const d of [1557, 1617, 1491, 1422, 1277]) { const g = Math.pow(.001, d / SR / len), l = new Float32Array(d); let k = 0, lp = 0;
    for (let i = 0; i < x.length; i++) { const o = l[k]; lp = o * .7 + lp * .3; l[k] = x[i] + lp * g; y[i] += o * .2; k = (k + 1) % d; } }
  for (const d of [225, 556]) { const l = new Float32Array(d); let k = 0; for (let i = 0; i < y.length; i++) { const o = l[k], v = y[i] + o * .5; l[k] = v; y[i] = o - v * .5; k = (k + 1) % d; } }
  for (let i = 0; i < x.length; i++) y[i] = x[i] * (1 - wet) + y[i] * wet * 2; return y;
}
function loop(x, fade = .6) { const n = Math.round(fade * SR), m = x.length - n, y = x.slice(0, m);
  for (let i = 0; i < n; i++) { const k = i / n; y[i] = x[i] * Math.sqrt(k) + x[m + i] * Math.sqrt(1 - k); } return y; }
function tone(s, f, a, harm = [1]) { const b = buf(s); const ph = harm.map(() => rnd() * TAU);
  for (let i = 0; i < b.length; i++) { const t = i / SR, fr = typeof f === 'function' ? f(t) : f; let v = 0;
    for (let h = 0; h < harm.length; h++) { ph[h] += TAU * fr * (h + 1) / SR; v += Math.sin(ph[h]) * harm[h]; } b[i] = v * a(t); } return b; }
function drop(f = 1400, s = .22) { // a water drop: a tiny tick, then a rising bubble
  const b = tone(s, t => f * (1 + 2.2 * t / s * (t > .012 ? 1 : 0)), t => t < .012 ? 0 : Math.exp(-(t - .012) * 34) * Math.min(1, (t - .012) * 400));
  return mix(b, env(filt(noise(.02), 'hp', 2500), exp(260)), .5); }
const thud = (f = 70, k = 14, s = .6) => mix(tone(s, t => f * (1 + 1.4 * Math.exp(-t * 40)), exp(k)), env(filt(noise(s), 'lp', 420), exp(k * 2.2)), .7);
const sat = (x, g) => x.map(v => Math.tanh(v * g));

// --- weather and water ---
{ const s = 9.6; // rain on the house: a soft wide hiss that swells, and drops close by
  let r = filt(filt(noise(s), 'bp', 1500, .35), 'lp', 4200); r = env(r, t => .8 + .2 * Math.sin(t * .9) * Math.sin(t * 2.3 + 1));
  mix(r, filt(noise(s), 'lp', 240), .5);
  for (let i = 0; i < 260; i++) mix(r, env(filt(noise(.03), 'bp', rr(1800, 5200), 2), exp(180)), rr(.1, .5), rr(0, s - .05));
  save('rain_loop', loop(r)); }
{ const s = 6.6, r = env(filt(noise(s), 'hp', 3000), () => .05); // drops ticking on a window pane
  for (let i = 0; i < 95; i++) { const g = rr(.15, 1) ** 2, f = rr(1500, 3400); mix(r, mix(env(filt(noise(.05), 'bp', f, 5), exp(120)), tone(.05, f * .6, exp(150)), .3), g, rr(0, s - .06)); }
  save('window_rain_loop', loop(r)); }
[1250, 1600, 980].forEach((f, i) => save('drop_' + (i + 1), reverb(mix(buf(.7), drop(f)), .8, .22)));
{ const s = 7, r = buf(s); // thunder: a far crack rolling away
  mix(r, env(filt(noise(s), 'lp', t => 90 + 1500 * Math.exp(-t * 2.2)), t => Math.min(1, t * 9) * Math.exp(-t * .62) * (.6 + .4 * Math.sin(t * 7 + Math.sin(t * 3) * 3))));
  mix(r, tone(s, t => 38 + 6 * Math.sin(t * 2), t => .5 * Math.exp(-t * .7) * Math.min(1, t * 4))); save('thunder', reverb(r, 3, .35)); }

// --- him ---
{ // his humming: a slow waltz, half remembered, breathy and low (an original tune)
  const n = [[0, 1.5], [3, .5], [7, 1], [6, .9], [3, 1.1], [0, 1], [-2, .5], [0, 2.1], [5, 1.4], [3, .6], [2, 1], [-1, 1.2], [0, 2.4]];
  const total = n.reduce((a, b) => a + b[1], 0) * .82, r = buf(total + .4); let at = .1, last = 98;
  for (const [st, d] of n) { const f = 98 * 2 ** (st / 12), D = d * .82, from = last; last = f;
    const v = tone(D + .1, t => (from + (f - from) * Math.min(1, t / .13)) * (1 + .008 * Math.sin(TAU * 5.1 * t) * Math.min(1, t * 2)), t => Math.min(1, t * 9) * Math.min(1, Math.max(0, (D + .1 - t) * 7)), [1, .62, .4, .22, .13, .09, .05]);
    mix(r, filt(v, 'lp', 520), 1, at); mix(r, env(filt(noise(D), 'bp', 700, 1.2), t => .05 * Math.sin(Math.PI * t / D)), 1, at); at += D; }
  save('hum_loop', reverb(r, .7, .12)); }
{ const r = buf(5.2); // his breath, close: in through the nose, a wet rattle out
  mix(r, env(filt(noise(1.7), 'bp', t => 700 + 700 * t, 1.6), t => Math.sin(Math.PI * t / 1.7) ** 1.5 * .7), 1, .1);
  mix(r, env(filt(noise(2.3), 'bp', t => 620 - 110 * t, 1.1), t => Math.min(1, t * 5) * Math.exp(-t * 1.1) * (.75 + .25 * Math.sign(Math.sin(TAU * (23 - 3 * t) * t)))), 1.2, 2.2);
  mix(r, tone(2, t => 74 - 8 * t, t => .08 * Math.min(1, t * 5) * Math.exp(-t * 1.6), [1, .7, .5]), 1, 2.2); save('breath_loop', r); }

// --- dread (not in the room: in your head) ---
{ const s = 16.8, r = buf(s); // a low drone that beats against itself
  for (const [f, a] of [[36.7, 1], [37.05, .9], [55.1, .5], [55.6, .4], [73.2, .22], [77.9, .16]]) mix(r, tone(s, f, t => a * (.7 + .3 * Math.sin(t * .4 + f))));
  mix(r, env(filt(noise(s), 'bp', t => 180 + 60 * Math.sin(t * .5), 3), t => .5 + .4 * Math.sin(t * .37)), .5); save('dread_loop', loop(r, 1.6)); }
{ const s = 11.6, r = buf(s); // he is coming: high strings rubbing, a pulse underneath
  for (const f of [622, 660, 699, 1319, 1397]) mix(r, tone(s, t => f * (1 + .004 * Math.sin(TAU * 6.3 * t + f)), t => .16 * (.7 + .3 * Math.sin(TAU * 8 * t + f)), [1, .5, .33, .2]));
  let l = filt(r, 'lp', 2600); mix(l, tone(s, 49, t => .7 * Math.exp(-((t % .55) * 6)), [1, .5])); save('tension_loop', loop(l, .6)); }
{ const r = buf(4.2); // a riser that stops dead
  mix(r, env(filt(noise(4), 'bp', t => 200 * 2 ** (t * 1.25), 1.5), t => (t / 4) ** 2.2));
  for (const m of [1, 1.06, 1.5]) mix(r, tone(4, t => 110 * m * 2 ** (t * .55), t => .25 * (t / 4) ** 2, [1, .6, .4, .3])); save('riser', r); }
{ const s = 3.4; let r = buf(s); // THE hit: everything at once, from nothing
  for (const f of [311, 330, 466, 494, 932, 988, 1480, 2093, 2217]) mix(r, tone(s, t => f * (1 + .03 * Math.sin(TAU * 11 * t + f) - .05 * t), t => .34 * Math.exp(-t * 1.5), [1, .8, .6, .5, .4]));
  mix(r, env(filt(noise(s), 'bp', t => 2600 - 600 * t, .6), exp(2.4)), 2.4);
  mix(r, tone(s, t => 95 * Math.exp(-t * 1.6) + 30, t => 2.6 * Math.exp(-t * 2)));
  // a throat in it: a rough, falling scream
  mix(r, filt(sat(tone(s, t => (520 - 170 * t) * (1 + .07 * Math.sin(TAU * 31 * t)), t => Math.exp(-t * 1.7), [1, .9, .8, .7, .6, .5, .4]), 2), 'bp', 1350, 1.1), 2.6);
  save('sting_hit', reverb(sat(r, 1.4), 1.8, .2), .98); }
{ const r = buf(4); // something is there: one low struck string and its ghost
  mix(r, tone(4, t => 61.7 * (1 - .01 * t), t => Math.exp(-t * 1.1), [1, .8, .5, .4, .2])); mix(r, tone(4, 932, t => .1 * Math.exp(-t * 1.4) * Math.min(1, t * 30), [1, .3]));
  mix(r, tone(4, 988, t => .1 * Math.exp(-t * 1.2) * Math.min(1, t * 30))); mix(r, thud(55, 7, 1), 1.2); save('sting_soft', reverb(r, 2.6, .35)); }

// --- things that happen ---
{ const r = buf(2.4); mix(r, env(filt(noise(.08), 'hp', 1500), exp(60)), 1.6); mix(r, thud(180, 30, .2), .8); // a plate
  for (let i = 0; i < 34; i++) { const f = rr(1900, 7200); mix(r, tone(.5, f, exp(rr(9, 30)), [1, 0, .4]), rr(.08, .4), .004 + rnd() ** 2.3 * .9); } save('plate_smash', reverb(r, 1.1, .25)); }
{ const s = 1.15, x = filt(noise(s), 'bp', t => 420 + 160 * t, 5); // chair legs on a wooden floor
  mix(x, tone(s, t => 205 + 35 * Math.sin(t * 9), () => .3, [1, .9, .8, .7, .5, .4])); save('chair_scrape', reverb(env(x, t => Math.min(1, t * 12) * Math.min(1, (s - t) * 7) * (.55 + .45 * Math.sign(Math.sin(TAU * (34 + 8 * t) * t)))), .9, .2)); }
{ const s = 8, r = buf(s); for (let i = 0; i < 17; i++) { const at = rr(0, s - .6), f = rr(2300, 4600); mix(r, tone(.5, f, exp(22), [1, 0, .5, 0, .2]), rr(.2, .7), at); mix(r, env(filt(noise(.05), 'hp', 3000), exp(120)), .4, at); }
  save('cutlery_loop', reverb(r, .7, .15)); }
{ const r = buf(1.8); let at = 0; for (let k = 0; k < 13; k++) { const f = rr(3200, 6800); mix(r, tone(.3, f, exp(26), [1, .3, .4]), rr(.3, 1), at); at += rr(.03, .12); } save('keys_jingle', r); }
{ const r = buf(1.1); mix(r, thud(260, 60, .15), .8, .02); mix(r, env(filt(noise(.05), 'bp', 2600, 3), exp(90)), 1, .02); mix(r, thud(150, 26, .3), 1.3, .34); mix(r, env(filt(noise(.08), 'bp', 1500, 2), exp(60)), 1.2, .34); save('unlock', reverb(r, .8, .2)); }
{ const s = 1.9, x = buf(s); let ph = 0; for (let i = 0; i < x.length; i++) { const t = i / SR; ph += (26 + 30 * Math.sin(t * 2.1) ** 2 + 8 * Math.sin(t * 13)) / SR; if (ph > 1) { ph -= 1; x[i] = rr(.6, 1); } } // slow hinge
  const y = filt(x, 'bp', 640, 6); mix(y, filt(x, 'bp', 1480, 9), .8); mix(y, filt(x, 'bp', 2450, 9), .4); save('door_creak', reverb(env(y, t => Math.min(1, t * 4) * Math.min(1, (s - t) * 3)), 1.2, .3)); }
{ const r = buf(2.6); mix(r, thud(110, 18, .5), 1.4); mix(r, env(filt(noise(.05), 'bp', 1900, 2), exp(90)), .8); mix(r, tone(2.4, t => 100 * Math.exp(-t * .9), t => .5 * Math.exp(-t * 1.7), [1, .7, .5, .3])); save('power_cut', reverb(r, 2.2, .3)); }
{ const s = 7.4, r = buf(s); // two people fighting: feet, furniture, cloth, breath
  for (let i = 0; i < 15; i++) mix(r, thud(rr(60, 130), rr(9, 20), .5), rr(.5, 1.1), rr(0, s - .6));
  for (let i = 0; i < 16; i++) { const d = rr(.15, .4); mix(r, env(filt(noise(d), 'bp', rr(700, 2600), .8), t => Math.sin(Math.PI * t / d)), rr(.2, .5), rr(0, s - .5)); }
  for (let i = 0; i < 9; i++) { const d = rr(.18, .42), f = i % 2 ? rr(100, 135) : rr(290, 380); mix(r, filt(tone(d, t => f * (1.1 - .3 * t / d), t => Math.sin(Math.PI * t / d), [1, .9, .7, .6, .5, .3]), 'bp', i % 2 ? 560 : 1000, 1.2), .8, rr(0, s - .5)); }
  save('struggle_loop', loop(reverb(r, .7, .18), .5)); }
{ const r = buf(1.6); mix(r, env(filt(noise(.09), 'bp', 900, 1), exp(38)), 1.6); mix(r, thud(85, 16, .4), 1.6, .01); mix(r, env(filt(noise(.35), 'bp', t => 1600 - 2600 * t, 3), t => Math.sin(Math.PI * t / .35)), .5, .09); // the blade
  mix(r, filt(tone(.9, t => 150 - 60 * t, t => Math.min(1, t * 20) * Math.exp(-t * 3), [1, .9, .8, .6, .5]), 'bp', 620, 1), 1.3, .12); save('stab', reverb(r, .8, .15)); }
{ const r = buf(2.2); mix(r, thud(62, 10, .8), 1); mix(r, thud(48, 7, 1.2), 1.9, .38); mix(r, env(filt(noise(.5), 'lp', 700), exp(9)), .6, .38); mix(r, thud(150, 28, .2), .7, .86); save('body_fall', reverb(r, 1.1, .22)); }
{ const s = .9; save('cloth', env(filt(noise(s), 'bp', t => 1500 + 900 * Math.sin(t * 9), .8), t => Math.sin(Math.PI * t / s) * (.5 + .5 * Math.abs(Math.sin(t * 17))))); }
console.log('story audio written');
