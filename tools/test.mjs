// Runs the game for a check without getting in anyone's way: a small window in the corner of the
// screen that makes no sound and never takes the keyboard or the mouse (several stand side by side).
//   node tools/test.mjs <seconds> <the game's own flags...>
//   node tools/test.mjs 100 --story=C:/shots --chapter=2 --speed=2 --only
// With --headless it draws nothing at all: no pictures, but it shows whether everything runs, and
// it leaves the graphics card to whoever is playing.
// With --fps=145 (and --headless) every second of the game is exactly so many frames, however busy the
// computer is: a hand that trembles only on a fast screen, or jumps only on a slow one, shows like that.
// Prints what the game says, without the engine's own chatter and repeats, then `exit N`
// (124 = it ran out of time and was stopped).
import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { createServer } from 'node:net';
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const godot = [process.env.GODOT, join(homedir(), 'Downloads/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64.exe')]
	.find((p) => p && existsSync(p)) ?? 'godot';
const [seconds, ...all] = process.argv.slice(2);
const flags = all.filter((f) => f !== '--headless' && !f.startsWith('--fps='));
const exactly = all.find((f) => f.startsWith('--fps='))?.slice(6);
const blind = all.includes('--headless') ? ['--headless'] : [];
// (nothing to draw: as many frames as it takes for each of them to be 1/60 s of the game, however fast it runs)
const speed = Number(flags.find((f) => f.startsWith('--speed='))?.slice(8) ?? 1);
const fps = blind.length ? Math.round(60 * Math.max(1, speed)) : 60;
const noise = /Unreferenced static|string_name\.cpp|leaked at exit|paged_allocator|PagedAllocator|^Godot|^Vulkan|^\s*$|^t=|resources still in use/;
// Which place in the row of little windows is free: each run holds a port on this computer while it lasts.
const place = (n) => new Promise((done) => {
	const s = createServer().once('error', () => done(n < 8 ? place(n + 1) : 0)).listen(47810 + n, '127.0.0.1', () => { s.unref(); done(n); });
});
const slot = blind.length ? 0 : await place(0);
// (it opens off the screen, without the focus, and then takes its place: menu.gd, `_little_window`)
const game = spawn(godot, [...blind, '--path', root, '--audio-driver', 'Dummy', ...(exactly ? ['--fixed-fps', exactly] : ['--max-fps', `${fps}`]), '--resolution', '640x360', '--position', '8000,8000', '--', ...flags, `--slot=${slot}`],
	{ stdio: ['ignore', 'pipe', 'pipe'] });
const said = new Set();
for (const pipe of [game.stdout, game.stderr]) {
	let rest = '';
	pipe.setEncoding('utf8').on('data', (d) => {
		const lines = (rest + d).split(/\r?\n/);
		rest = lines.pop();
		for (const l of lines) {
			const line = l.replace(/\x1b\[[0-9;]*m/g, '');
			if (!noise.test(line) && !said.has(line)) {
				said.add(line);
				console.log(line);
			}
		}
	});
}
let late = false;
const clock = setTimeout(() => { late = true; game.kill(); }, seconds * 1000);
game.on('close', (code) => { clearTimeout(clock); console.log(`exit ${late ? 124 : code}`); });
