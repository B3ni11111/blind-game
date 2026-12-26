// The one face you never see: your own. By the fire you feel it, and what you feel you see (scripts/warmth.gd).
// A sculpture of Mara's face from the front, written down as numbers: which way every point of it looks,
// how near it is, and what it is made of. The light is not in it: that is the fire's (shaders/warmth.gdshader).
// Run:  node tools/gen_face.mjs [--small] [--preview=<picture>]
// Out:  models/mara.face   width, height (int32), then deflated half floats: rgba = looks right, looks up, how near (cm), what it is
//       (0 nothing, 0.25 hair, 0.5 lashes and brows, 0.75 lips, 1 skin); once calm, once with a smile.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { cone, ball, egg, noise, smooth, clamp, lerp, savePng, setSeed, rr } from './sculpt.mjs';

const args = process.argv.slice(2), SMALL = args.includes('--small'), pv = args.find(a => a.startsWith('--preview='))?.slice(10);
const W = SMALL ? 256 : 640, H = SMALL ? 320 : 800;
const EYE = [0, .035, .80], AT = [0, .1, .03], TALL = .292; // where she is seen from, and how much of her

// Everything in the size of a grown man's head: the chin is 0, the crown .235; x to our right, z towards us.
function face(s) { // s: how much she smiles
  const both = f => [-1, 1].flatMap(f), line = (pts, r0, r1, o) => pts.slice(1).map((p, i) => cone(pts[i], p, lerp(r0, r1, i / Math.max(pts.length - 2, 1)), lerp(r0, r1, (i + 1) / Math.max(pts.length - 1, 1)), o));
  const up = .0066 * s, out = .0042 * s, lift = .0044 * s;
  const skin = [
    egg([0, .152, -.014], [.0765, .083, .094]), egg([0, .149, .034], [.0605, .053, .051], { k: .03 }), egg([0, .088, .022], [.0578, .063, .061], { k: .03 }), egg([0, .1, -.05], [.056, .06, .045]),
    ...both(q => cone([q * .0465, .058, -.004], [q * .0175, .0235, .054], .0178, .0156, { k: .028 })), egg([0, .0185, .0665], [.0158, .0132, .0132], { k: .02 }),
    ...both(q => [egg([q * (.0372 + out * .5), .0775 + lift, .0545], [.0245, .0205, .0225], { k: .03 }), egg([q * .0348, .055, .0455], [.0238, .0268, .026], { k: .032 })]),
    cone([0, .02, .0], [0, -.09, -.026], .0335, .031, { k: .02 }),
    // the brow, hardly there, and where the eyes lie
    ...both(q => cone([q * .012, .1255, .0815], [q * .043, .127, .066], .0062, .0056, { k: .018 })), ...both(q => egg([q * .0318, .1105, .0935], [.0182, .0102, .0125], { sub: true, k: .016 })),
    // the eyes are shut: a round lid over each, and the line where it ends
    ...both(q => egg([q * .0316, .1068, .0645], [.0152, .0132, .0142], { k: .0075 })), ...both(q => line([[q * .0186, .1036, .0752], [q * .0245, .1006 + lift * .3, .0789], [q * .0318, .0993 + lift * .35, .0796], [q * .039, .1006 + lift * .35, .0764], [q * .0452, .1032 + lift * .2, .0695]], .001, .0009, { sub: true, k: .0032 })),
    ...both(q => line([[q * .0195, .1132, .077], [q * .031, .1163, .0782], [q * .0425, .1142, .0708]], .0007, .0007, { sub: true, k: .004 })), ...both(q => egg([q * .0325, .0925 + lift * .5, .0725], [.0155, .0042, .0062], { k: .009 })),
    // a small nose
    cone([0, .1165, .0765], [0, .088, .0905], .0054, .0066, { k: .017 }), egg([0, .0818, .0945], [.0088, .0079, .0084], { k: .0095 }), ...both(q => egg([q * (.0096 + out * .35), .0782, .0868], [.0057, .0055, .0079], { k: .0072, rot: [.15, q * .25, 0] })),
    ...both(q => egg([q * .0052, .0727, .0915], [.0031, .0024, .0046], { sub: true, k: .0022, rot: [-.25, q * .3, q * .3] })), ...both(q => egg([q * (.0182 + out * .4), .0752, .0872], [.0022, .0044, .0034], { sub: true, k: .0075 })),
    // the mouth
    egg([0, .0565, .0655], [.0305, .0215, .0185], { k: .019 }), egg([0, .0668, .0888], [.0024, .0052, .0026], { sub: true, k: .007 }), ...both(q => cone([q * .0036, .0715, .0852], [q * .0052, .0632, .0862], .0011, .0013, { k: .0042 })),
    ...both(q => line([[0, .0598, .0862], [q * .0052, .0613, .0863], [q * .0135, .0586 + up * .3, .0825], [q * (.0212 + out), .0554 + up, .0745]], .0033, .0014, { k: .0042 })),
    ...both(q => line([[0, .0508, .0862], [q * .0085, .0512 + up * .1, .0846], [q * (.0195 + out), .0545 + up * .9, .0752]], .0051, .0016, { k: .0042 })),
    egg([0, .0412, .0868], [.0142, .0038, .0062], { sub: true, k: .0105 }),
    ...both(q => line([[0, .0561 - up * .1, .0905], [q * .0055, .0566, .0898], [q * .0125, .0555 + up * .35, .0862], [q * (.0222 + out), .0552 + up * 1.15, .0765]], .0009, .0008, { sub: true, k: .0026 })),
    ...both(q => ball([q * (.0243 + out), .0553 + up * 1.2, .0735], .0021 + .0012 * s, { sub: true, k: .0075 })), ...(s > 0 ? both(q => egg([q * .0345, .0735 + lift, .0632], [.0165, .0125, .0125 + .0018 * s], { k: .013 })) : []),
    ...both(q => egg([q * .0765, .098, -.012], [.0062, .0275, .0165], { k: .007, rot: [-.15, q * -.35, q * .1] })), ...both(q => egg([q * .0825, .101, -.006], [.005, .0185, .0095], { sub: true, k: .005, rot: [-.15, q * -.35, q * .1] })),
  ];
  // Her hair: a parting, drawn to both sides, and two plaits in front of her shoulders
  const cap = [egg([0, .156, -.0135], [.0808, .086, .1035]), ...both(q => egg([q * .0655, .121, -.02], [.0165, .044, .037], { k: .03, rot: [0, 0, q * .1] })), egg([0, .0975, .074], [.0605, .083, .082], { sub: true, k: .008 }), cone([0, .213, .09], [0, .247, .02], .0024, .0022, { sub: true, k: .009 })];
  const along = (q, t) => [q * (.0775 + .004 * Math.sin(t * 5)), lerp(.074, -.13, t), lerp(-.022, .035, smooth(0, .6, t))];
  const plait = both(q => Array.from({ length: 13 }, (_, i) => { const t = i / 13, a = along(q, t), b = along(q, t + .105), v = i % 2 ? 1 : -1; return cone([a[0] + v * .0056, a[1], a[2]], [b[0] - v * .004, b[1], b[2]], .0128, .0092, { k: .0022 }); }));
  setSeed(5);
  const lash = both(q => Array.from({ length: 17 }, (_, i) => { const t = (i + .5) / 17, x = lerp(.0195, .0462, t), y = lerp(.1034, .1029, t) - .0043 * Math.sin(Math.PI * t) + lift * .3, z = lerp(.0757, .069, t) + .0042 * Math.sin(Math.PI * t), l = .0058 * (.55 + .45 * Math.sin(Math.PI * Math.min(1, t * 1.05))) * rr(.85, 1.1), a = (t - .45) * 1.1;
    return cone([q * x, y + .0004, z], [q * (x + l * .55 * a), y - l * .62, z + l * .6], .00042, .00016, { k: .0004 }); }));
  const strand = (x, y, z) => { const q = Math.abs(x) + .0001, a = Math.atan2(q, .22 - y) * 34 + z * 30; return .001 * Math.sin(a * 5 + 5 * noise(x * 60, y * 25, z * 25)) + .0006 * Math.sin(a * 9.3 + 3 * noise(x * 90, y * 40, z * 40)); };
  const twist = (x, y, z) => .0008 * Math.sin((y + Math.abs(Math.abs(x) - .077)) * 1050 + 4 * noise(x * 90, y * 90, z * 90));
  const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; };
  const sets = [skin, cap, plait, lash].map(L => L.map(o => ({ f: o.f, k: o.k, sub: o.sub, c: o.c, r: o.r }))), of = (L, x, y, z) => { let d = 1; for (const o of L) { if (o.r < 1) { const g = Math.hypot(x - o.c[0], y - o.c[1], z - o.c[2]) - o.r; if (o.sub ? g > .03 : g > d + .04) continue; } const v = o.f(x, y, z); d = o.sub ? -smin(-d, v, o.k) : smin(d, v, o.k); } return d; };
  return (x, y, z) => { let d = of(sets[0], x, y, z), w = 1; const h = of(sets[1], x, y, z), c = h < .02 ? h + strand(x, y, z) : h; if (c < d) { d = c; w = .25; } if (y < .1 && Math.abs(x) > .045) { const p = of(sets[2], x, y, z), e = p < .02 ? p + twist(x, y, z) : p; if (e < d) { d = e; w = .25; } } if (y > .092 && y < .108 && z > .06) { const l = of(sets[3], x, y, z); if (l < d) { d = l; w = .5; } } return [d, w]; };
}

function map(s) {
  const F = face(s), out = new Float32Array(W * H * 4), sub = (a, b) => a.map((v, i) => v - b[i]), unit = v => { const l = Math.hypot(...v) || 1; return v.map(x => x / l); }, fwd = unit(sub(AT, EYE)), rt = unit([-fwd[2], 0, fwd[0]].map(v => v)), up = [rt[1] * fwd[2] - rt[2] * fwd[1], rt[2] * fwd[0] - rt[0] * fwd[2], rt[0] * fwd[1] - rt[1] * fwd[0]], far = Math.hypot(...sub(AT, EYE));
  let above = new Float32Array(W).fill(-1);
  for (let j = 0; j < H; j++) { const now = new Float32Array(W).fill(-1); let left = -1;
    for (let i = 0; i < W; i++) {
      const a = ((i + .5) / W - .5) * TALL * W / H / far, b = (.5 - (j + .5) / H) * TALL / far, d = unit([0, 1, 2].map(k => fwd[k] + rt[k] * a + up[k] * b));
      let t = Math.min(left > 0 ? left : 9, above[i] > 0 ? above[i] : 9); t = t < 9 ? Math.max(t - .02, .62) : .62; let hit = null;
      for (let n = 0; n < 70 && t < 1.0; n++) { const p = [0, 1, 2].map(k => EYE[k] + d[k] * t), q = F(...p); if (q[0] < .00012) { hit = [p, q[1]]; break; } t += Math.max(q[0] * .8, .00012); }
      left = hit ? t : -1; now[i] = left; if (!hit) continue;
      const [p, w] = hit, e = w === .25 ? .0005 : .0007, g = unit([F(p[0] + e, p[1], p[2])[0] - F(p[0] - e, p[1], p[2])[0], F(p[0], p[1] + e, p[2])[0] - F(p[0], p[1] - e, p[2])[0], F(p[0], p[1], p[2] + e)[0] - F(p[0], p[1], p[2] - e)[0]]);
      let what = w; if (w === 1) { const q = Math.abs(p[0]), lip = p[1] > .0462 && p[1] < .0645 && q < .0222 ? smooth(.0222, .017, q) * (p[1] > .056 ? smooth(lerp(.0632, .0565, q / .0225), lerp(.0622, .0555, q / .0225), p[1]) : smooth(.0462, .048, p[1] - q * .12)) : 0; what = lerp(1, .75, lip);
        const by = lerp(.1268, .1262, q / .05) + .0036 * Math.sin(Math.PI * clamp((q - .012) / .036, 0, 1)), br = smooth(.011, .015, q) * smooth(.05, .042, q) * smooth(.0034, .0012, Math.abs(p[1] - by)) * (.55 + .45 * Math.sin((q * 2.2 + (p[1] - by) * 3) * 1900 + 4 * noise(p[0] * 500, p[1] * 500, 0))); if (br > .25) what = lerp(1, .5, clamp(br, 0, 1)); }
      const n = [g[0] * rt[0] + g[1] * rt[1] + g[2] * rt[2], g[0] * up[0] + g[1] * up[1] + g[2] * up[2]]; out.set([n[0], n[1], (p[2]) * 100, what], (j * W + i) * 4); }
    above = now; } return out;
}

// What the shader does with it (shaders/warmth.gdshader), to look at without the game.
const FIRES = [[-15, -21, 23], [1, -25, 26], [15, -21, 23]]; // three tongues of one fire: in cm from the middle of her face
function light(m, heat, K = [1, 1, 1]) {
  const px = new Uint8Array(W * H * 3), cm = TALL * 100 / H, at = (x, y) => { const i = Math.round(x / cm + W / 2 - .5), j = Math.round(H / 2 - y / cm - .5); if (i < 0 || j < 0 || i >= W || j >= H) return -99; const o = (j * W + i) * 4; return m[o + 3] > 0 ? m[o + 2] : -99; };
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const o = (j * W + i) * 4, w = m[o + 3]; if (w <= 0) continue; const nx = m[o], ny = m[o + 1], nz = Math.sqrt(Math.max(0, 1 - nx * nx - ny * ny)), P = [(i + .5 - W / 2) * cm, (H / 2 - j - .5) * cm, m[o + 2]]; let sum = 0, shine = 0;
    FIRES.forEach((f, q) => { const L = [f[0] - P[0], f[1] - P[1], f[2] - P[2]], d = Math.hypot(...L); L.forEach((v, k) => { L[k] = v / d; }); const l = nx * L[0] + ny * L[1] + nz * L[2]; if (l <= 0) return; let sh = 1;
      for (let k = 0, t = .3; k < 12 && sh > 0; k++, t *= 1.36) { const h = at(P[0] + L[0] * t, P[1] + L[1] * t), over = h - (P[2] + L[2] * t) - .04; if (over > 0) sh = Math.min(sh, 1 - clamp(over / (.05 + .12 * t), 0, 1)); }
      const g = K[q] * sh * (30 / d) ** 1.2; sum += g * l; const hl = Math.hypot(L[0], L[1], L[2] + 1), s = Math.max(0, (nx * L[0] + ny * L[1] + nz * (L[2] + 1)) / hl); shine += g * (w > .7 && w < .85 ? .5 * s ** 60 : w > .9 ? .1 * s ** 14 : .12 * s ** 24); });
    const v = Math.pow(clamp(sum / 1.7, 0, 1.6), lerp(4.6, 1.35, heat)) * lerp(.5, 1.0, heat) + shine * (.12 + heat * .4), dim = w < .3 ? .5 : w < .6 ? .22 : 1, e = v * dim * dark(j, i), c = [e * 1.35, Math.pow(e, 1.6) * .62 + e * .05, Math.pow(e, 2.6) * .2], p = (j * W + i) * 3; for (let k = 0; k < 3; k++) px[p + k] = 255 * Math.pow(1 - Math.exp(-c[k] * 1.5), 1 / 1.25); }
  return px;
}
const dark = (j, i) => { const x = ((i + .5) / W - .5) * TALL * W / H, y = AT[1] + (.5 - (j + .5) / H) * TALL, e = Math.hypot((Math.abs(x) - .0325) / .0225, (y - .1035) / .0115); return lerp(.05, 1, smooth(.45, 1.6, e)) * smooth(-.034, .012, y); }; // (your own eyes you do not see. And it ends under your chin)

const t0 = Date.now(), maps = [map(0), map(1)]; console.log('sculpted in', ((Date.now() - t0) / 1000).toFixed(1), 's');
if (!SMALL) { const half = new Uint16Array(W * H * 8), f = new Float32Array(1), u = new Uint32Array(f.buffer), h = v => { f[0] = v; const x = u[0], s = x >>> 16 & 0x8000, e = (x >>> 23 & 255) - 112, m = x & 0x7fffff; return e <= 0 ? s : e > 30 ? s | 0x7bff : s | e << 10 | m >>> 13; }; let i = 0; for (const m of maps) for (const v of m) half[i++] = h(v);
  const head = Buffer.alloc(8); head.writeInt32LE(W); head.writeInt32LE(H, 4); fs.writeFileSync(path.join(import.meta.dirname, '..', 'models', 'mara.face'), Buffer.concat([head, zlib.deflateSync(Buffer.from(half.buffer), { level: 9 })])); }
if (pv) { const shows = [[0, 'n'], [1, 'n'], [0, .05, [.9, .5, .3]], [0, .25, [.3, .6, .9]], [0, .5, [1, .6, .25]], [0, .8, [.4, .8, 1]], [1, 1, [1, 1, .7]], [0, .6, [1, .2, 0]]], px = new Uint8Array(W * shows.length * H * 3); shows.forEach(([m, heat, K], v) => { let one; if (heat === 'n') { one = new Uint8Array(W * H * 3); for (let k = 0; k < W * H; k++) if (maps[m][k * 4 + 3] > 0) { const nx = maps[m][k * 4], ny = maps[m][k * 4 + 1], nz = Math.sqrt(Math.max(0, 1 - nx * nx - ny * ny)), q = clamp(.1 + .8 * Math.max(0, -.45 * nx + .5 * ny + .74 * nz), 0, 1), w = maps[m][k * 4 + 3], c = w < .3 ? [105, 85, 70] : w < .6 ? [90, 70, 60] : [lerp(215, 225, w), lerp(130, 190, clamp((w - .75) * 4, 0, 1)), lerp(125, 170, clamp((w - .75) * 4, 0, 1))]; one.set(c.map(x => x * q), k * 3); } } else one = light(maps[m], heat, K); for (let j = 0; j < H; j++) px.set(one.subarray(j * W * 3, (j + 1) * W * 3), (j * W * shows.length + v * W) * 3); }); savePng(pv, W * shows.length, H, px); }
