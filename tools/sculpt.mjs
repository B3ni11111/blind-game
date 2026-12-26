// A small sculpting kit for people (used by gen_people.mjs).
// A body is a list of layers (skin, shirt, trousers, hair, ...). Each layer is a set of soft
// shapes melted together (a signed distance field), so a body is one continuous surface:
// no joints, no seams. From it come a mesh (it hides what is behind the person) and dots
// spread evenly over the surface (denser on faces and hands), each with its normal, how deep
// it sits in a fold, and the bones that move it.
import fs from 'node:fs';
import zlib from 'node:zlib';

export const lerp = (a, b, t) => a + (b - a) * t, clamp = (x, a, b) => Math.min(b, Math.max(a, x));
export const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
let seed = 1;
export const setSeed = s => { seed = s; };
export const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
export const rr = (a, b) => a + (b - a) * rnd();
const hash = (x, y, z) => { let h = (x * 374761393 + y * 668265263 + z * 2147483647) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
export function noise(x, y, z) { // smooth value noise 0..1
  const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z); let u = x - X, v = y - Y, w = z - Z;
  u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
  const g = (a, b, c) => hash(X + a, Y + b, Z + c);
  return lerp(lerp(lerp(g(0, 0, 0), g(1, 0, 0), u), lerp(g(0, 1, 0), g(1, 1, 0), u), v), lerp(lerp(g(0, 0, 1), g(1, 0, 1), u), lerp(g(0, 1, 1), g(1, 1, 1), u), v), w);
}
export const ridge = (x, y, z) => 1.13 - Math.sqrt((2 * noise(x, y, z) - 1) ** 2 + .017); // a rounded crest

// --- frames (a bone's own space) ---
export function frame(o, rx = 0, ry = 0, rz = 0) { // rotation order: Z then X then Y
  const cx = Math.cos(rx), sx = Math.sin(rx), cy = Math.cos(ry), sy = Math.sin(ry), cz = Math.cos(rz), sz = Math.sin(rz);
  const R = [cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx, cx * sz, cx * cz, -sx, -sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx];
  return { o, R, w: p => [o[0] + R[0] * p[0] + R[1] * p[1] + R[2] * p[2], o[1] + R[3] * p[0] + R[4] * p[1] + R[5] * p[2], o[2] + R[6] * p[0] + R[7] * p[1] + R[8] * p[2]],
    d: p => [R[0] * p[0] + R[1] * p[1] + R[2] * p[2], R[3] * p[0] + R[4] * p[1] + R[5] * p[2], R[6] * p[0] + R[7] * p[1] + R[8] * p[2]] };
}
// --- shapes: {f(x,y,z) distance, c centre, r bounding radius} + how they join: k softness, sub = carve, b = bone(s) ---
export function put(fr, s) {
  if (!fr) return s;
  const { o, R } = fr, f = s.f;
  return { ...s, c: fr.w(s.c), f: (x, y, z) => { x -= o[0]; y -= o[1]; z -= o[2];
    return f(R[0] * x + R[3] * y + R[6] * z, R[1] * x + R[4] * y + R[7] * z, R[2] * x + R[5] * y + R[8] * z); } };
}
export function cone(a, b, ra, rb = ra, o = {}) { // a round cone between two points
  const bx = b[0] - a[0], by = b[1] - a[1], bz = b[2] - a[2], l2 = bx * bx + by * by + bz * bz || 1e-9, q = ra - rb, a2 = Math.max(l2 - q * q, 1e-9), il = 1 / l2;
  const f = (x, y, z) => { x -= a[0]; y -= a[1]; z -= a[2]; const Y = x * bx + y * by + z * bz, Z = Y - l2;
    const vx = x * l2 - bx * Y, vy = y * l2 - by * Y, vz = z * l2 - bz * Y, x2 = vx * vx + vy * vy + vz * vz, y2 = Y * Y * l2, z2 = Z * Z * l2, k = Math.sign(q) * q * q * x2;
    if (Math.sign(Z) * a2 * z2 > k) return Math.sqrt(x2 + z2) * il - rb;
    if (Math.sign(Y) * a2 * y2 < k) return Math.sqrt(x2 + y2) * il - ra;
    return (Math.sqrt(x2 * a2 * il) + Y * q) * il - ra; };
  return { k: .02, ...o, f, c: [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2], r: Math.sqrt(l2) / 2 + Math.max(ra, rb) };
}
export const ball = (c, r, o) => cone(c, [c[0], c[1] + 1e-4, c[2]], r, r, o);
export function egg(c, r, o = {}) { // an ellipsoid, optionally turned (o.rot = [x,y,z] radians)
  const s = { k: .02, ...o, c: [0, 0, 0], r: Math.max(...r), f: (x, y, z) => { const k0 = Math.hypot(x / r[0], y / r[1], z / r[2]), k1 = Math.hypot(x / (r[0] * r[0]), y / (r[1] * r[1]), z / (r[2] * r[2]));
    return k1 < 1e-6 ? -Math.min(...r) : k0 * (k0 - 1) / k1; } };
  return put(frame(c, ...(o.rot || [0, 0, 0])), s);
}
export function slab(c, h, r, o = {}) { // a rounded box (half sizes h)
  return put(frame(c, ...(o.rot || [0, 0, 0])), { k: .01, ...o, c: [0, 0, 0], r: Math.hypot(...h) + r, f: (x, y, z) => { const a = Math.abs(x) - h[0] + r, b = Math.abs(y) - h[1] + r, d = Math.abs(z) - h[2] + r;
    return Math.hypot(Math.max(a, 0), Math.max(b, 0), Math.max(d, 0)) + Math.min(Math.max(a, b, d), 0) - r; } });
}
// Cross-sections stacked along y: [y, half width, half depth, centre x, centre z, squareness (2 = oval)].
export function loft(rings, o = {}) {
  const n = rings.length, g = o.grow || 0, R = rings.map(q => [q[0], q[1] + g, q[2] + g, q[3] || 0, q[4] || 0, q[5] || 2]);
  const up = R[n - 1][0] > R[0][0]; if (!up) R.reverse();
  const at = (y, i) => { let k = 0; while (k < n - 2 && y > R[k + 1][0]) k++; const a = R[Math.max(k - 1, 0)][i], b = R[k][i], c = R[k + 1][i], d = R[Math.min(k + 2, n - 1)][i], t = clamp((y - R[k][0]) / (R[k + 1][0] - R[k][0]), 0, 1);
    return b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))); };
  const y0 = R[0][0], y1 = R[n - 1][0], rnd = o.round ?? .02; let m = 0, cx = 0, cz = 0;
  for (const q of R) { m = Math.max(m, Math.hypot(q[1] + Math.abs(q[3]), q[2] + Math.abs(q[4]))); }
  return { k: .03, ...o, c: [cx, (y0 + y1) / 2, cz], r: Math.hypot(m, (y1 - y0) / 2) + .02, f: (x, y, z) => {
    const Y = clamp(y, y0, y1), rx = at(Y, 1), rz = at(Y, 2), qx = x - at(Y, 3), qz = z - at(Y, 4), e = at(Y, 5), l = Math.hypot(qx, qz);
    const kk = e < 2.05 ? Math.hypot(qx / rx, qz / rz) : Math.pow(Math.pow(Math.abs(qx / rx), e) + Math.pow(Math.abs(qz / rz), e), 1 / e);
    let d = kk < 1e-5 ? -Math.min(rx, rz) : l * (1 - 1 / kk); if (o.disp) d += o.disp(x, y, z);
    d = Math.max(d, -Math.min(rx, rz)) + rnd; const dy = Math.max(y0 - y, y - y1) + rnd;
    return Math.hypot(Math.max(d, 0), Math.max(dy, 0)) + Math.min(Math.max(d, dy), 0) - rnd; } };
}
export const plane = (n, h, o = {}) => ({ k: .004, sub: true, ...o, c: [0, 0, 0], r: 1e9, f: (x, y, z) => x * n[0] + y * n[1] + z * n[2] - h }); // carves away the side n points from (d<0)

const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; };
function evalLayer(L, x, y, z, shapes = L.shapes) {
  let d = 1e3;
  for (const s of shapes) { const v = s.f(x, y, z); d = s.sub ? -smin(-d, v, s.k) : smin(d, v, s.k); }
  return L.disp ? d + L.disp(x, y, z) : d;
}
export function field(layers) { // the whole body: distance, and which layer is outermost
  return (x, y, z, sets) => { let d = 1e3, w = 0; for (let i = 0; i < layers.length; i++) { const v = evalLayer(layers[i], x, y, z, sets ? sets[i] : undefined); if (v < d) { d = v; w = i; } } return [d, w]; };
}

// --- surface: naive surface nets on a grid, block by block (blocks far from the surface are skipped) ---
export function mesh(layers, lo, hi, h) {
  const F = field(layers), B = 8, nx = Math.ceil((hi[0] - lo[0]) / h) + 1, ny = Math.ceil((hi[1] - lo[1]) / h) + 1, nz = Math.ceil((hi[2] - lo[2]) / h) + 1, D = new Float32Array(nx * ny * nz).fill(1);
  const R = B * h * .5 * 1.7321;
  for (let bz = 0; bz < nz; bz += B) for (let by = 0; by < ny; by += B) for (let bx = 0; bx < nx; bx += B) {
    const cx = lo[0] + (bx + B / 2) * h, cy = lo[1] + (by + B / 2) * h, cz = lo[2] + (bz + B / 2) * h;
    const sets = layers.map(L => { let best = 1e3; const ds = L.shapes.map(s => { const sp = Math.hypot(cx - s.c[0], cy - s.c[1], cz - s.c[2]) - s.r; if (sp > R + .12 && !s.sub) return 1e3; const v = s.f(cx, cy, cz); if (!s.sub) best = Math.min(best, v); return v; });
      return L.shapes.filter((s, i) => s.sub ? ds[i] < R * 1.8 + s.k + .02 : ds[i] * .5 - R < best + R + s.k + .03 && ds[i] < 1e2); });
    const lone = sets.every((s, i) => !s.some(q => !q.sub)); if (lone) continue;
    const c = F(cx, cy, cz, sets)[0]; if (c * .5 > R + .02) continue;
    const inside = c < -R * 2.2;
    for (let k = bz; k < Math.min(bz + B, nz); k++) for (let j = by; j < Math.min(by + B, ny); j++) for (let i = bx; i < Math.min(bx + B, nx); i++)
      D[i + nx * (j + ny * k)] = inside ? -1 : F(lo[0] + i * h, lo[1] + j * h, lo[2] + k * h, sets)[0];
  }
  const id = new Int32Array(nx * ny * nz).fill(-1), P = [], T = [], sx = 1, sy = nx, sz = nx * ny;
  const corner = [0, sx, sy, sx + sy, sz, sx + sz, sy + sz, sx + sy + sz], E = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) { const at = i + nx * (j + ny * k); let m = 0; for (let c = 0; c < 8; c++) if (D[at + corner[c]] < 0) m |= 1 << c; if (m === 0 || m === 255) continue;
    let x = 0, y = 0, z = 0, n = 0; for (const [a, b] of E) { const da = D[at + corner[a]], db = D[at + corner[b]]; if ((da < 0) === (db < 0)) continue; const t = da / (da - db); x += lerp(a & 1, b & 1, t); y += lerp(a >> 1 & 1, b >> 1 & 1, t); z += lerp(a >> 2, b >> 2, t); n++; }
    id[at] = P.length; P.push([lo[0] + (i + x / n) * h, lo[1] + (j + y / n) * h, lo[2] + (k + z / n) * h]); }
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const at = i + nx * (j + ny * k), a = D[at] < 0;
    for (const [s, u, v] of [[sx, sy, sz], [sy, sz, sx], [sz, sx, sy]]) { if (a === (D[at + s] < 0)) continue; const q = [id[at], id[at - u], id[at - u - v], id[at - v]]; if (q.some(e => e < 0)) continue;
      if (a) T.push([q[0], q[1], q[2]], [q[0], q[2], q[3]]); else T.push([q[0], q[2], q[1]], [q[0], q[3], q[2]]); } }
  return { P, T };
}
export function grad(F, p, e = .0016) { const [x, y, z] = p, g = [F(x + e, y, z)[0] - F(x - e, y, z)[0], F(x, y + e, z)[0] - F(x, y - e, z)[0], F(x, y, z + e)[0] - F(x, y, z - e)[0]], l = Math.hypot(...g) || 1; return [g.map(v => v / l), l / (2 * e)]; }
// How the surface bends just here: > 0 on a ridge (a lip, an eyelid, a fold of cloth), < 0 in a crease.
export function bend(F, p, n) { let r = 0; for (const d of [.0032, .0065, .013]) { const out = (d - F(p[0] + n[0] * d, p[1] + n[1] * d, p[2] + n[2] * d)[0]) / d, inn = (d + F(p[0] - n[0] * d, p[1] - n[1] * d, p[2] - n[2] * d)[0]) / d; r += clamp(inn, 0, 1) - clamp(out, 0, 1); } return r / 3; }
export const relief = (F, p, n) => clamp(.62 * sink(F, p, n) ** 1.5 + 1.15 * bend(F, p, n), 0, 1);
export function sink(F, p, n) { let o = 0, w = 1, t = 0; for (const d of [.008, .02, .045, .09]) { o += w * clamp((d - F(p[0] + n[0] * d, p[1] + n[1] * d, p[2] + n[2] * d)[0]) / d, 0, 1); t += w; w *= .7; } return 1 - o / t; }
// Which bones move this point: the shapes nearest to it decide (a finger is thin: it has a `soft` of its own).
export function bones(layer, p, soft = .02) {
  const w = {}; let best = 1e3, near = soft; const ds = []; for (const s of layer.shapes) { if (s.sub || s.b === undefined) continue; const v = s.f(...p); ds.push([v, s.b, s.soft || soft]); if (v < best) { best = v; near = s.soft || soft; } }
  for (const [v, b, q0] of ds) { const g = Math.exp(-(v - best) / Math.min(near, q0)); if (g < .02) continue; const list = typeof b === 'function' ? b(p) : [[b, 1]]; for (const [i, q] of list) if (q > 0) w[i] = (w[i] || 0) + g * q; }
  const top = Object.entries(w).map(([i, q]) => [+i, q]).sort((a, b) => b[1] - a[1]).slice(0, 3), sum = top.reduce((a, b) => a + b[1], 0) || 1; while (top.length < 3) top.push([top[0] ? top[0][0] : 0, 0]); return top.map(([i, q]) => [i, q / sum]);
}
// Dots spread evenly (never two too close): `space(p, layer)` = how far apart, in metres.
export function scatter(M, layers, space, tries = 7) {
  const F = field(layers), { P, T } = M, area = [], out = []; let tot = 0, min = 1;
  for (const t of T) { const [a, b, c] = t.map(i => P[i]), u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], A = Math.hypot(u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]) / 2, m = [(a[0] + b[0] + c[0]) / 3, (a[1] + b[1] + c[1]) / 3, (a[2] + b[2] + c[2]) / 3], s = space(m, F(...m)[1]); min = Math.min(min, s); tot += A / (s * s); area.push(tot); }
  const cell = .03, grid = new Map(), key = (i, j, k) => i * 73856093 ^ j * 19349663 ^ k * 83492791, N = Math.round(tot * tries);
  for (let n = 0; n < N; n++) { const q = rnd() * tot; let a = 0, b = area.length - 1; while (a < b) { const m = a + b >> 1; if (area[m] < q) a = m + 1; else b = m; }
    let u = rnd(), v = rnd(); if (u + v > 1) { u = 1 - u; v = 1 - v; } const [A, B, C] = T[a].map(i => P[i]), p = [0, 1, 2].map(i => A[i] + (B[i] - A[i]) * u + (C[i] - A[i]) * v);
    const s = space(p, F(...p)[1]) * .74, gi = p.map(x => Math.floor(x / cell)); let ok = true;
    for (let i = -1; ok && i < 2; i++) for (let j = -1; ok && j < 2; j++) for (let k = -1; ok && k < 2; k++) for (const e of grid.get(key(gi[0] + i, gi[1] + j, gi[2] + k)) || []) if ((e[0] - p[0]) ** 2 + (e[1] - p[1]) ** 2 + (e[2] - p[2]) ** 2 < s * s) { ok = false; break; }
    if (!ok) continue; const gk = key(...gi); if (!grid.has(gk)) grid.set(gk, []); grid.get(gk).push(p); out.push(p); }
  return out.map(p => { let g, l; for (let i = 0; i < 2; i++) { [g, l] = grad(F, p); const d = F(...p)[0] / Math.max(l, .4); p = [p[0] - g[0] * d, p[1] - g[1] * d, p[2] - g[2] * d]; } g = grad(F, p)[0]; const w = F(...p)[1]; return { p, n: g, w, ao: relief(F, p, g), size: 1 }; });
}
// --- files ---
export function savePng(file, w, h, px) { // px: Uint8 grey or rgb
  const ch = px.length / (w * h), raw = Buffer.alloc((w * ch + 1) * h); for (let y = 0; y < h; y++) { raw[y * (w * ch + 1)] = 0; Buffer.from(px.buffer, y * w * ch, w * ch).copy(raw, y * (w * ch + 1) + 1); }
  const tab = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ n >>> 1 : n >>> 1; return n >>> 0; }), crc = b => { let c = ~0; for (const v of b) c = tab[(c ^ v) & 255] ^ c >>> 8; return ~c >>> 0; };
  const chunk = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length); b.write(t, 4); d.copy(b, 8); b.writeUInt32BE(crc(b.subarray(4, 8 + d.length)), 8 + d.length); return b; }, hd = Buffer.alloc(13); hd.writeUInt32BE(w); hd.writeUInt32BE(h, 4); hd[8] = 8; hd[9] = ch === 3 ? 2 : 0;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', hd), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
}
