// What play.bat runs before it starts the game: .play gets the newest version there is, and never one
// that does not load.
//   1. What is new on GitHub is taken first, if that can be done without touching unsaved work.
//   2. If anything here changed since the last time: it is imported, every script is loaded, and only if
//      all of them load is it copied into .play (release.mjs). Else .play stays as it was.
//   3. The menu of the copy says which version it is (built.txt, menu.gd).
//   node tools/play.mjs <path of Godot>
// Exit: 0 start .play; 1 start it, and keep the window: there is something to read; 2 do not start.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = dirname(dirname(fileURLToPath(import.meta.url)));
const play = process.env.ECHO_PLAY ? resolve(process.env.ECHO_PLAY) : join(root, '.play'); // (ECHO_PLAY: to try this out)
const exe = process.argv[2] || 'godot';
const wrapper = exe.replace(/\.exe$/i, '_console.exe'); // (the one whose words can be read)
const godot = existsSync(wrapper) ? wrapper : exe;
const WHAT = ['project.godot', 'scenes', 'scripts', 'shaders', 'audio', 'models'];

const say = (line = '') => console.log(line);
const run = (cmd, args, more = {}) => spawnSync(cmd, args, { cwd: root, encoding: 'utf8', maxBuffer: 1 << 26, ...more });
const git = (...args) => run('git', args, { timeout: 15000, env: { ...process.env, GIT_TERMINAL_PROMPT: '0', GCM_INTERACTIVE: 'never' } });
const out = (...args) => (git(...args).stdout ?? '').trim();

/** Is somebody playing it right now? Then nothing may change under their feet. */
function isOpen() {
	if (process.platform !== 'win32') return false;
	const list = run('powershell.exe', ['-NoProfile', '-Command', "Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | ForEach-Object CommandLine"], { timeout: 20000 }).stdout ?? '';
	return list.split(/\r?\n/).some((line) => `${line.replaceAll('"', '')} `.toLowerCase().includes(`--path ${play} `.toLowerCase()));
}

/** Takes what is new on GitHub. True: there is more there, and it could not be taken. */
function fromGitHub() {
	if (git('fetch', '--quiet', 'origin', 'main').status !== 0) return false; // (no network: what is here)
	const behind = Number(out('rev-list', '--count', 'HEAD..origin/main'));
	if (!behind) return false;
	if (out('status', '--porcelain') === '' && out('rev-parse', '--abbrev-ref', 'HEAD') === 'main'
		&& git('merge', '--ff-only', '--quiet', 'origin/main').status === 0) {
		say(`Took ${behind} new change(s) from GitHub.`);
		return false;
	}
	say('GitHub has newer work than this folder, which could not be taken by itself (there is other work here).');
	say('Playing what is in this folder. Ask Claude to put the two together.');
	return true;
}

/** What the game is made of as it is now: a print of it, and when something in it last changed. */
function look() {
	const all = [];
	const walk = (path) => {
		const s = statSync(path);
		if (s.isDirectory()) for (const f of readdirSync(path).sort()) walk(join(path, f));
		else all.push([relative(root, path), s.size, Math.round(s.mtimeMs)]);
	};
	for (const w of WHAT) if (existsSync(join(root, w))) walk(join(root, w));
	return {
		print: createHash('sha1').update(JSON.stringify(all)).digest('hex'),
		newest: Math.max(...all.filter(([f]) => !/\.(import|uid)$/.test(f)).map(([, , when]) => when)),
	};
}

function stamp(newest) {
	const d = new Date(newest), two = (n) => String(n).padStart(2, '0');
	const commit = out('rev-parse', '--short', 'HEAD');
	const unsaved = out('status', '--porcelain', '--', ...WHAT).split('\n').some((l) => l && !/\.(import|uid)$/.test(l));
	return `version ${two(d.getDate())}.${two(d.getMonth() + 1)} ${two(d.getHours())}:${two(d.getMinutes())}`
		+ (commit ? ` · ${commit}` : '') + (commit && unsaved ? ' + unsaved changes' : '');
}

const read = (name) => { try { return readFileSync(join(play, name), 'utf8'); } catch { return ''; } };

if (isOpen()) {
	say('Echo is already open. Close it and double-click again: then you get the newest version.');
	process.exit(2);
}
const more = fromGitHub();
let is = look();
const there = () => existsSync(join(play, 'project.godot'));
if (!there() || read('built.print') !== is.print) {
	say('Getting the newest version ready (about half a minute)...');
	run(godot, ['--headless', '--path', root, '--import'], { timeout: 600000 });
	const check = run(godot, ['--headless', '--audio-driver', 'Dummy', '--path', root, '--script', 'res://tools/check_load.gd'], { timeout: 180000 });
	if (check.status !== 0) {
		say();
		say('The newest code does not load, so it was not taken:');
		`${check.stdout}\n${check.stderr}`.split(/\r?\n/).filter((l) => /^BROKEN|SCRIPT ERROR|Parse Error|^\s+at:/.test(l)).slice(0, 8).forEach((l) => say(`  ${l.trim()}`));
		say(there() ? `Starting the version from before instead. ${read('built.txt')}` : 'There is no earlier version to start.');
		say('Tell Claude what is written here.');
		process.exit(there() ? 1 : 2);
	}
	is = look(); // (importing writes beside the sounds and the scripts)
	if (run(process.execPath, [join(root, 'tools', 'release.mjs'), play], { stdio: 'inherit' }).status !== 0) {
		say('The new version could not be copied. Close every Echo window and double-click again.');
		process.exit(2);
	}
	writeFileSync(join(play, 'built.print'), is.print);
}
writeFileSync(join(play, 'built.txt'), stamp(is.newest));
say(`Playing ${read('built.txt')}`);
process.exit(more ? 1 : 0);
