> Purpose: Where the work stopped on 2026-12-27 and everything that is still to do, so that it can go on from here.

## Where it stands

- Everything is on `main`. `play.bat` brings itself up to date at every start (`tools/play.mjs`): what is on disk is what gets played, as long as every script loads. The menu shows the version, bottom right.
- Half built: **the taste scene at supper**. The cake, your fork and the picture of the taste exist (`props.gd`, `you.gd`, `held.gd`, `feast.gd`), but chapter 4 does not use them yet. That is the next thing to do. The designer likes the orange that bursts into its tree (docs/art), and it need not be tied to the bite.

## The plan

| # | Step | State |
| --- | --- | --- |
| 1 | One law: everything appears, moves and vanishes together | done, leftovers below |
| 2 | The mother in white; a click turns no heads | done, chapter 4 not yet played with it |
| 3 | The song: turning it up, what plays behind her, clicks that smear | done |
| 4 | Letters in slow motion | done, M-M-M at supper is missing |
| 5 | How smell and taste are seen | done |
| 6 | Pictures of the mother, the letters, the taste | done, some to take again |
| 7 | Natural movement, things really held in the hand | done, leftovers below |
| 8 | Your own body: heat at the fire, taste at supper | **heat done, taste half built** |
| 9 | The map: house, garden, school | not started (the street beyond the gate is new) |
| 10 | The script, and the night as a game of sneaking | partly: the night says its rules and what he is doing; his axe, the fire and the road are in; the longer night is not |
| 11 | Sound: a reason, a level and a direction for each | partly: the fire obeys walls, and the house is silent inside the song |
| 12 | Check, release, go over all the text together, only then record | not started |

## Design decisions

`rules.md` holds the rules and wins any argument. These are the decisions behind this round of work, in short.

- **The shape.** A story first, a horror game in stretches. It gets worse slowly. You cannot keep away from him: he is part of the evening, and every scene asks for a small task that belongs to it. You are a child, at your friend's height.
- **What you see.** Black, until something reaches a sense. Nobody glows and nobody appears without a reason. Colour always means something. Green is his stink and nothing else: food is never green.
- **One thing is one thing.** A thing, its outline, its smell and its sound come, move and go together. Nobody jumps or spins; a scene moves people only while the picture is black.
- **Smell and taste.** A whole apple has no smell, a bitten one smells red. His breath stinks first, the rest of him as the night goes on, stronger when he shouts. Taste is seen at your mouth.
- **Art moments, one sense each.** The record: hearing. The fire: heat on your face and skin. Supper: smell and taste, your hand with the fork at the bottom middle. Few of them, and never by force.
- **Their mother.** A white dress and a look of her own. In the dance the three of them dance and Mara watches; the great shape that holds the room is her.
- **The click.** Yours at any moment; in the big moments the echo fades by itself. Only the song takes it: clicks smear, then stop until you are out. Heads turn to a click only where the story wants that.
- **Letters.** The world goes slow, never still; you press the letter and the moment bursts.
- **Your body** takes part by itself: down to pick something up, close to the fire with a log, the fork to your mouth.
- **Sound.** Recordings only, never synthesized. Each one has a reason, a level and a direction. No dishes in the fight, not much snoring. New voice lines only at the very end.
- **Limits.** Violence and fear may be shown. Nothing sexual, not even as a hint; the children are always dressed; nobody is seen in the bath; he never enters a child's room at night; he does not touch Mara; the fight on the floor reads as a fight and nothing else.

## What the user asked for next (steps 9 to 11)

- **Map.** It feels cheap. Bigger house, a real wardrobe with doors, a better garden and school; the scenes keep their places.
- **Script.** Why do we come to kill him? A few short words that tell who each of them is.
- **Night.** Longer and adaptive: one clear task in a house that is strange to us, a few things to find to get out (his keys, your shoes, which he keeps "till morning"), places to hide, and he acts on what he heard. Like "Granny", but much simpler. Begin with a small version that works.
- **Sound.** Nothing at random. The song in surround.

## The taste scene (chapter 4)

What it is for: *he takes everything good: the cake, her tune, your click, Danny's school, and then he wants you.* His food is dull. Then Ruth brings what she made herself; you smell it before she comes in, your own hand brings it to your mouth (bottom middle of the picture), and from there the colours grow until they fill everything. Then he takes it.

### New order of `_supper()`

`_his_glass`, plates (20), `f_eat`, 20b, 21; from "", "glass": `_his_dinner()`; from "", "glass", "cake": `_her_cake()`, then `f_chair`, `d_mom`, silence, slurp, burp, `f_hear`; `_his_trick()`; 3.5 s; `_not_on_monday()`; `_hold(true)`, `f_come`, `n_table`, `_called`, Ruth's plate, the bathroom as now.

### `_lay_your_place()` (at the start)

Your plate and its food go back where they were and smell again; the pieces of the cake go back on the dish (`props.cake` has to keep each piece's `home` as meta); your fork lies at the plate + (.175, -.002, 0) with `Basis(Vector3.RIGHT, -PI*0.5) * Basis(Vector3.BACK, 0.12)`.

### `_his_dinner()`

Look at your plate; `_wait_event("use", "E     EAT", 9.0, Callable(), 14.0)`; `you.takes(fork)`; `you.forks(fork, <the potato nearest to you>, Vector3(0, 0.012, 0), 0.55)`; `you.lifts(fork, 0.0, 0.8)` (picture 20d); `you.lifts(fork, 1.0, 0.35)`; the potato is gone and smells no more; `_you_eat("dinner", 4, ...)`; `n_dull`; the hand with the fork rests on the table.

### `_her_cake()`

1. `r_dessert`. Ruth gets up and walks (2.5, -2.25), (2.74, -1.3), (2.45, -.18), (1.5, -.08) to (1.42, -.56), between you and Danny. She takes your plate (its food as its children, meta "full" keeps it level) out through the hall to x 6.9. Out of sight: plate away, dish in both hands (`hold(dish, true, {"at_once": true, "local": Transform3D(Basis(), Vector3(0, 0.98, -0.36))})`), the kitchen knife on its rim (local (-.04, .018, .126)).
2. **The smell comes in before her**: a `Puff` stream, orange, (6, 1.1, 0), (4.1, 1.25, .05), (2.9, 1.2, -.3), (1.7, 1.12, -.55), (1.15, 1.1, -.72), (1, 1.35, -.9). `n_first`. She hums on her way (a speaker of her own, like `story.hum` in `main.gd`, with `hum_ruth.wav`).
3. She sets the dish down before you at (1.05, .776, -1.09), cuts twice along +-30 degrees, moves piece 0 2.6 cm towards you. `r_cake`. The pieces smell with strength 1.8.
4. "E EAT": the fork goes into `CakeBite` and up to the bottom middle; `feast.dark` to 1, `feast.opens(place of the dish)`. Three times: `_shot(<a new name>)`, `_letter("M", {orange, goal: a Callable at your mouth (camera * (0, -.5, -.9)), patience 9, dim ~.55})`, `taste.chew("cake", i / 2.0)`, `feast.bites()`; wide / lit go to .55 / .45, 1.25 / 1, 2.3 / 1.
5. `burst` 0 to 1 in 2.6 s, `wide` to 3.4, `wood` 0 to 1 in 3.4 s, `fruit`, `bloom`, `falling`; look up to +.35 to +.55. `n_orange`. `taste.swallow()` with `feast.goes_down()`; `dark` to 0. Her hum goes on all the while. The tree comes back as the grove in chapter 7 ("She smelled of oranges").
6. `d_moms`; the hum stops and everybody stops. `f_whose`, `f_pass`; Ruth lays the knife on the table. **"E     PASS IT TO HIM"**: both your hands push the dish to z -1.3 and go back. Only when they are gone he drags it to (1.05, .776, -1.42).
7. `f_hurt`. Ruth stands there with the knife in her hand; `n_held`; she takes it to its place on the kitchen counter (13.45, .92, .05), you hear it from there; `n_counter` (this prepares "Mara! The knife! On the counter!" in chapter 9).
8. Meanwhile he eats all of it, your piece first (order 0, 3, 2, 4, 1, 5). The orange in the air goes into his mouth and green comes out. He scrapes the dish and hums her tune: `n_ate`. Ruth comes back and sits down.

### New lines (subtitles until the end)

| Id | Line |
| --- | --- |
| `n_dull` | The potatoes tasted of hot water. Nobody said anything about it. |
| `r_dessert` | Don't get full, Mara. There's something else. |
| `n_first` | Some things you can smell before they come through the door. Nearly all of them are good. |
| `r_cake` | It's still warm. Careful. |
| `n_orange` | People ask me how I know what orange looks like. ... This is how. |
| `d_moms` | That's Mom's. ... Ruth! That's Mom's cake! |
| `f_whose` | Is it. |
| `f_pass` | Pass it here. |
| `f_hurt` | And put that away, Ruth. Somebody could get hurt. |
| `n_held` | She held it a little too long. All of us heard it. |
| `n_counter` | On the counter, straight down the hall. I always remember where a thing is put. |
| `n_ate` | He ate all of it. Then he scraped the dish, and hummed what she had been humming. |

### Still to write for it

- `you.rests()` (`_job += 1; _does.clear(); busy = false`): after `lifts` the hand stays busy.
- `stage.gd::_sets_down(p, thing, there, seconds)` for things carried in both hands: tween `thing.get_meta("holder").local` to `p.frame().affine_inverse() * there`, then `p.let_go(thing, there)`.
- `held.gd`: a `forget(what)`, because the look of a held thing is kept by its instance id and the dish loses its pieces.
- `stage._reset()`: `feast.stops()`, fork and cake away. `story.gd`: `WRITTEN` 4: "M", `Feast.prepare()` in the black, the new lines in `_someone_speaks`. Start word `cake`.
- `feast.gdshader`: pith and skins are a little grey.
- The table: top y .775 (x .7 to 2.3, z -1.85 to -.95), plates y .783: his (1.05, -1.72), Ruth's (1.95, -1.72), yours (1.05, -1.08), Danny's (1.95, -1.08), radius .14; fruit bowl (1.5, -1.4), radius .16. You sit at (1.05, .02, -.62), eyes 1.06. The knife: blade along +x to .205, handle to -.126, edge +z.

Then film it, look at the fps, run the law check, and show the user a sheet.

## Leftovers

- **Heat at the fire (6).** Started from `match`, `logs` or `warm` the coin is skipped and he still stands at the fire (tests only): put him in his chair in the black. Play the chapter through the coin.
- **Hands.** `guest.gd::_shoes_off`: the toes have to point away from you (`Basis(Vector3.UP, pl.rotation.y)`, no `+ PI`). A hand for the chair under the guest door's handle. The glass (4) is 23 cm off the hand, the record's sleeve (7) 12 cm. Her hand is not seen in `87_her_hand` (9). Old `hold_rot` metas are not used any more.
- **Letters.** The N at the bag a little higher. Try: wrong key, no key, Esc while a letter stands, the `or` key, speed 3.
- **Song.** Pictures 47 to 47c with the hand on the knob; what happens when nobody presses E; clicks are normal again afterwards.
- **Mother.** Picture 56 from further away (`_here_she_is`: -0.02 to about .45), clean closed eyes; look at her in the last room, in the corridor, and at 58. Then stop polishing her.
- **Clicks that turn no heads.** Play chapter 4 from `trick`, the class, one cinematic moment.
- **His smell** begins at his mouth and grows: look at chapters 2, 4, 6, 8, 9 one after the other.
- **Pictures.** 72b (knocking) is too dark. Not looked at yet: stairhall and class door, the "fight" act, the plate, the slammed door, shoes in the hand, hands in the smoke, Danny's finger in your palm, telephone, wet cloth, counting heads, needle, last door.
- **fps.** The sparks of the O (9) ran at 8 to 11 fps with two windows open: measure alone.
- **Docs.** `rules.md`: heat on your skin, the taste as a picture of its own, a smell that comes before the person. `docs/story.md`: the table of scenes, the words you write, the new order of supper.
- `node tools/gen_mouths.mjs` after the new sounds. Line `f_famous` is recorded and not used. Old comments at the head of `stage.gd`, `live_layer.gd`, and at `_d_ranges` in `scanner.gd`.

## What could be better

Claude's view after building it; none of this has been asked for.

1. **Let somebody play it.** Only the test player has played the new state, and Claude cannot listen to it. Two or three people who know nothing about it, watched without help: where they are lost, when they are bored, what frightens them.
2. **More doing with the senses.** Many tasks are one key press. Better: find something by ear, follow a smell, keep still while he listens, choose between seeing the room and keeping quiet.
3. **Make the click cost something.** To see is to be heard: that is the strongest idea the game has. Let it be felt once before the night, in a small way.
4. **Silence.** Before the bad moments take sounds away, so that the player longs to see anything at all. Fewer words from the narrator where a sound already says it.
5. **The people up close.** Mara's face reads older than eleven and her hair as a cap; his arm is lost in his belly. Free motion-capture recordings could make sitting, walking and picking up look more human (check the licence, ask before downloading).
6. **The places.** A sound and a smell of its own for every room, so that you know where you are; things that say who lives there.
7. **The night** can use the father of the free hunt: he already listens and searches.
8. **A test that says how far it got.** A quiet run shows that there are no script errors, not that a chapter was played to its end: the test player should print each scene, and "chapter done".
9. **The story files** are one chain of classes. One script per chapter with a shared helper would break less.
10. **Speed.** The graphics chip is a small one: measure the heavy moments alone (the sparks, the trance, the tree) and give each a budget.

## Checks still to run

Built on 2026-12-27 and **not yet seen in a picture**: the kerb and the neighbour's door (11), the line that says what he is doing (8), the axe, his fall and the burning (9), the darker first scene, Danny writing his note, the knocking hand, the end of the trance, and how the dots move with fear and with thought.

Run on 2026-12-27 without a window: every chapter for 75 s at speed 4, no script errors (the run does not say how far each got). `--law` on 4 and 6 found two faults that had been seen before, so they are real: **FatherGlass** smells 0.1 to 0.2 m beside the glass (after `20bb_full` and `21ab`), and **Coin** jumps 0.4 m (after `28f_listen`).

- **Law check** (`--law`, two or three at a time, speed 2) of every chapter with the new hands. Open findings: YourShoes jump in chapter 2 (after `16_twice`); SchoolBag jumps at the start of `knocks` in chapter 1 (place it before the black lifts). Probably only a slow computer, to run again: Fork, DannyMug (4), Axe (5). Fixed and not checked again: OrangeSlice (1), WetCloth, Receiver, Kid3 (7), Danny when felt (10).
- Not run since the new hands: the song (7), `board` and `three` (8), chapters 10 and 11 to the end, the free hunt, being caught and `--again`, `--tour`, `--model`, `--autotest`.
- `tools/check_placement.gd` (basket, stairhall, chairs, last door, board and shoes, knob, fork, cake).
- Movement: `node tools/poses.mjs`, and `tools/motion.mjs` for every chapter. Before the work the elbows were straight 18 % (Danny), 21 % (father) and 14 % (Ruth) of the time.
- Never done by anybody: playing it by hand, listening to the sounds by ear, how hard the night is for a person.

## Waiting for the user

- Mara never knew her mother: the telephone lines now say "Call home" and "What did they say?". Who is at home is for the user to say.
- The frozen scene in which the father talks to us and Ruth interrupts. He does not touch Mara and does not come close to her in any version of it. Offered instead: he sits across the table and talks calmly; when you don't look, his hand creeps towards the knife, and goes back as soon as you do, until Ruth comes in. Left out until the user decides.
- The father's voice: the user will replace it.
- More free recordings, if wanted (campfire, children laughing, an apple bite, real instruments): ask before downloading anything.

## The recordings, at the very end

Only when the game is finished and all of the text was gone over together, in the order of the story. `node tools/lines.mjs` lists what is missing (about 300 lines, 11,000 letters). ElevenLabs, model `eleven_v4`, one take per line, at most ten calls a minute, never repeat a call that was started: narrator `p3Z6H53S0B1UYOxxhi4V` (Nicole), Danny `FGY2WhTYpPnrIDTdsKH5` (Laura, with `[childlike voice]`), Ruth `cgSgspJ2msm6clMCkdW9` (Jessica), father `WzVKtqQpTUUQ2JNx8YxI` (Silas).
