> Purpose: Piece 7, speed: what the picture costs, what made it faster, and what could still be done.

Built 2027-01-02. The heavy scenes take about half the time they took, with the same look (old and new pictures of chapters 1, 4, 6, 7, 8, 10 and 11 laid side by side).

## How it is measured

`node tools/test.mjs 62 --story=<folder> --chapter=4 --from=cake --speed=3 --only --times=58` and one of these. One window at a time, and nothing else running: the processor and the chip share their heat, so a busy computer makes the chip look a third slower.

- nothing more: how long a picture takes, moment by moment, and `JERK` where it stood still longer than 70 ms (at `--speed` above 1 a few of them are only the clock catching up)
- `--at=21_supper_people --layers`: what every layer costs there
- `--at=... --ab=<folder>`: the same frozen moment with the shaders in that folder (whole ones, without `#include`): faster? the same picture?

## What it costs now (1600 x 900, Intel UHD; 16.7 ms is 60 pictures a second)

| Moment | before | now |
|---|---|---|
| supper, all four at the table (4) | 18.9 | 10.5 |
| her cake (4) | 22 | 12.6 |
| a smell that spreads (1) | 22 to 26 | 15.6 |
| the record: a place for somebody, her hands, there she is (7) | 20 to 24 | 9 to 11 |
| a letter in front of everything (7) | 25 | 17 |
| the whole house at three (8) | 16 to 18 | 11 to 14 |
| out of the smoke (10) | 21 | 14 to 18 |

## What did it

1. **Dots are points** (`scripts/dots.gd`, `shaders/dot.gdshaderinc`): one corner to work out instead of four. Squares are only what is wide (haze), long (the mother's hair, a streak) or lies slantwise on a surface right in front of you (nearer than 2.2 m).
2. **What cannot be seen is done with first**: turned away, out of the picture, more dots than it takes from here. In the trance a dot's place is worked out before its colour, so that holds there too.
3. **Cheaper haze** (`smoke.gdshaderinc`): the four corners of the noise at once, without a sine, and nothing outside the circle of a puff.
4. **Nothing is made in the middle of a scene.** The trance is made in the black before chapter 7's card. The edges of a shape (`outline.gd`) are found with numbers instead of words and kept for every shape: the first sound of a thing takes 9 ms at most (it was 52), the first time in a hand 8 (it was 74). Balls have 40 corners round instead of 64.

## Tried, and not worth it

- Three corners instead of four: 0.5 ms.
- Telling Godot which boxes are walls, so that what they hide is not worked out (`OccluderInstance3D`): nothing. What is behind a wall is mostly out of the picture already.

## Could still be done

- A box round every figure instead of 400 m, so that nobody behind you is worked out: about a quarter of a millisecond for each of them.
- Fewer dots for what is far away: changes the look, because dots add up.
