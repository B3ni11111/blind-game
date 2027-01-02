// The one check, for when a whole piece of work is finished: every chapter from its beginning to its
// end, on foot, side by side, without a window or a sound, on a copy of the game (so that work can go
// on meanwhile). About four minutes. Says in one line that all is well, or else only what is wrong.
//   node tools/check.mjs                all twelve
//   node tools/check.mjs 4 9            only these
//   node tools/check.mjs 4 --fps=145    as on a fast screen: hands that tremble there
//   node tools/check.mjs --fool=1       by somebody who plays badly (scripts/fool.gd): can one get stuck?
// All that a run said lies in <temp>/echo-check/logs/<chapter>.log.
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { constants, homedir, setPriority, tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const copy = join(tmpdir(), 'echo-check').replaceAll('\\', '/');
const logs = `${copy}/logs`;
const godot = [process.env.GODOT, join(homedir(), 'Downloads/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64.exe')]
	.find((p) => p && existsSync(p)) ?? 'godot';
const args = process.argv.slice(2);
const fps = args.find((a) => a.startsWith('--fps='))?.slice(6) ?? '60';
const fool = args.find((a) => a.startsWith('--fool='));
const asked = args.filter((a) => /^\d+$/.test(a)).map(Number);
const LONGEST = process.argv.some((a) => a.startsWith('--fool')) ? 300 : 600; // seconds for one chapter: the song (7) keeps its own time
const AT_ONCE = 8;
const SHOWN = 5; // lines for one chapter
// The test player does not hide: at night (8) he is caught in the dark, on the way to the front door with
// the keys. That is as it should be, and the end of that night is played by itself.
const PARTS = { 8: ['', 'three'] };
const CAUGHT = { 8: '[narrator] The keys. Now the front door.' };

const WRONG = /^LAW |no such line|^BLOCKED |could not|SCRIPT ERROR|SHADER ERROR|Parse Error|\bnan\b|correctly scale|must be normalized/;
// What they say although all is well: [chapter (null: any), the line, why]
const FINE = [
	[null, /^BLOCKED .*near enough/, 'got to where they were going'],
	[1, /^LAW shown +BagApple/, 'you touched it at school, and it went home with him'],
	[7, /^LAW jump +BadPerson .*48b_what_colour/, 'meant: nobody sees it'],
	[10, /^LAW felt +(Danny|Ruth)/, 'an old touch that fades'],
	[11, /^LAW felt +(Danny|Ruth)/, 'an old touch that fades'],
];

function play(chapter, from) {
	return new Promise((done) => {
		const said = [];
		const game = spawn(godot, ['--headless', '--fixed-fps', fps, '--path', copy, '--audio-driver', 'Dummy', '--',
			`--story=${copy}/none`, `--chapter=${chapter}`, ...(from ? [`--from=${from}`] : []), '--speed=3', '--only', '--walk', ...(fool ? [fool] : ['--law'])], { stdio: ['ignore', 'pipe', 'pipe'] });
		try { setPriority(game.pid, constants.priority.PRIORITY_BELOW_NORMAL); } catch { /* it is over already */ }
		for (const pipe of [game.stdout, game.stderr]) {
			let rest = '';
			pipe.setEncoding('utf8').on('data', (d) => {
				const lines = (rest + d).split(/\r?\n/);
				rest = lines.pop();
				said.push(...lines.map((l) => l.replace(/\x1b\[[0-9;]*m/g, '')));
			});
		}
		const clock = setTimeout(() => game.kill(), LONGEST * 1000);
		game.on('close', () => { clearTimeout(clock); done(said); });
	});
}

function faults(chapter, from, said) {
	const out = [];
	const heard = (what) => said.some((l) => l.startsWith(what));
	if (!heard(`story: chapter ${chapter} done`) && !(!from && CAUGHT[chapter] && (fool || heard(CAUGHT[chapter])) && heard('caught at'))) {
		out.push(`did not get to its end. The last that was said: ${said.findLast((l) => /^\[|^shot/.test(l)) ?? said.at(-1)}`);
	}
	const lines = said.map((l, i) => (/ERROR/.test(l) ? `${l} ${said[i + 1]?.trim() ?? ''}` : l))
		.filter((l) => WRONG.test(l) && !FINE.some(([n, what]) => (n === null || n === chapter) && what.test(l)));
	const once = [...new Set(lines)];
	out.push(...once.slice(0, SHOWN));
	if (once.length > SHOWN) out.push(`... and ${once.length - SHOWN} more`);
	return out.map((l) => `  ${chapter}${from && ` from ${from}`}: ${l.slice(0, 200)}`);
}

// A line that the code names and nobody has written: whoever gets there hears nothing. The test player
// does not get everywhere, so this is looked up instead.
function lost() {
	const written = new Set([...readFileSync(join(root, 'scripts/voice.gd'), 'utf8').matchAll(/^\t"(\w+)": \["/gm)].map((m) => m[1]));
	const who = new Set([...written].map((id) => id.split('_')[0]));
	const out = [];
	for (const f of readdirSync(join(root, 'scripts/story')).filter((n) => n.endsWith('.gd'))) {
		for (const [, id] of readFileSync(join(root, 'scripts/story', f), 'utf8').matchAll(/"([a-z]{1,3}_[a-z0-9]+)"/g)) {
			if (who.has(id.split('_')[0]) && !written.has(id) && !written.has(`${id}1`)) out.push(`  ${f}: there is no line "${id}" in voice.gd`);
		}
	}
	return [...new Set(out)];
}

const began = Date.now();
spawnSync(process.execPath, [join(root, 'tools/release.mjs'), copy]);
spawnSync(godot, ['--headless', '--path', copy, '--import'], { stdio: 'ignore' });
mkdirSync(logs, { recursive: true });
// (the longest first)
const chapters = asked.length ? asked : [7, 1, 6, 2, 4, 8, 9, 10, 5, 11, 3, 0];
const waiting = chapters.flatMap((c) => (PARTS[c] ?? ['']).map((from) => [c, from]));
const count = chapters.length;
const wrong = lost();
await Promise.all(Array.from({ length: AT_ONCE }, async () => {
	while (waiting.length) {
		const [chapter, from] = waiting.shift();
		const said = await play(chapter, from);
		writeFileSync(`${logs}/${chapter}${from && `_${from}`}.log`, said.join('\n'));
		wrong.push(...faults(chapter, from, said));
	}
}));
const took = `${Math.round((Date.now() - began) / 1000)} s`;
console.log(wrong.length ? `Something is wrong (${count} chapters, ${took}):\n${wrong.join('\n')}\nAll they said: ${logs}`
	: `All is well: ${count} chapter${count > 1 ? 's, each' : ''} to its end, in ${took}.`);
process.exitCode = wrong.length ? 1 : 0;
