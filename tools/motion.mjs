// Does anybody move like a machine? Reads what a test run wrote down (--motion=<file>, watch_motion.gd)
// and says where, and what.
//   node tools/test.mjs 600 --headless --story=x --chapter=1 --speed=3 --only --motion=C:/m1.tsv
//   node tools/motion.mjs C:/m1.tsv [more files...]
//  again   (somebody who stands or sits) the hand turns back on itself 4 times or more within 1.6 s: the same stroke again and again
//  jump    the hand is suddenly somewhere else (> 9 cm in one frame, faster than 5 m/s), or is torn away (> 60 m/s2)
//  dead    a hand that stops dead between two movements, again and again: point, stop, point, stop
//  straight  how much of the time an arm hangs with the elbow as good as straight (< 12 degrees)
import fs from 'node:fs';

const COL = { t: 0, who: 1, act: 2, says: 3, walk: 4, r: 5, l: 9, scene: 13 };
const found = {}, straight = {};
for (const file of process.argv.slice(2)) {
  const by = {};
  for (const line of fs.readFileSync(file, 'utf8').split('\n')) {
    const c = line.split('\t');
    if (c.length > 12) (by[c[COL.who]] ??= []).push(c);
  }
  for (const who in by) for (const hand of ['r', 'l']) {
    const rows = by[who], o = COL[hand];
    const P = rows.map(c => [+c[o], +c[o + 1], +c[o + 2]]), T = rows.map(c => +c[0]);
    let turns = [], from = P[0], dir = null, top = P[0], v0 = null, stops = [], wasFast = false, quiet = 0;
    const s = straight[who] ??= { n: 0, k: 0, bend: 0, most: 0 };
    const say = (what, i, note) => {
      const key = `${what}|${who}|${rows[i][COL.act]}|${rows[i][COL.scene] ?? ''}`, f = found[key] ??= { what, who, act: rows[i][COL.act], scene: rows[i][COL.scene] ?? '', n: 0, first: T[i], hands: new Set(), note, last: -9 };
      f.hands.add(hand); if (T[i] - f.last > 1) f.n++; f.last = T[i];
    };
    for (let i = 1; i < P.length; i++) {
      const bend = +rows[i][o + 3]; s.n++; s.bend += bend; s.most = Math.max(s.most, bend); if (bend < 12) s.k++;
      const dt = T[i] - T[i - 1];
      if (dt <= 0 || dt > 0.2) { from = top = P[i]; dir = null; turns = []; v0 = null; continue; }
      const d = P[i].map((x, k) => x - P[i - 1][k]), step = Math.hypot(...d), v = d.map(x => x / dt);
      if (step > 0.09 && step / dt > 5) say('jump', i, `${(step * 100).toFixed(0)} cm`);
      else if (v0) { const a = Math.hypot(...v.map((x, k) => x - v0[k])) / dt; if (a > 60) say('jump', i, `${a.toFixed(0)} m/s2`); }
      v0 = v;
      // a turn: it has come back more than 1.2 cm from the furthest point of this stroke
      const go = P[i].map((x, k) => x - from[k]), len = Math.hypot(...go);
      if (!dir) { if (len > 0.012) { dir = go.map(x => x / len); top = P[i]; } }
      else {
        const ahead = P[i].reduce((q, x, k) => q + (x - top[k]) * dir[k], 0);
        if (ahead > 0) top = P[i];
        else if (Math.hypot(...P[i].map((x, k) => x - top[k])) > 0.012) {
          turns.push(T[i]); from = top; const g = P[i].map((x, k) => x - top[k]), l = Math.hypot(...g); dir = g.map(x => x / l); top = P[i];
        }
      }
      turns = turns.filter(t => T[i] - t < 1.6);
      if (turns.length >= 4 && +rows[i][COL.walk] < 0.2) say('again', i, `${turns.length} turns`);
      // stop-and-go: fast, then (almost) nothing for a moment, then fast again
      const fast = step / dt;
      if (fast > 0.25) { if (quiet > 0 && quiet < 0.12) stops.push(T[i]); quiet = 0; wasFast = true; } else if (fast < 0.03 && wasFast) quiet += dt; else if (quiet > 0) quiet += dt;
      stops = stops.filter(t => T[i] - t < 3); if (stops.length >= 3) say('dead', i, `${stops.length} stops`);
    }
  }
}
const order = { again: 0, jump: 1, dead: 2 };
for (const f of Object.values(found).sort((a, b) => order[a.what] - order[b.what] || b.n - a.n))
  console.log(`${f.what.padEnd(6)} ${f.who.padEnd(10)} ${String(f.n).padStart(3)}x  ${[...f.hands].join('')}  act ${f.act.padEnd(7)} after ${f.scene.padEnd(30)} t=${f.first.toFixed(1).padStart(6)}  ${f.note}`);
console.log('\nelbows: how bent on average, at most, and how much of the time straight');
for (const w in straight) { const s = straight[w]; console.log(`${w.padEnd(10)} ${(s.bend / s.n).toFixed(0).padStart(4)}  ${s.most.toFixed(0).padStart(4)}  ${(100 * s.k / s.n).toFixed(0).padStart(3)} %`); }
