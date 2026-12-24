// Runs the game for a check without getting in anyone's way: no window, no sound, no mouse.
//   node tools/test.mjs <seconds> <the game's own flags...>
//   node tools/test.mjs 100 --story=C:/shots --chapter=2 --speed=2 --only
// With --headless it draws nothing at all: no pictures, but it shows whether everything runs, and
// it leaves the graphics card to whoever is playing.
// Prints what the game says, without the engine's own chatter and repeats, then `exit N`
// (124 = it ran out of time and was stopped).
import { spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const godot = [process.env.GODOT, join(homedir(), 'Downloads/Godot_v4.5.1-stable_win64.exe/Godot_v4.5.1-stable_win64.exe')]
	.find((p) => p && existsSync(p)) ?? 'godot';
const [seconds, ...all] = process.argv.slice(2);
const flags = all.filter((f) => f !== '--headless');
const blind = all.includes('--headless') ? ['--headless'] : [];
const noise = /Unreferenced static|string_name\.cpp|leaked at exit|paged_allocator|PagedAllocator|^Godot|^Vulkan|^\s*$|^t=|resources still in use/;
// (windowsHide: Windows never shows the window, and it never takes the keyboard from anybody)
const game = spawn(godot, [...blind, '--path', root, '--audio-driver', 'Dummy', '--max-fps', '60', '--position', '8000,8000', '--', ...flags],
	{ windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'] });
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
