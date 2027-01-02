> Purpose: Running log of decisions, gotchas and architecture notes.

*(Pruned on 2026-12-25: the notes on iterations 1.3 to 2.3 that no longer describe the code are in git.)*

## How it works now

- **Echo.** Rays (cube map, 21.6k, 6 ms per physics tick, random scatter so a thin layer exists before the wave arrives) only measure depth into a small texture per scan; 4 scans add up. The house has fixed dots (`world_dots.gd`: one per jittered 11 cm cell + lines on sharp edges, built at load); the shader lights them by a shadow-map test against each scan. People and doors are frozen into bodies on physics layer 4 for the cast, so nothing smears. Shadow fill from 6 extra vantage points.
- **Sound as light.** Up to 14 lights a frame (position, level, radius, the box of their room) light the fixed dots; loudness comes from the recordings' own envelopes. `sound_sight.whole` + `scanner.set_whole`: nothing is in the way and all blocks are drawn (the front door at three).
- **Rooms graph:** `transmission(a, b)` is the best product of factors along any route. The ears, the picture and *his* ears use the same number.
- **Fire** has one light (a depth cube map measured once from `_light`; people's shadows are worked out per frame as cylinders and spheres). More flames are only flames (`fire.small`): move the light with `fire.spread(at)`.
- **Song.** The record is their mother's voice, made from the humming we had (`gen_song.mjs`); `song_voice_1..5` are five takes that go round the head (two ears: level, delay, shadow of the head; +-4.5 dB extra). The colours are a texture of the last seconds of the tune: the further from the record, the older the note. `PLACES` says through which openings it flows.
- **The road** (ch. 11, `house_street.gd`): two invisible walls that stand only when a scene says so (`stage.gd::_gate`, `_kerb`). The road is shut in every other chapter.
- **The trip** (Ruth's room): `comes_apart()` draws only that room's blocks, `let_go()` opens it, 52,000 dots of its own change shape, `trails.gd` (a CompositorEffect) keeps traces and folds the picture. A free camera (`lens`) sees layers 11 and 12 only.

## Decisions

- **2026-11-08 No minimap.** Orientation comes from scans, sounds and memory.
- **2026-12-24 The story** is violence at home, not a monster: he is charming, and somebody else always pays. Nothing sexual, not even hinted.
- **2026-12-25 It has to get worse slowly.** Order of the evening: arrival, hide and seek, supper, the wood, the fire (first "no"), Ruth's room, the telephone, "Tonight." Their mother never left: she is the place by the swing where the rain makes no sound.
- **2026-12-25 Danny is where nobody ever finds him** (the wardrobe from hide and seek), not upstairs: one room we know well, on fire, is stronger than a search.
- **2026-12-25 Tasks.** Every scene asks for something small that belongs to it, also from him (his glass, his wood, a click, good night).
- **2026-12-25 His smell** follows his temper instead of always being there.
- **2026-12-25 The saved chapter** is `story_3.cfg`: the chapters were renumbered twice, older saves are ignored.
- **2026-12-27 His own axe, and the fire takes him** (instead of a kitchen knife and a walk out): he wants his chair, falls by the hearth and burns, humming her tune. So the night ends on the road to a neighbour, not with him in the garden.
- **2026-12-27 Where nobody can hear a knock** (cars, rain) the children talk with tongue clicks: two quick ones, all clear.
- **2026-12-27 Your mind is in the picture** (`rules.md`, "Your body"): `shaders/mind.gdshaderinc` moves every dot by two global shader parameters that `main.gd` sets from `fear.gd`. A scene calls `main.fear.startle` (the stings do it themselves) or `main.fear.wander`.

- **2027-01-01 Real before pretty.** "Make it feel real" became eight things that can be measured (they are in `rules.md`, "The house" and "Your body"): nothing goes through anything, things have laws of their own, eyes on a neck, people with weight. Left out on purpose: motion capture, single fingers, cloth.

- **2027-01-02 One piece of work, one conversation, one check.** In the long conversation every step carried 274,000 tokens along; about half of the usage went on reading code again, a third on tests. So: `whats-left.md` is cut into pieces, `tools/check.mjs` runs once at the end of each, and the user plays the game.

- **2027-01-02 Nothing twice the same.** Unevenness is not noise: each number leans on the one before (`rhythm.gd`). A scene gives a hand or a look its time, and that stays a promise: it may be a little early, never late. What flies is given a height, and the height says how long it takes.

- **2027-01-02 Faces stay as they were.** I had sculpted younger ones, with pupils, painted brows and a small chin. The designer: too many details make them creepy, and a blind girl would not know them; the chin was a ball. So the old heads are back (`gen_people.mjs::face`), and only the dots are closer together (`telling`: round the eyes, down the nose to the chin) and softer (`figure_live.gdshader`, `flesh`).
- **2027-01-02 His round has habits.** At night he does not walk from point to point: he puts the knife straight, cleans your shoes again, tries the front door (`night.gd::at_his_place`; the third thing in a place of `NIGHT_ROUND`). It tells who he is, it lets the player hear how long he will be there, and what you take is missed.

## Gotchas

- **Dots that are left out by chance leave holes and clumps.** From further off a body has more dots than it takes. Which of them go was random, and a face looked moth-eaten. Now they are numbered when the body is built (`gen_people.mjs::numbered`): first a few far apart, then more and more in between, so whatever is left lies evenly.
- **Two who both stop just before they touch stand there for ever.** You slowed down to nothing 0 cm from somebody, and they only made room once you were in them; so one child in a narrow hallway was a wall (found by a test player who plays badly). Now `player.gd::wants` says where you would go, and `npc.gd::_steps_aside` answers that, not your speed. The same mistake (and a sign the wrong way round) had kept every bump into a person from ever being felt.
- **A joint is a turn and nothing else.** Setting `global_basis` from products of other bases, or `quaternion` / `rotation` on a node that already has a little scale, keeps the error, and next frame it is bigger: after a minute a hand was 700 times too long, then not a number. Write `basis` from a quaternion, or orthonormalized (`clear.gd::_bend`, `arms.gd::_bend`).
- **`_look` adds to where you look and never sets it** (so the mouse is always yours); the last one called wins, and `player.cuts` ends it when you are suddenly somewhere else.
- **Two tweens on one body.** A tween of the last act that still runs pulls somebody away in the next (Ruth jumped 0.65 m as the fight went down): kill it where the next act begins (`knife.gd::_round`).
- A hand that works out its way from its own last answer swings up by itself on a fast screen (145 frames) and looks calm at 60: work it out from where the body is. `--fps=145` shows it.
- One pose goes over into the next by doing the new one at once and letting the missing difference fade (`npc.gd::_goes_over`), not by standing halfway between two: halfway, a hand crosses the body.
- What a body does to your eyes is worked out in physics ticks and shown in between; `physics_jitter_fix` is 0 for that reason.

- Members typed as a base class lose script properties: type them with the preloaded script. `var x := untyped` is a parse error.
- `SurfaceTool` triangles are clockwise seen from outside. MultiMesh buffer: 12 floats row-major transform + 4 custom.
- Jolt can't scale a sphere unevenly.
- The story files are one chain: a function with the same name further down replaces the one above, also when you didn't mean it (or fails with "signature doesn't match").
- `act_out` waits until the person stands still. `_put` resets a pose, `become(act, seconds)` blends into one.
- Additive colours burn white: `trails.glsl` limits them; keep `set_whole` near 0.13.
- A camera that is not the player's takes the ears with it: give the player an `AudioListener3D` (night.gd `_whole`).
- A camera that looks down tilts everybody at the edge of the picture: look at people level, from the chest up.
- The whole story, played by the bot without a break, takes 40 minutes (`--chapter=0 --speed=4 --headless`: about 11 minutes, the song keeps its own time).
- A headless run has no pictures: "save_png on a null value" there is not a bug.
- `play.bat` must keep its CRLF line ends.
- **Run a changed scene once with `--walk`.** A bot that jumps from place to place never notices that a piece of wood lies under a car. Nothing the story waits for may be out of reach, and whoever searches too long gets help.
- `Engine.time_scale` slows no sound: `AudioServer.playback_speed_scale` does (`letters.gd`).
- A shader that writes `POSITION` itself has y pointing down in Forward+: `at.y *= sign(PROJECTION_MATRIX[1][1]);`.
- To run after all tweens and before drawing, `call_deferred` from inside a tween callback (`main.gd::_last`): your hands, smells and flat outlines are placed there, and a transform set there needs `force_update_transform()`.
- A MultiMesh can carry data: an instance's matrix and `INSTANCE_CUSTOM` are 16 numbers per dot (`feast.gd`).
- A lambda shares the Array it captured, but `out += [...]` makes a new one: use `append_array`.
- In `held.gd`, `away` is the side that looks out of the palm, `out` is how far the elbow points out.
- The law check (`--law`) reports faults that are not there when the computer is busy: two or three chapters at a time, at speed 2.
- Files of our own: `.body` (u32 header length, JSON header, dots of 16 floats, verts of 14, tris of 3 int32), `.face` (int32 W and H, deflated half floats RGBA, calm and smiling), `.tree` (int32 count, deflated floats, 16 a dot).
- `sound_sight` sets every source's `volume_db` each frame (walls, floors, `hush`). A script that sets `volume_db` itself and runs later undoes that: set the source's `base_db` (the fire crackled through floors and in the middle of the song).
- An invisible wall on layer 3 (0b100) that stands when the nav mesh is baked blocks *his* way through the house: give it the layer afterwards (`main.gd`, the gate).
- A headless run does compile shaders (`tools/check_shaders.gd`); it just draws nothing.
- **Points.** A shader that writes `POINT_SIZE` draws everything as points, a square as well (its four corners, and a round dot has nothing there: it is simply gone). So one material cannot serve both: the mother's hair has its own, which copies all the numbers of the first just before every picture (`figure.gd::_hair_like_the_rest`). Points need Vulkan; Direct3D has no size for them.
- **The chip is measured alone.** With four other copies of the game running without a window it looks a third slower: they share their heat.
- **What is on disk is what the user plays**: `play.bat` brings `.play` up to date at every start (`tools/play.mjs`) if every script loads, and the menu shows the version. So never leave half-built work in the game's code when stopping.

- **2027-01-02 The cake.** Taste is the one thing at his table that is not his: so it gets the big art moment, and he then takes exactly that. The order matters: her cake comes before the trick, so that his click is the second thing he takes that evening.
- **2027-01-02 The fight is seen from the side.** He kneels behind the crown of her head, not beside her (`knife.gd::HIS_SIDE`): from the yard door one sees his hands, her throat and her hands on his wrists. Seen from behind it could be read as something else, and that must never happen.
- **Closing the game** goes through `settings.gd::leave`, which ends the program at once. A scene cut off in the middle leaves waiting functions behind, and the engine crashed on them while cleaning up.
- **Thin round posts carry no dots** (their strips are too narrow), but they do hide what is behind them: close by, such a post is a black wall. Make it square, and keep it away from where one stops.
- **A name stands for one thing.** `_prop("Towel")` takes the first node of that name in the house: for weeks Ruth rubbed Danny dry with the flat towel from the bathroom wall. A thing that a scene uses needs a name nobody else has (`BathTowel`, `HallPhone`).
- **A line can be named in two halves** (`"f_warm" + "1"`, `hearth.gd`): looking for its whole name finds nothing, and it looks unused. `lines.mjs` and `check.mjs` know this now, `check.mjs` also looks up every line the story names, and `voice.say` goes on without a word if one is missing (before, the scene stopped there for good).
- **2027-01-02 Decided by Claude, the user having asked for it:** Mara's father is at home (two lines; he is the other kind of father, and she knows him by his steps, as she knows Danny). Ruth reads "Anna" from the sleeve, so that his "Anna?" in the night is understood. A click costs something once before the night: in the wardrobe of chapter 3. The frozen scene is left out.
