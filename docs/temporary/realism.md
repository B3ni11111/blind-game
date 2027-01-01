> Purpose: the request "make it feel real" (2027-01-01) turned into things that can be built and measured.

## What was asked

A more realistic experience: how the camera moves, how people move, limbs that never pass through anything, objects that have laws of their own.

## What that means here

| In plain words | In game terms | How it was before |
|---|---|---|
| Nothing passes through anything | Collision-aware IK: every body has a hull (torso profile, limbs as capsules); hand, forearm and elbow look for a way round their own body, the furniture and other people | `arms.gd` knew where the hand should be and nothing about what is in between |
| Objects have laws | Rigid bodies: mass, centre of mass, friction, bounce, spin, by what they are made of; the sound of a knock comes from how hard it was | `happen.gd` moved a thing as one point, and stood it upright at the end |
| The camera | A head on a neck: the eyes sit in front of the axis they turn about; steps, starting, stopping and breath go through springs | the camera turned about itself, and bobbed on a perfect sine |
| How people move | Weight: lean into a start, swing on after a stop, feet on the steps of a stair, room for one another | smooth, but weightless |

## When it is done (each one is measured, not judged)

1. **Own body.** No hand or arm deeper than 1.5 cm in its own trunk, head or thighs for longer than 0.1 s.
2. **The world.** No hand, arm, leg or held thing deeper than 2 cm in furniture, walls or doors for longer than 0.1 s.
3. **Each other.** Trunks never overlap. A hand on somebody lies on them: 1.5 cm at most.
4. **Things.** Nothing thrown at 8 m/s goes through a wall. Nothing ends in the air or deeper than 1 cm in what it lies on. A mug may end on its side, a ball rolls, a coin rings and falls over.
5. **You push things.** Walk into a chair and it gives way, scrapes, and is heard, by him too.
6. **Camera.** The head goes the same way at 30 and at 144 frames a second (1 cm). It is never inside a wall. With "camera movement" at 0 in the settings none of it is left.
7. **Feet** stand on what is under them, on stairs too, and do not slide.
8. **Speed.** Not more than 1 ms a frame dearer than before.

`--pierce` (scripts/pierce.gd) measures 1 to 3 in every scene the bot plays; `tools/check_things.gd` measures 4.

## Left out on purpose

A bigger house (next in line), motion capture (needs a download: ask first), single fingers, cloth, new voice lines.
