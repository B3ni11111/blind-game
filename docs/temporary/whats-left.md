> Purpose: Where the work stopped on 2027-01-02, and what is left, cut into pieces of one conversation each.

## Where it stands

- Everything is on `main`. All twelve chapters can be played from beginning to end. `play.bat` always brings the newest version that loads; the menu shows which, bottom right.
- Just finished: "make it feel real", round two: gravity, an uneven rhythm, a camera that is a head (`realism.md`, first part). Not yet felt by the user: what is too much or too little is one number each (the table there). Before that: round one. Before that: the song and the trance, the letters, the axe and the fire, the road, the smoke, the state of mind in the picture.

## The pieces, in this order

Each one is a conversation of its own: read this page, the note and the code it names, and no more. Finished means: built, `node tools/check.mjs` once, this page up to date, pushed, and the user told in a few words where in the game to look.

1. **Movement, round two: done** 2027-01-02, but for what the user says after playing.
2. **A bigger house: first round built** 2027-01-02, not yet felt by the user. Wardrobes one can get into (`wardrobe.gd`), a smell for every room and a sound for nearly every one (the colours: `house.gd`, above `food`; the sounds: `main.gd`, after the washer), a dining room (`house_dining.gd`), his boots, the row of empty bottles, shelves with tins and jars instead of books, washing and a bean bed in the garden, a fountain in the school corridor. Still open: a use for the dining room in a scene (ask). Who the children are: three things nobody sends you to, found by hand on the night round (chapter 8, built 2027-01-02, `night.gd::_what_is_left`, test `--from=left`): the birthday notches by Danny's door, Ruth's school bag with the books in it, a dog's collar still buckled. Their three lines are new.
3. **The night (8): a small version built** 2027-01-02, not yet felt by the user. Two things to fetch, in any order: his keys (the washing machine) and your shoes (by the tall clock in the dining room; you find them by its ticking and the polish). Without shoes the front door is no way out. When he has heard something and found nothing, he goes once to the nearest wardrobe, or to the big table, and knocks on it: whoever keeps still in there is not found (`night.gd::_looks_where_one_hides`, `stalker.gd::look_into`). Under the tablecloth one can hide. Tests: `--from=shoes`, `--from=knocks`. Still open: more to find, more rooms on his round, whether it is too hard or too easy (only the user can say).
4. **Taste at supper (4): built** 2027-01-02 (`story/cake.gd`), not yet felt by the user. His potatoes taste of nothing; Ruth's cake is smelled before she is there; the bite is the orange that bursts into its tree, with one letter (M); Danny says whose it is; you pass it, and he eats all of it and hums her tune. Ruth holds the knife a little too long, and puts it back on the kitchen counter when he says so. (It does not come back: since 2026-12-27 chapter 9 is his own axe.) Test: `--from=cake`.
5. **Story and text (next; needs the user).** Why do we come to kill him? A few short words that tell who each of them is. Does somebody who plays it for the first time understand everything? All lines in the order of the story, to go over with the user: ready in `all-the-text.md`. Not used any more: `f_warm1`, `f_warm2`, `f_far1`, `f_far2`, `f_famous`, `r_knife`.
6. **Sound.** A reason, a level and a direction for each one, nothing at random, the song in surround. `node tools/gen_mouths.mjs` after new sounds. Measured 2027-01-02, without ears (`node tools/loud.mjs`): every recording of a kind is equally loud, begins at once, has a place, and the loops have no seam. What is left needs the user's ears: which sounds are too loud, too often or wrong.
7. **The end.** The user goes over all of the text, only then the recordings (below), and the release.

## Design decisions

`rules.md` holds the rules and wins any argument. These are the decisions behind them, in short.

- **The shape.** A story first, a horror game in stretches. It gets worse slowly. You cannot keep away from him: he is part of the evening, and every scene asks for a small task that belongs to it. You are a child, at your friend's height.
- **What you see.** Black, until something reaches a sense. Nobody glows and nobody appears without a reason. Colour always means something. Green is his stink and nothing else: food is never green.
- **One thing is one thing.** A thing, its outline, its smell and its sound come, move and go together. Nobody jumps or spins; a scene moves people only while the picture is black.
- **Smell and taste.** A whole apple has no smell, a bitten one smells red. His breath stinks first, the rest of him as the night goes on, stronger when he shouts. Taste is seen at your mouth.
- **Art moments, one sense each.** The record: hearing. The fire: heat on your face and skin. Supper: smell and taste, your hand with the fork at the bottom middle. Few of them, and never by force.
- **Their mother.** A white dress and a look of her own. In the dance the three of them dance and Mara watches; the great shape that holds the room is her.
- **The click.** Yours at any moment; in the big moments the echo fades by itself. Only the song takes it: clicks smear, then stop until you are out. Heads turn to a click only where the story wants that.
- **Letters.** The world goes slow, never still; you press the letter and the moment bursts.
- **Your body** takes part by itself: down to pick something up, close to the fire with a log, the fork to your mouth.
- **Sound.** Recordings only, never synthesized. No dishes in the fight, not much snoring, no breathing. New voice lines only at the very end. About 125 free recordings are in: ask before downloading more.
- **Limits.** Violence and fear may be shown. Nothing sexual, not even as a hint or under another name; the children are always dressed; nobody is seen in the bath; he never enters a child's room at night, has no pet names for the girls, and does not touch Mara; the fight on the floor reads as a fight and nothing else.

## Waiting for the user

- Mara never knew her mother: the telephone lines now say "Call home" and "What did they say?". Who is at home is for the user to say.
- The frozen scene in which the father talks to us and Ruth interrupts. He does not touch Mara and does not come close to her in any version of it. Offered instead: he sits across the table and talks calmly; when you don't look, his hand creeps towards the knife, and goes back as soon as you do, until Ruth comes in. Left out until the user decides.
- The father's voice: the user will replace it.

## Small things, to take along when you are there

- Never seen in a picture: the darker first scene, Danny writing his note, the knocking hand, the end of the trance, and how the dots move with fear and with thought.
- From 2026-12-27, not looked at since, so some may be gone: his smell growing from chapter 2 to 9; the fire started from `match`, `logs` or `warm` with him still standing there (tests only); wrong key, no key and Esc while a letter stands; the song when nobody presses E; the sparks of the O (9) at 8 to 11 fps with two windows open.
- `f_famous` is recorded and not used.

## What could be better

Claude's view after building it; none of this has been asked for.

1. **Let somebody play it.** Two or three people who know nothing about it, watched without help: where they are lost, when they are bored, what frightens them. Claude cannot listen to it.
2. **More doing with the senses.** Many tasks are one key press. Better: find something by ear, follow a smell, keep still while he listens, choose between seeing the room and keeping quiet.
3. **Make the click cost something.** To see is to be heard: that is the strongest idea the game has. Let it be felt once before the night, in a small way.
4. **Silence.** Before the bad moments take sounds away, so that the player longs to see anything at all. Fewer words from the narrator where a sound already says it.
5. **The people up close.** Mara's face reads older than eleven and her hair as a cap. Free motion-capture recordings could make them more human (check the licence, ask before downloading).
6. **The story files** are one chain of classes. One script per chapter with a shared helper would break less.
7. **Speed.** The graphics chip is a small one: measure the heavy moments alone (the sparks, the trance, the tree) and give each a budget.

## The recordings, at the very end

Only when the game is finished and all of the text was gone over together, in the order of the story. `node tools/lines.mjs` lists what is missing (about 300 lines, 11,000 letters). ElevenLabs, model `eleven_v4`, one take per line, at most ten calls a minute, never repeat a call that was started: narrator `p3Z6H53S0B1UYOxxhi4V` (Nicole), Danny `FGY2WhTYpPnrIDTdsKH5` (Laura, with `[childlike voice]`), Ruth `cgSgspJ2msm6clMCkdW9` (Jessica), father `WzVKtqQpTUUQ2JNx8YxI` (Silas).
