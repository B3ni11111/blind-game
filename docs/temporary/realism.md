> Purpose: the request "make it feel real" turned into things that can be built and measured: round two (next, not built yet) and round one (done).

# Round two: gravity, an uneven rhythm, a camera that is somebody's head

## What was asked (2027-01-02)

"Very realistic in movement, physics and gravity. A natural, cinematic camera, natural people. And a rhythm that is not even: more like the real thing, not smooth and flowing."

## What that means here

| In plain words | In game terms |
|---|---|
| Gravity | Whatever falls gets faster all the way down (9.8 m/s²) and stops hard; nothing falls by an eased tween. A body goes down like a pole that tips: slow, then fast, a knock, a smaller one, still |
| Uneven rhythm | No two steps alike: how long a step takes, how long and how wide it is, how far the arm swings, all wander (each step leans on the one before). Children more than grown-ups, the limp most |
| Hands | A reach is a throw and a correction: fast at first, most of the way, a tiny wait, then the last bit slowly. Parts of the body do not start or stop together |
| People | They answer a moment later (0.15 to 0.4 s), look in jumps and rest in between, and hold still now and then |
| The camera | A head: it turns fast at first, goes a little too far on a big turn, and settles. Held, it drifts. It follows somebody who moves a moment late. Your own mouse is never touched by any of it |

## How, and where in the code

Build it in this order; each line can stand alone.

1. **`scripts/rhythm.gd`, new and small.** Numbers that wander: each leans on the one before (0.6 to 0.8 of it stays), never a loop, never a sine, a seed for every person. Everything below takes its unevenness from there.
2. **Steps.** `npc.gd`, `_phase += delta * PI / step_interval * hurry * ...`: this clock is perfectly even now. Draw a new length of time at every footfall (grown-ups 3 to 5 %, children 5 to 8 %, more when slow or afraid), and with it the length of the step, 1.5 to 2.5 cm to the side, the swing of the arm. The speed follows the step, so that feet still do not slide (`legs.gd`). A half step before a doorway and a sharp turn (`_ahead`, `_on_the_spot`, `_comes_to_rest`). His limp is the most uneven, and now and then the peg drags. Your own steps the same way (`player.gd`, `head.gd::step`): bob and sound come from the same footfall.
3. **Hands.** `arms.gd`: about 85 to 90 % of the way fast, a tiny rest, a slow correction; the time of two reaches differs by 12 % or so. The head goes first, the arm a moment later, the chest last.
4. **Looks.** `alive.gd` and the gaze in `npc.gd`: quick moves with rests, following somebody in steps. Who speaks looks away as the line begins and back as it ends.
5. **The camera.** `stage.gd::_look` is one even sine: make it a head's turn (fast start, 2 to 4 degrees too far on a turn over 40, settle; a very big one in two moves; a moving goal is followed late). `head.gd`: a slow drift while it is held, never the same twice, and a small start towards a loud noise. Your own body glides by even tweens in `guest.gd` (`_shoes_off`, 0.5 s), `hearth.gd` (to the fire, twice) and `main.gd` (into a hiding place and out): let it take steps. All of it times `Settings.now.shake`.
6. **Gravity.** `npc.gd::fall()` is two eased tweens: make it a pole that tips (angular acceleration 3g / 2L x sin(angle): about 1.2 s for a grown man, most of the way in the last 0.4), a knock with a small bounce, arms and head a moment later. `knife.gd`: whoever is thrown back in the fight. `hearth.gd`: the bag that flies into the fire (`law.let_go` with a speed, not a tween). `guest.gd` and `supper.gd` give `add_drop` invented times: it is sqrt(2 x height / 9.8), as in `add_pour`. Already right: `loose.gd`, `weather.gd`, splinters, you.

On the way, left over from round one: his hips are 26 cm in Mara's chair for two minutes (7, after `27b_the_telephone`, he stands at (0.75, -0.50)); Ruth's right elbow 12 cm in her own back (11, after `96_a_car`), his 16 cm in his (4, after `23_he_knows`). Smaller: Danny's crossed arms (10), your elbow in the wood basket (5), Ruth's bottle in her plate and his hand in his glass (4), feet through the floor while getting down and up (9), Danny's bag in his knee (1), the towel in Ruth's elbow (2).

## When it is done

1. Everything that falls: its speed on landing is what its height says (10 %).
2. Steps: the time from step to step varies by 3 to 5 % (grown-ups), 5 to 8 % (children), and one step is like the one before more than like any other. Feet still do not slide.
3. Reaches: the top speed comes in the first 45 % of the way. Two reaches of the same kind never take the same time.
4. Looks: a head is still between two looks for at least 0.25 s, and no look moves at an even speed.
5. Camera: with "camera movement" at 0 none of it is left; at 1 the head, held still, drifts less than 0.6 degrees.
6. Everything of round one still holds.

`--motion=<file>` with `tools/motion.mjs` writes down how people move (2 to 4); `--law` and `--pierce` watch over 6. Measure once, at the end.

# Round one (done 2027-01-02)

Asked: a more realistic experience: how the camera moves, how people move, limbs that never pass through anything, objects that have laws of their own.

| In plain words | In game terms | Where |
|---|---|---|
| Nothing passes through anything | Every body has a hull; hand, forearm and elbow look for a way round their own body, the furniture and other people; people make room for one another | `clear.gd`, `flesh.gd`, `npc.gd` |
| Objects have laws | Weight, friction, bounce and spin by what a thing is made of; the sound of a knock comes from how hard it was | `loose.gd`, `happen.gd` |
| The camera | The eyes sit on a neck; steps, starting, stopping and breath go through springs | `head.gd`, `player.gd` |
| How people move | Lean into a start, swing on after a stop, feet on the steps of a stair | `weight.gd`, `legs.gd` |

What goes through what, in seconds of touching for every second watched (`--pierce`, all chapters):

| | Before | Now |
|---|---|---|
| Their own body | 4.07 | 0.56 |
| Each other | 0.83 | 0.39 |
| The house and things | 5.05 | 0.52 |

Feet slide 0.1 cm at most. The head goes the same way at 30, 60 and 144 frames a second (under 0.2 cm). A frame of chapter 4 costs 8.9 ms instead of 25.7. Every small thing dropped, thrown and kicked: no fault.

Left out on purpose: motion capture (needs a download: ask first), single fingers, cloth.
