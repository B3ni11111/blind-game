// The orange tree that a slice of orange cake is (scripts/feast.gd): it grows out of your plate, over you.
// Grown branch by branch, every one bent by its own weight; leaves, fruit and blossom where they belong.
// The oranges are lamps: how much of their light falls on every leaf and every twig is worked out here.
//   node tools/gen_tree.mjs [--preview=<png>] [--seed=<number>: another tree]
// Out:  models/orange.tree   how many dots (int32), then deflated floats, sixteen for each, as a MultiMesh wants them:
//       columns of the matrix: where it is | the middle of what it belongs to | the way it faces | when it comes, what it is, its own number
//       and the custom numbers: its colour, how big it is
// Nothing on it is green: green is something else in this game.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { execFileSync } from 'node:child_process';

const pv = process.argv.find(a => a.startsWith('--preview='))?.slice(10);
let S = +(process.argv.find(a => a.startsWith('--seed='))?.slice(7) ?? 3);
const rnd = () => { S = (S + 0x6D2B79F5) | 0; let t = Math.imul(S ^ (S >>> 15), 1 | S); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const R = (a, b) => a + (b - a) * rnd();
const add = (a, b, k = 1) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k], sub = (a, b) => add(a, b, -1), mul = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], len = a => Math.hypot(...a), nor = a => mul(a, 1 / (len(a) || 1));
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const lerp = (a, b, k) => a + (b - a) * k, mix = (a, b, k) => a.map((x, i) => lerp(x, b[i], k));
const smooth = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
const ball = () => { const z = R(-1, 1), a = R(0, 6.2832), r = Math.sqrt(1 - z * z); return [r * Math.cos(a), z, r * Math.sin(a)]; };
const side = d => { const u = nor(cross(d, Math.abs(d[1]) < .9 ? [0, 1, 0] : [1, 0, 0])); return [u, cross(d, u)]; };
const YOU = [0, .30, .46];       // your eyes, seen from the middle of your plate

// ---- wood
const wood = [], twigs = [];
function branch(p, d, to, r, long, level, s) { // (it leaves the way its mother was going, and turns away from her)
  const n = Math.max(4, Math.round(long / .022)), end = r * (level === 0 ? .62 : .84);
  let w = ball();
  for (let i = 0; i < n; i++) {
    const thick = k => lerp(r, end, k) * (level === 0 ? 1 + 1.1 * Math.exp(-k * 11) : 1), r0 = thick(i / n), r1 = thick((i + 1) / n);
    w = nor(add(w, ball(), .5));
    if (i < 6) d = nor(add(d, to, .34));
    const away = sub(p, YOU), near = len(away);
    d = nor(add(add(add(d, w, level === 0 ? .13 : .1), [0, 1, 0], level < 3 ? .035 : -.028 * (level - 2)), away, .05 * Math.max(0, .42 - near) / near)); // (up first, then down under its own weight; and not through your head)
    const q = add(p, d, long / n);
    wood.push({ a: p, b: q, ra: r0, rb: r1, s, level });
    if (level >= 3 && i % 2 === 1) twigs.push({ p: q, d, s: s + long / n, r: r1, level, tip: false });
    p = q; s += long / n;
  }
  if (end < .0013 || level > 8) { twigs.push({ p, d, s, r: end, level, tip: true }); return; }
  const m = level === 0 ? 6 : rnd() < .6 ? 2 : 3, [u, v] = side(d), a0 = R(0, 6.28);
  let share = Array.from({ length: m }, (_, i) => level === 0 ? R(.8, 1.2) : i === 0 ? R(1.5, 2.2) : R(.7, 1.1)); const sum = share.reduce((a, b) => a + b); share = share.map(x => x / sum);
  share.forEach((x, i) => {
    const a = a0 + i / m * 6.2832 + R(-.25, .25), tilt = level === 0 ? [.55, 1.0, .75, 1.15, .6, 1.05][i] + R(-.08, .08) : lerp(1.25, .1, x) + R(-.1, .15);
    const to = nor(add(mul(d, Math.cos(tilt)), add(mul(u, Math.cos(a)), mul(v, Math.sin(a))), Math.sin(tilt)));
    branch(p, d, to, end * Math.pow(x, 1 / 2.3), (level === 0 ? .42 : long * R(.7, .88)) * (.8 + .4 * x), level + 1, s);
  });
}
branch([0, 0, 0], nor([.05, 1, -.1]), nor([.05, 1, -.1]), .022, .46, 0, 0);
const FAR = Math.max(...twigs.map(t => t.s));

// ---- fruit: they hang; none next to another, and one of them right before your eyes
const fruit = [];
const tips = twigs.filter(t => t.tip || t.level >= 5).sort(() => rnd() - .5);
for (const t of tips) {
  if (fruit.length > 110) break;
  const r = R(.032, .04), c = add(t.p, [R(-.012, .012), -r - R(.025, .06), R(-.012, .012)]), d = len(sub(c, YOU));
  if (d < .3 || c[1] < .16 || fruit.some(f => len(sub(f.c, c)) < .115)) continue;
  fruit.push({ c, r, s: t.s, from: t.p });
}

// ---- dots
const out = [];
const put = (at, mid, face, birth, kind, colour, size) => out.push([at, mid, face, birth, kind, rnd(), colour, size]);
const lamp = (p, n) => { // what falls on it from the oranges round it
  let k = 0;
  for (const f of fruit) { const to = sub(f.c, p), d = len(to); if (d > .5) continue; k += (.35 + .65 * Math.abs(dot(n, mul(to, 1 / (d || 1))))) * Math.exp(-((d - f.r) ** 2) / .0085); }
  return Math.min(k, 1.3);
};
const NIGHT = [.20, .13, .52], LAMP = [1, .40, .05], BARK = [.86, .62, .58];
const lit = (base, k) => add(mul(base, 1), LAMP, k);
let area = 0; for (const w of wood) area += len(sub(w.b, w.a)) * (w.ra + w.rb + .004);
for (const w of wood) {
  const l = len(sub(w.b, w.a)), dir = nor(sub(w.b, w.a)), [u, v] = side(dir), n = l * (w.ra + w.rb + .004) / area * 24000, lines = Math.max(3, Math.round((w.ra + w.rb) * 3.14 / .0085));
  for (let i = 0; i < Math.floor(n) + (rnd() < n % 1 ? 1 : 0); i++) {
    const k = rnd(), a = (Math.floor(rnd() * lines) + R(-.13, .13) + R(-.13, .13)) / lines * 6.2832 + (w.s + l * k) * 3.2 + .5 * Math.sin((w.s + l * k) * 11), f = add(mul(u, Math.cos(a)), mul(v, Math.sin(a))), mid = add(w.a, dir, l * k), r = lerp(w.ra, w.rb, k);
    const at = add(mid, f, r);
    put(at, mid, f, (w.s + l * k) / FAR, 0, lit(mul(mix(BARK, NIGHT, smooth(.0, .8, (w.s + l * k) / FAR)), .55), .75 * lamp(at, f)), .52);
  }
}
let leaves = 0;
twigs.forEach((t, i) => {
  if (len(sub(t.p, YOU)) < .24) return;
  for (let j = 0; j < (t.tip ? 5 : 1); j++) {
    if (rnd() < .1) continue;
    leaves++;
    const [u, v] = side(t.d), a = i * 2.39996 + j * 2.1, o = add(mul(u, Math.cos(a)), mul(v, Math.sin(a)));
    let along = nor(add(add(o, t.d, .7), [0, -1, 0], .35)); const L = R(.042, .068), W = L * R(.2, .25), across = nor(cross(along, add([0, 1, 0], ball(), .5))), up = nor(cross(across, along));
    const base = add(t.p, along, .008), mid = add(base, along, L * .5), birth = Math.min(1, t.s / FAR);
    const dotAt = (x, y, size, bright) => { // x: across -1..1, y: 0..1 along; it is folded a little, and its tip hangs
      const w = W * Math.pow(Math.sin(Math.PI * Math.pow(y, .85)), .8), at = add(add(add(base, along, L * y), across, w * x), up, .32 * w * Math.abs(x) - .35 * L * y * y * y);
      const n = nor(add(up, across, -.32 * Math.sign(x))), k = lamp(at, n);
      put(at, base, n, birth, 1, lit(mul(NIGHT, bright), k * bright * 1.15), size);
    };
    for (let q = 0; q < 8; q++) dotAt(0, (q + .5) / 8, .45, 1);
    for (let q = 0; q < 26; q++) dotAt(q % 2 ? 1 : -1, (q + .5) / 26, .4, 1);
    for (let q = 0; q < 8; q++) dotAt(R(-.8, .8), R(.1, .9), .36, .45);
  }
});
for (const f of fruit) {
  const n = 230, b = Math.min(1, f.s / FAR);
  for (let i = 0; i < n; i++) {
    const y = 1 - (i + .5) / n * 2, r = Math.sqrt(1 - y * y), a = i * 2.39996 + R(-.12, .12), d = [Math.cos(a) * r, y, Math.sin(a) * r];
    put(add(f.c, d, f.r * (1 + R(-.012, .004))), f.c, d, b, 2, mix([1, .23, .01], [1, .5, .06], rnd() * .7), .8);
  }
  for (let i = 0; i < 9; i++) { const k = (i + .5) / 9, p = mix(add(f.c, [0, f.r, 0]), f.from, k); put(p, f.c, [0, 0, 1], b, 0, [.9, .5, .3], .4); }
}
const flowers = [];
for (const t of tips.slice().reverse()) {
  if (flowers.length > 150) break;
  const c0 = add(t.p, nor(add(t.d, ball(), .5)), .02);
  if (len(sub(c0, YOU)) < .3 || fruit.some(f => len(sub(f.c, c0)) < .07)) continue;
  for (let m = 0; m < 1 + Math.floor(rnd() * 3); m++) {
    const c = add(c0, ball(), .018), look = nor(add(ball(), sub(YOU, c), .8)), [u, v] = side(look), a0 = R(0, 6.28);
    flowers.push(c);
    for (let p = 0; p < 5; p++) {
      const a = a0 + p * 1.2566, o = add(mul(u, Math.cos(a)), mul(v, Math.sin(a))), q = cross(look, o);
      for (let i = 0; i < 9; i++) { const y = (i % 3 + .7) / 3, x = [-1, 0, 1][Math.floor(i / 3)] * .34 * Math.sin(Math.PI * Math.pow(y, .7)), at = add(add(add(c, o, .0165 * y), q, .0165 * x), look, .005 * y * y); put(at, c, look, Math.min(1, t.s / FAR), 3, i > 2 && i < 6 ? [.95, .9, 1] : [.8, .74, .95], .36); }
    }
    for (let i = 0; i < 6; i++) put(add(add(c, look, .006), ball(), .0035), c, look, Math.min(1, t.s / FAR), 3, [1, .75, .12], .4);
  }
}
for (let i = 0; i < 170; i++) { // petals, coming down
  const a = R(0, 6.28), r = 1.35 * Math.sqrt(rnd()), c = [Math.cos(a) * r, rnd(), Math.sin(a) * r], d = ball(), [u, v] = side(d);
  for (let j = 0; j < 9; j++) { const y = (j % 3 + .5) / 3 - .5, x = [-1, 0, 1][Math.floor(j / 3)] * .3 * Math.cos(y * 2.4); put(add(add(c, u, .017 * y), v, .017 * x), c, d, i / 170, 4, [.95, .9, 1], .38); }
}
const count = k => out.filter(o => o[4] === k).length;
console.log(`${out.length} dots: wood ${count(0)}, ${leaves} leaves ${count(1)}, ${fruit.length} oranges ${count(2)}, ${flowers.length} flowers ${count(3)}, petals ${count(4)}; ${Math.max(...out.map(o => o[0][1])).toFixed(2)} m high, twigs end after ${FAR.toFixed(2)} m`);

const f = new Float32Array(out.length * 16), q = (x, k) => Math.round(x * k) / k;
out.forEach(([at, mid, face, birth, kind, own, colour, size], i) => {
  const cols = [at.map(x => q(x, 4096)), mid.map(x => q(x, 4096)), face.map(x => q(x, 64)), [q(birth, 1024), kind, q(own, 4096)]];
  for (let row = 0; row < 3; row++) for (let c = 0; c < 4; c++) f[i * 16 + row * 4 + c] = cols[c][row];
  for (let c = 0; c < 3; c++) f[i * 16 + 12 + c] = q(colour[c], 128);
  f[i * 16 + 15] = q(size, 64);
});
const head = Buffer.alloc(4); head.writeInt32LE(out.length);
const file = path.join(import.meta.dirname, '..', 'models', 'orange.tree');
fs.writeFileSync(file, Buffer.concat([head, zlib.deflateSync(Buffer.from(f.buffer), { level: 9 })]));
console.log((fs.statSync(file).size / 1024).toFixed(0), 'KB');

if (pv) { // as your eyes see it: straight ahead, and looking up into it
  const W = 1000, H = 562, img = new Float32Array(W * 2 * H * 3);
  [[-.02, 0], [.62, 0]].forEach(([pitch, yaw], n) => {
    const F = H / 2 / Math.tan(75 * Math.PI / 360), cp = Math.cos(pitch), sp = Math.sin(pitch);
    for (const [at, mid, face, birth, kind, own, colour, size] of out) {
      let p = sub(kind === 4 ? add(at, [0, 1.7 * mid[1] - .1, 0]) : at, YOU);
      if (kind < 4 && kind !== 1 && kind !== 3 && dot(face, p) > 0) continue;
      const y = p[1] * cp + p[2] * sp, z = -(-p[1] * sp + p[2] * cp), x = p[0];
      if (z < .08) continue;
      let k = 1; if (kind === 2) k = .22 + .95 * Math.max(0, dot(face, nor([.25, .75, .6]))) + .35 * Math.pow(1 - Math.abs(dot(face, nor(p))), 2);
      const s = Math.max(.0036 * size / z * F, .55), X = W / 2 + x / z * F, Y = H / 2 - y / z * F, b = Math.min(1, (.0036 * size / z * F / .55) ** 1) * k;
      for (let j = Math.floor(Y - s); j <= Y + s; j++) for (let i = Math.floor(X - s); i <= X + s; i++) {
        if (i < 0 || j < 0 || i >= W || j >= H) continue;
        const d = Math.hypot(i + .5 - X, j + .5 - Y) / s, a = b * (1 - smooth(.35, 1, d)); if (a <= 0) continue;
        const o = (j * W * 2 + i + n * W) * 3; for (let c = 0; c < 3; c++) img[o + c] += colour[c] * a;
      }
    }
  });
  const ppm = Buffer.concat([Buffer.from(`P6 ${W * 2} ${H} 255\n`), Buffer.from(Uint8Array.from(img, x => Math.min(255, 255 * Math.pow(Math.min(1, x), 1 / 2.2))))]);
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'ppm_pipe', '-i', '-', pv], { input: ppm });
}
