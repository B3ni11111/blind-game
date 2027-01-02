# Echo (working title)

**Read `rules.md` first: it holds the game's logic and wins any argument with the code.** Then `docs/story.md`: what every scene is for.

A first-person horror story. You are Mara, eleven and blind, a guest for one night at your friend Danny's house. The screen is black. **Sound is visual**: anything you can hear, you can faintly see. A tongue click sends an echo out from you as a ring that captures a sharper dot snapshot of the room (360 degrees, 4 m), fixed in the world until you walk. Smells have colours, fire glows by itself, touch draws an outline, one song paints everything. Danny's father (big, unkempt, wooden right leg, hears everything) is kind to guests, and hurts his children. The story is told in twelve chapters; "Free hunt" is the house with only him in it.

## Stack

- Godot 4.5.1, GDScript, Jolt Physics (raycasts ~40% cheaper than Godot Physics)
- Visuals are shader-driven: dots are points (`scripts/dots.gd`; little squares only for what is wide, long, or flat right in front of you), dots and sound shapes lie on their own visual layers (11 dots, 12 sound / smell / fire, 13 black occluders), rendered only in blind mode. No textures. The house is built in code.
- Sounds are recordings (free libraries, ElevenLabs), listed in `audio/sources.json`. **Never synthesize a sound.** Processing a recording is fine.
- The integrated GPU is the limit (16.7 ms for a picture; ~1,550,000 fixed dots, of which only the blocks near you are drawn). `--times` says what a moment costs (`docs/temporary/speed.md`). Nothing heavy is made in the middle of a scene: make it in the black before.

## Rules

- **One law** (`scripts/happen.gd`): whatever happens goes through `law.happen(kind, at, {db, parts, tint, floor, noise, pitch})`, so that it is heard, seen, and heard by *him*. A new kind of sound gets one line in `KINDS`.
- **Sound level = the object's own loudness x distance (inverse-square, 14 m) x what is in the way.** Closed doors (0.12), walls (0.04) and floors (0.05) multiply along the best route: `house.transmission(room_a, room_b)`. Don't hand-tune per door.
- **Colour always means something:** smell, whose steps (father red, Danny blue, Ruth yellow, others white), heat, music, blood.
- **Looks don't matter, structure does.** The sighted view (Tab) is a debug view. Everything rests on something: run `tools/check_placement.gd` after adding furniture.
- **Every character acts on what they want, think and fear.** Each chapter file begins with "Who wants what".
- **Violence and fear are shown; nothing sexual, ever, not even as a hint.** Children are always dressed. He never enters a child's room at night.
- He is part of the evening: scenes make you deal with him. Every scene gives the player a small task that belongs to it. His smell follows his temper (`temper`, `smelt` in `stage.gd`).
- You can click at any moment; in cinematic ones the echo fades by itself (`stage.gd::echo_stays`). The one exception is the song: clicks smear, then stop until you are out of it.

## Code map

- `scripts/menu.gd` (main scene, `CHAPTERS`), `settings.gd` / `settings_screen.gd`, `pause.gd`, `cinema.gd` (bars, black, cards, prompts, fonts), `caught.gd`
- `scripts/main.gd`: wires everything, input, grab / throw, hiding, touch patches, `checkpoint()` (saved chapter), test runs. `static var level`
- `scripts/story.gd`: the order of the chapters. The chapters are one inheritance chain, each file knowing only those before it: `story/stage.gd` (helpers: `_put`, `_walk`, `_look`, `_sfx`, `_wait_event`, `_goal`, `_hush`, `_shot`, the bot) < `lesson` < `school` (0, 1) < `guest` (2, 3) < `cake` (the taste scene) < `supper` (4) < `wood` (5) < `hearth` (6) < `her_song` < `records` (7) < `night` (8) < `knife` (9) < `smoke` (10) < `rain` (11). Function names must not clash along the chain
- `scripts/voice.gd`: every line (`LINES`: id -> [who, text]). A line without `audio/voice/<id>.mp3` is a subtitle with a made-up mouth
- People: `npc.gd` (skeleton, gait, acts, `reach`), `alive.gd` (breathing, looking about, eating, `act_out`), `figure.gd` + `shaders/figure_*` (the body as dots; built by `tools/gen_people.mjs` / `sculpt.mjs`), `stalker.gd` (his ears and his way through the house), `fear.gd`, `arms.gd` / `legs.gd` (how everybody moves), `held.gd` (a thing in a hand: shape, smell and outline as one), `skirt.gd`, `you.gd` + `own.gd` (your own body, of which the hands show; `main.me` is you seen from outside), `weight.gd` (how a body leans and swings on), `rhythm.gd` (nothing twice the same: uneven steps, reaches and looks, and how a head turns)
- Your eyes: `player.gd` (walking, worked out in physics ticks and shown in between) < `head.gd` (the neck: steps, leaning, breath, `jolt`)
- Nothing through anything: `clear.gd` (arms find a way round things; `flesh.gd`: bodies as something round), `npc.gd::_no_further` / `_room_for` (furniture and people stop a walk, or make room), `doors.gd`, `loose.gd` (a thing nobody holds: weight, bounce, roll; the table at its top says what each is made of). A new thing that can be picked up gets a line there
- Senses: `scanner.gd` (the echo; 4 slots, depth cube maps; `feel`, `set_whole`, `set_smoke`), `world_dots.gd` (the fixed dots), `sound_sight.gd` (what you hear as light and shapes, smell), `live_layer.gd` (outlines, footprints, scratches), `puff.gd` (a smell or smoke that goes somewhere), `fire.gd` (one light, any number of flames: `small`, `spread`), `weather.gd` (rain, thunder, drips), `chalk.gd`, `blood.gd`, `taste.gd` (taste, at your mouth), `warmth.gd` (heat on your skin and your face), `letters.gd` (the slow moments), `feast.gd` (an orange as big as a sun that bursts into its tree; the cake at supper, `story/cake.gd`; the designer likes it as art, keep it)
- The mind in the picture: `fear.gd` (`startle`, `wander`) and `shaders/mind.gdshaderinc`. A new shader that draws dots includes it and adds `mind_move(where, TIME)` to the dot's view-space place, and `shaders/dot.gdshaderinc` for its size (a shader that writes `POINT_SIZE` draws everything as points)
- The song: `song.gd` (the record, paints rooms), `trip.gd` + `shaders/trip.gdshader` (the room lets go, free camera), `trails.gd` + `trails.glsl` (traces, mirrors)
- Places: `house.gd` (palette, furniture, doors, room graph), `house_upstairs.gd`, `house_outside.gd`, `house_street.gd` (past the gate: the road of the last chapter), `house_school.gd` (x 60 to 76), `house_last.gd` (x 118 to 122), `house_dining.gd` (west of the living room), `wardrobe.gd` (hollow, two leaves; you hide in it), `props.gd`, `outline.gd`
- `tools/`: `check.mjs` (the one check of a finished piece), `test.mjs` (runs a test quietly), `play.mjs` (what `play.bat` runs first: takes what is new on GitHub and brings `.play` up to the newest version that loads, with `check_load.gd` and `release.mjs`), `gen_song.mjs` (the record and its five voices), `gen_mouths.mjs` (mouths and loudness of all recordings), `lines.mjs` (which lines still wait for a voice; `story`: all of them in order), `gen_people.mjs`, `loud.mjs` (are the recordings of a kind equally loud), `band.mjs` + `sound.mjs` (what plays behind the record), `gen_face.mjs`, `gen_tree.mjs`, `motion.mjs` / `poses.mjs` (how people move and stand, from a run without a window), the checks below

## Echo materials

1 solid (default), 2 hollow, 3 glass, 4 person, 5 wooden leg, 6 door. Don't add more without the user asking.

## Testing

**Test little.** The user plays the game and says what is off; tests after every feature ate a third of the usage.

- While building: only see that what you changed loads (`--check-only`, last line of this section).
- When a whole piece of work is finished, once, in the background: `node tools/check.mjs`. It plays every chapter on foot to its end, without a window, in about four minutes, and prints only what is wrong. After a repair: only that chapter (`node tools/check.mjs 4`).
- After a change to what the player can do or where people stand: `node tools/check.mjs --fool=1` (any number: another one does other things). The same chapters, played by somebody who plays badly (`scripts/fool.gd`): wanders off, hits keys without a reason, throws things. Where he does not get to the end, or the test player says ERROR, one can get stuck. About five minutes, in the background.
- Pictures: one sheet of a scene that is new, or when the user asks.

Everything below is for hunting a fault that somebody has seen. Always through `node tools/test.mjs <seconds> [--headless] <flags>`: silent, a small window in the corner, ends by itself (exit 124 = the time was up). While the user plays: only `--headless` (pictures need a window).

- `--story=<folder> --chapter=N [--from=<scene>] [--speed=3] [--only]`: a bot plays a chapter with the real keys and saves numbered pictures. `--walk`: it goes on its own feet instead of jumping from place to place, and prints `ERROR: the bot could not...` where a player would be stuck (at night it gets caught: it does not hide). `--again` (after being caught), `--caught`, `--pause`. Scenes to start from (any other word: from the beginning): 3 `click` (you click in the wardrobe); 1 `orange fart bell blue bag knocks`; 2 `garden door stairs`; 4 `glass cake trick`; 5 `back`; 6 `match logs warm coin burn` (`coin`: you look in the wrong places first, and he says warm and cold); 7 `hear song trip petals tunnel far needle phone yes apple face`; 8 `two board keys shoes knocks left round dark three` (`round`: what he does on his round); 9 `fight axe`; 10 `ruth hand` (`hand`: you turn round in the hallway with Danny at your hand); 11 `road after`. The song runs in real time at any speed.
- `--fps=145` (with `--headless`): exactly so many frames for every second of the game. Run what moves at 30, 60 and 145: hands that tremble only on a fast screen show like that.
- `--law` prints a `LAW` line where something jumps or a smell leaves its thing; `--motion=<file>` and `--poses=<file>` write down how people move; `--hands=<folder>` shows what the hands hold. A new flag goes in `menu.gd` `TEST_ARGS` and in `main.gd::_solo`.
- `--pierce=<file>` writes down what goes through what (with `--poses=<file>` also how they stood then); `node tools/pierce.mjs <files>` puts runs together, the worst first. `BLOCKED <who> by <thing>` in a log: furniture stopped somebody's walk, so that way wants another point. `nan`, `correctly scale` or `must be normalized` in a log is always a fault.
- `godot --headless --fixed-fps 60 --path . --script res://tools/check_things.gd [-- --part=0/4 --seed=2 | --acts]`: drops, throws and kicks every small thing, and what happens where things, people and doors meet.
- `--times=58` (`watch_speed.gd`, one window, nothing else running): what a picture costs in every moment, and `JERK` where it stood still; with `--at=<picture>` also `--layers` or `--ab=<folder>` (`speed.md`).
- `--stalker=<folder>` (`--catch`, `--hide`, `--patrol`): the free hunt. `--menu-shot=`, `--model=`, `--features=`, `--autotest=`, `--tour=`, `--perf`.
- `godot --headless --path . --script res://tools/check_placement.gd` (the swing hangs, and the orange lies under a desk: those may float), `check_acoustics.gd`, `check_rhythm.gd` (how uneven steps, hands and looks are, how he falls, how still your head is: see its top), `bench_rays.gd`, `bench_dots.gd`, `check_shaders.gd` (every shader compiles: headless is enough).
- After adding or changing a script, shader or sound: `godot --headless --path . --import`. After new recordings: `node tools/gen_mouths.mjs`. A parse error hides: `godot --headless --path . --check-only --script res://scripts/story/<file>.gd`, in the order of the chain.

## Docs map

- `rules.md`: the game's logic. Read before changing any behaviour.
- `README.md`: what the game is + how to play
- `docs/story.md`: the story map: what every scene is for, how it gets worse, what comes back
- `docs/worklog.md`: decisions and gotchas
- `docs/ideas.md`: brainstorming sandbox (don't act on it)
- `docs/art/`: pictures worth keeping (`.gdignore`: Godot leaves the folder alone)
- `docs/temporary/prototype-plan.md`: plan and checklist for Prototype 1 (done)
- `docs/temporary/whats-left.md`: where the work stopped, and what is left in pieces of one conversation each. **Start here**
- `docs/temporary/realism.md`: piece 1, real movement (done): what was built, where, and the number to turn for each
- `docs/temporary/speed.md`: piece 7, speed (done): what the picture costs, how it is measured, what made it faster
- `docs/temporary/all-the-text.md`: every line in the order it is heard, to go over with the user (written by `node tools/lines.mjs story`)
- `docs/temporary/taste-at-supper.md`: piece 4, the plan of the taste scene of chapter 4 (built)
