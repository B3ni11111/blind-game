// Draws how people stand and what they hold, from any side, out of what a test run has written down
// (--poses=<file>: also with --headless, so nobody's screen or graphics card is needed).
//   node tools/poses.mjs <poses> <out.png> [--shot=<part of its name>] [--who=Danny,Ruth] [--view=front,side,hands,you] [--size=360] [--cols=6]
// One picture for every shot, person and view, in rows; their names are printed in that order.
//   front / side / back / top: all of them. hands: both hands, close. right / left: one of them. you: what you would see
import fs from 'node:fs';
import { savePng } from './sculpt.mjs';

const [file, out, ...opts] = process.argv.slice(2);
const opt = Object.fromEntries(opts.map((o) => o.replace(/^--/, '').split('=')));
const size = Number(opt.size ?? 360), cols = Number(opt.cols ?? 6);
const views = (opt.view ?? 'front,side').split(','), only = opt.who?.split(',');
const things = {}, shots = [];
for (const l of fs.readFileSync(file, 'utf8').split('\n')) {
	if (!l.trim()) continue;
	let o; try { o = JSON.parse(l); } catch { continue; } // (the last line of a run that was stopped)
	if (o.thing) things[o.thing] = o.dots;
	else if (!opt.shot || opt.shot.split(',').some((s) => o.shot.includes(s))) shots.push(o);
}
const bodies = {};
const body = (look) => bodies[look] ??= (() => {
	const f = fs.readFileSync(new URL(`../models/${look}.body`, import.meta.url)), hl = f.readUInt32LE(0), head = JSON.parse(f.subarray(4, 4 + hl));
	return { n: head.dots, d: new Float32Array(f.buffer.slice(f.byteOffset + 4 + hl, f.byteOffset + 4 + hl + head.dots * 64)) };
})();
// everything as dots in the world: x y z, nx ny nz, how bright, what (0 a body, 1 a thing)
const cloud = (shot, near) => {
	const pts = [];
	for (const p of shot.who) {
		if (Math.hypot(p.at[0] - near[0], p.at[2] - near[2]) > 2.6) continue;
		const { n, d } = body(p.look), R = p.rows;
		for (let i = 0; i < n; i++) {
			const o = i * 16, ws = [d[o + 2], d[o + 6], 1 - d[o + 2] - d[o + 6]], q = [0, 0, 0], m = [0, 0, 0];
			for (let k = 0; k < 3; k++) {
				const w = ws[k]; if (w < .002) continue;
				const b = Math.round(d[o + 1 + k * 4]) * 12;
				for (let j = 0; j < 3; j++) {
					const r = b + j * 4;
					q[j] += w * (R[r] * d[o + 3] + R[r + 1] * d[o + 7] + R[r + 2] * d[o + 11] + R[r + 3]);
					m[j] += w * (R[r] * d[o] + R[r + 1] * d[o + 4] + R[r + 2] * d[o + 8]);
				}
			}
			pts.push([...q, ...m, .35 + .65 * d[o + 14], 0]);
		}
		for (const h of p.holds) {
			const D = things[h.key] ?? [], X = h.xf;
			for (let i = 0; i < D.length; i += 6) {
				const at = (k, a) => X[k] * D[i + a] + X[3 + k] * D[i + a + 1] + X[6 + k] * D[i + a + 2];
				pts.push([at(0, 0) + X[9], at(1, 0) + X[10], at(2, 0) + X[11], at(0, 3), at(1, 3), at(2, 3), 1, 1]);
			}
		}
	}
	return pts;
};
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const unit = (a) => { const l = Math.hypot(...a) || 1; return a.map((v) => v / l); };
function draw(pts, lines, at, dir, wide, eye) { // dir: the way we look. eye: from there, else from far away
	const px = new Uint8Array(size * size * 3), Z = new Float32Array(size * size).fill(1e9), f = unit(dir);
	const r = unit(cross(f, Math.abs(f[1]) > .95 ? [0, 0, -1] : [0, 1, 0])), u = cross(r, f), sc = size / wide;
	const to = (p) => { const v = [p[0] - at[0], p[1] - at[1], p[2] - at[2]], z = dot(v, f); if (eye) { if (z < .05) return null; const k = size / 1.535 / z; return [size / 2 + dot(v, r) * k, size / 2 - dot(v, u) * k, z]; } return [size / 2 + dot(v, r) * sc, size / 2 - dot(v, u) * sc, z]; };
	const lamp = unit([r[0] * -.5 + u[0] * .7 - f[0] * .8, r[1] * -.5 + u[1] * .7 - f[1] * .8, r[2] * -.5 + u[2] * .7 - f[2] * .8]);
	const seen = [];
	for (const p of pts) {
		const s = to(p); if (!s) continue;
		const x = s[0] | 0, y = s[1] | 0; if (x < -4 || y < -4 || x > size + 4 || y > size + 4) continue;
		const c = Math.max(1, Math.min(4, Math.round((eye ? size / 1.535 / s[2] : sc) * (p[7] ? .0035 : .0062))));
		for (let a = -c; a <= c; a++) for (let b = -c; b <= c; b++) { const X = x + a, Y = y + b; if (X >= 0 && Y >= 0 && X < size && Y < size && s[2] < Z[Y * size + X]) Z[Y * size + X] = s[2]; }
		seen.push([x, y, s[2], p]);
	}
	const put = (x, y, c, k) => { if (x < 0 || y < 0 || x >= size || y >= size) return; const i = (y * size + x) * 3; for (let j = 0; j < 3; j++) px[i + j] = Math.min(255, px[i + j] + c[j] * k); };
	for (const l of lines) {
		const a = to(l), b = to(l.slice(3)); if (!a || !b) continue;
		const n = Math.min(2000, Math.ceil(Math.hypot(a[0] - b[0], a[1] - b[1])) + 1);
		for (let i = 0; i <= n; i++) { const k = i / n, x = (a[0] + (b[0] - a[0]) * k) | 0, y = (a[1] + (b[1] - a[1]) * k) | 0, z = a[2] + (b[2] - a[2]) * k; if (x >= 0 && y >= 0 && x < size && y < size) put(x, y, [40, 74, 110], z < Z[y * size + x] + .01 ? 1 : .28); }
	}
	for (const [x, y, z, p] of seen) {
		if (x < 0 || y < 0 || x >= size || y >= size || z > Z[y * size + x] + .012) continue;
		const n = unit([p[3], p[4], p[5]]), face = -dot(n, f); if (face < -.05) continue;
		const k = (.13 + .87 * Math.max(0, dot(n, lamp)) ** 1.3) * p[6], c = p[7] ? [255, 150, 40] : [215, 222, 235];
		put(x, y, c, k * .8); put(x + 1, y, c, k * .45); put(x, y + 1, c, k * .45);
	}
	return px;
}
const tiles = [];
for (const s of shots) for (const p of s.who.length ? s.who : []) {
	if (only && !only.includes(p.name)) continue;
	const pts = cloud(s, p.at), front = [Math.sin(p.yaw), 0, Math.cos(p.yaw)], right = [Math.cos(p.yaw), 0, -Math.sin(p.yaw)];
	const mid = [p.at[0], p.at[1] + (p.head[1] - p.at[1]) * .55, p.at[2]], tall = Math.max(1.1, (p.head[1] - p.at[1]) * 1.45);
	const mix = (a, b, c = 0) => [0, 1, 2].map((i) => front[i] * a + right[i] * b + (i === 1 ? c : 0));
	for (const v of views) {
		const name = `${s.shot} t=${s.t} ${p.name} ${v}`, both = [0, 1, 2].map((i) => (p.hands[0][i] + p.hands[1][i]) / 2);
		const apart = Math.max(.34, Math.hypot(...[0, 1, 2].map((i) => p.hands[0][i] - p.hands[1][i])) + .3);
		// (front: from in front of them, a little to the side and from above)
		tiles.push([name, v === 'front' ? draw(pts, s.lines, mid, mix(-1, -.25, -.18), tall) : v === 'side' ? draw(pts, s.lines, mid, mix(0, -1, -.1), tall)
			: v === 'other' ? draw(pts, s.lines, mid, mix(0, 1, -.1), tall) : v === 'back' ? draw(pts, s.lines, mid, mix(1, .2, -.2), tall) : v === 'top' ? draw(pts, s.lines, mid, [0, -1, 0], tall)
			: v === 'hands' ? draw(pts, s.lines, both, mix(-1, -.3, -.55), apart) : v === 'you' ? draw(pts, s.lines, s.cam.slice(0, 3), s.cam.slice(3), 1, true)
			: draw(pts, s.lines, p.hands[v === 'right' ? 0 : 1], mix(-1, v === 'right' ? -.6 : .6, -.35), .36)]);
	}
}
if (!tiles.length) { console.log('nobody to draw. shots:', shots.map((s) => s.shot).join(', ')); process.exit(1); }
const w = Math.min(cols, tiles.length), h = Math.ceil(tiles.length / w), all = new Uint8Array(w * size * h * size * 3);
tiles.forEach(([, px], i) => { const X = (i % w) * size, Y = ((i / w) | 0) * size; for (let y = 0; y < size; y++) { all.set(px.subarray(y * size * 3, (y + 1) * size * 3), ((Y + y) * w * size + X) * 3); for (let c = 0; c < 3; c++) all[((Y + y) * w * size + X) * 3 + c] = 60; } });
savePng(out, w * size, h * size, all);
tiles.forEach(([n], i) => console.log(`${((i / w) | 0) + 1}.${(i % w) + 1} ${n}`));
