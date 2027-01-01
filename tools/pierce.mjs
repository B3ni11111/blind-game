// Puts together what --pierce=<file> wrote in several runs, the worst first:
//   node tools/pierce.mjs <files...> [--top=40] [--only=<word>]
import { readFileSync } from 'node:fs';
const args = process.argv.slice(2);
const top = Number(args.find((a) => a.startsWith('--top='))?.slice(6) ?? 40);
const only = args.find((a) => a.startsWith('--only='))?.slice(7);
const all = new Map();
let long = 0;
for (const f of args.filter((a) => !a.startsWith('--'))) {
	let text = '';
	try { text = readFileSync(f, 'utf8'); } catch { console.log('nothing in ' + f); continue; }
	for (const line of text.split('\n')) {
		if (line.startsWith('t ')) { long += Number(line.slice(2)); continue; }
		const [secs, deep, what, where] = line.split('\t');
		if (!what || (only && !what.includes(only))) continue;
		const now = all.get(what) ?? { secs: 0, deep: 0, where: '' };
		now.secs += Number(secs);
		if (Number(deep) > now.deep) { now.deep = Number(deep); now.where = where; }
		all.set(what, now);
	}
}
const rows = [...all].map(([what, r]) => ({ what, ...r, bad: r.secs * r.deep })).sort((a, b) => b.bad - a.bad);
const sum = (rs) => rs.reduce((n, r) => n + r.secs, 0);
const own = rows.filter((r) => r.what.includes('> own'));
const each = rows.filter((r) => r.what.includes("'s "));
const rest = rows.filter((r) => !own.includes(r) && !each.includes(r));
console.log(`${long.toFixed(0)} s watched. In their own body ${sum(own).toFixed(0)} s (${own.length} kinds), in each other ${sum(each).toFixed(0)} s (${each.length}), in the house and its things ${sum(rest).toFixed(0)} s (${rest.length}).`);
for (const r of rows.slice(0, top)) console.log(`${r.secs.toFixed(1).padStart(7)} s ${r.deep.toFixed(1).padStart(5)} cm  ${r.what.padEnd(46)} ${r.where}`);
