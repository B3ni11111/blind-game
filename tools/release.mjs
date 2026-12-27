// Copies the game as it is now into .play/, which is what play.bat runs: a copy, so that nothing
// changes under a game that is running. play.bat does this by itself each time (tools/play.mjs).
//   node tools/release.mjs [folder]      (only what changed is copied)
import { copyFileSync, existsSync, mkdirSync, readdirSync, rmSync, statSync, utimesSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const to = process.argv[2] ? resolve(process.argv[2]) : join(root, '.play');
const what = ['project.godot', 'scenes', 'scripts', 'shaders', 'audio', 'models', '.godot/imported',
	'.godot/uid_cache.bin', '.godot/global_script_class_cache.cfg'];
let copied = 0, gone = 0;

function mirror(from, into) {
	const s = statSync(from);
	if (s.isDirectory()) {
		mkdirSync(into, { recursive: true });
		const now = readdirSync(from);
		for (const old of readdirSync(into)) {
			if (!now.includes(old)) {
				rmSync(join(into, old), { recursive: true });
				gone++;
			}
		}
		for (const f of now) mirror(join(from, f), join(into, f));
		return;
	}
	const had = existsSync(into) && statSync(into);
	if (had && had.size === s.size && Math.abs(had.mtimeMs - s.mtimeMs) < 2) return;
	mkdirSync(dirname(into), { recursive: true });
	copyFileSync(from, into);
	utimesSync(into, s.atime, s.mtime);
	copied++;
}
for (const w of what) if (existsSync(join(root, w))) mirror(join(root, w), join(to, w));
console.log(`.play is up to date: ${copied} files copied, ${gone} removed`);
