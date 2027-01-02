> Purpose: Piece 7, speed: what the picture costs, what was tried, and what is left to build.

## How it is measured

`node tools/test.mjs 62 --story=<folder> --chapter=4 --from=cake --speed=3 --only --times=58` and one of these, one window at a time (two share the chip):

- nothing more: how long a picture takes, moment by moment
- `--at=21_supper_people`: what every layer costs there
- `--ab=<folder>`: the same frozen moment with the shaders in that folder (whole ones, without `#include`): faster? the same picture? (a folder called `points...` also draws them as points)

## What it costs (supper, all four at the table, 1600 x 900, Intel UHD: 17 to 19 ms; 16.7 is 60 a second)

| Layer | ms | Dots |
|---|---|---|
| the house (`echo_fixed`) | 4.6 | 443,706 |
| people, what lights them (`figure_live`) | 3.5 | 160,151 |
| smell of the food (`smell`) | 2.5 to 3.3 | 15,692 |
| people in the echo (`figure_scan`) | 1.9 | 160,151 |
| the glow | 1.6 | |
| his breath, his haze (`figure_breath`, `figure_stink`) | 1.1, 0.7 | 1,655 |
| people heard (`figure_heard`) | 1.1 | 146,279 |
| everything else | 2 | |

It is the corners that cost (a dot is a square: each of its four corners is worked out in full), not the painting. Exception: smell and breath, there it is the painting (`wisp()`, two noises for every point of the picture).

## What helps (tried)

1. Dots that cannot be seen (turned away, out of the picture) are done with before anything is worked out: 1 to 2 ms, the picture is the same to the last point.
2. Dots as points (one corner) instead of squares (four): 11.9 to 8.0 and 15.8 to 11.1 ms. People look exactly the same. Only the dots right in front of you (`v_grain`, nearer than 2.2 m), which lie slantwise on their surface, must stay squares.
3. Three corners instead of four: 0.5 ms, not worth it.

## To build

- [ ] `scripts/dots.gd` (`point()`, `square()`, `squares(shader)`: the same shader with `#define SQUARES`) and `shaders/dot.gdshaderinc` (`CORNER(size)`, `DOT_UV`, `DOT_SIZE(size, depth)`)
- [ ] The house: `world_dots.gd` gives every block its dots as an `ArrayMesh` of points (place, normal, CUSTOM0 = material + 0.5 on an edge), and those on a surface once more as a MultiMesh of squares, shown only where the block is nearer than 2.2 m in front of you (always while a room lets go: `trip_on`). `scanner._fixed_mat` becomes two materials set as one; `song.paints` is called for both (`main.gd`). The gate and the neighbour's door (`own_dots`) too: `stage.gd` (twice) and `rain.gd::_turns` look for `MultiMeshInstance3D` among their children
- [ ] People, things in a hand, your hands: points. Squares stay: the mother (her hair is strands), `stink`, `breath`
- [ ] `echo_detail`, `sound_blur`, `orchard` (the tree), `trip`: points
- [ ] Smell, breath: a table of numbers for the noise instead of working it out, or less to paint
- [ ] Nobody out of the picture is worked out (a box round every figure instead of 400 m), `heard` only while there is something to hear
- [ ] Measure again: chapters 1, 4, 6, 7, 9, 10. Then `node tools/check.mjs`, and pictures of a few scenes next to the old ones
- `rendering_device/driver.windows="vulkan"` in `project.godot`: points need it (Direct3D has no size for them)
