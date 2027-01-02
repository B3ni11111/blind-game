> Purpose: the request "make it feel real" turned into things that can be built and measured: round two and round one (both done).

# Round two: gravity, an uneven rhythm, a camera that is somebody's head (done 2027-01-02)

Asked: "Very realistic in movement, physics and gravity. A natural, cinematic camera, natural people. And a rhythm that is not even: more like the real thing, not smooth and flowing."

| In plain words | What was built | Where, and the number to turn |
|---|---|---|
| Uneven | Numbers that wander, each leaning on the one before; drifts; the shapes of a look and of a head's turn | `rhythm.gd` |
| Steps | Every step its own length of time, place, height and swing of the arms; shorter and slower round a sharp corner; now and then he does not lift the peg | `npc.gd::_next_step` (`uneven`), `legs.gd` (`astray`), yours: `player.gd` (`_even`) |
| Hands | A throw of about 88 % of the way, then a slow correction; the eyes first, two hands never together, the chest last | `arms.gd::_set_out` (`after`, `miss`), `alive.gd::_begin` |
| Looks | They notice after 0.15 to 0.4 s, look in quick moves and rest in between; who begins to speak looks away for a moment (he rarely does) | `npc.gd`: `_who_they_see`, `_turned`, `_looks_about`, `looks_away` |
| The camera | `_look` turns like a head; your mouse comes on top of it, always. Held, it drifts. It starts towards something loud. Short ways are steps and not a glide (`player.steps_to`) | `stage.gd::_look`, `rhythm.gd::head_turn`, `head.gd` (`HELD`, `starts`) |
| Gravity | He falls like a pole that tips, and the sound comes when he lands (`hits_floor`); whatever flies takes as long as its height says (`_flies`); jumps, drops, the ball, the coin, the bag, whoever is thrown down | `npc.gd::_falls`, `become(.., drops)`, `stage.gd::_flies` |

Measured with `tools/check_rhythm.gd`:

| | Wanted | Is |
|---|---|---|
| The time of a step varies by | 3 to 5 %, children 5 to 8 % | Ruth 3.8, he 4.7 (without his limp), Danny 6.1 |
| A step is like the one before | more than like any other | 0.45 to 0.71; the fifth before: 0.1 at most |
| Feet slide | not | 0.00 cm |
| A hand is fastest after | less than 45 % of its way | 44 to 46 % |
| A head rests between two looks | 0.25 s | 0.28 s and more |
| He falls | about 1.2 s | 1.17 s, two thirds of it in the last 0.4; lands 5 % slower than a pole would |
| Your head, held still, drifts | less than 0.6 degrees | 0.33; with "Shaking" at 0: nothing |

Left out: a half step before a doorway (only before a sharp turn).

What goes through what (`--pierce`), against the version before: about the same. In their own body a little less in 2, 4, 6, 9 and 11, and more in 1 (259 to 320 s, mostly Danny's bag on his elbow). In the house less in 7 and 9, a little more in 1 and 6, and in 4 your own shoulder more in the back of your chair (nobody sees it). Repaired: his hips in Mara's chair (7), Ruth's elbow in her back while she has you by the hand (11, 4: mostly). Still there: his left elbow 9 cm in his own chest as he leans on the table (4, after `23_he_knows`), and the smaller ones of round one: Danny's crossed arms (10), your elbow in the wood basket (5), Ruth's bottle in her plate and his hand in his glass (4), feet through the floor while getting down and up (9), Danny's bag in his knee (1), the towel in Ruth's elbow (2).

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
