> Purpose: The plan for the taste scene at supper, half built: the cake, your fork and the picture of the taste are there (`props.gd`, `you.gd`, `held.gd`, `feast.gd`, `taste.gd`), chapter 4 does not use them yet.

# The taste scene (chapter 4)

What it is for: *he takes everything good: the cake, her tune, your click, Danny's school, and then he wants you.* His food is dull. Then Ruth brings what she made herself; you smell it before she comes in, your own hand brings it to your mouth (bottom middle of the picture), and from there the colours grow until they fill everything. Then he takes it.

## New order of `_supper()`

`_his_glass`, plates (20), `f_eat`, 20b, 21; from "", "glass": `_his_dinner()`; from "", "glass", "cake": `_her_cake()`, then `f_chair`, `d_mom`, silence, slurp, burp, `f_hear`; `_his_trick()`; 3.5 s; `_not_on_monday()`; `_hold(true)`, `f_come`, `n_table`, `_called`, Ruth's plate, the bathroom as now.

## `_lay_your_place()` (at the start)

Your plate and its food go back where they were and smell again; the pieces of the cake go back on the dish (`props.cake` has to keep each piece's `home` as meta); your fork lies at the plate + (.175, -.002, 0) with `Basis(Vector3.RIGHT, -PI*0.5) * Basis(Vector3.BACK, 0.12)`.

## `_his_dinner()`

Look at your plate; `_wait_event("use", "E     EAT", 9.0, Callable(), 14.0)`; `you.takes(fork)`; `you.forks(fork, <the potato nearest to you>, Vector3(0, 0.012, 0), 0.55)`; `you.lifts(fork, 0.0, 0.8)` (picture 20d); `you.lifts(fork, 1.0, 0.35)`; the potato is gone and smells no more; `_you_eat("dinner", 4, ...)`; `n_dull`; the hand with the fork rests on the table.

## `_her_cake()`

1. `r_dessert`. Ruth gets up and walks (2.5, -2.25), (2.74, -1.3), (2.45, -.18), (1.5, -.08) to (1.42, -.56), between you and Danny. She takes your plate (its food as its children, meta "full" keeps it level) out through the hall to x 6.9. Out of sight: plate away, dish in both hands (`hold(dish, true, {"at_once": true, "local": Transform3D(Basis(), Vector3(0, 0.98, -0.36))})`), the kitchen knife on its rim (local (-.04, .018, .126)).
2. **The smell comes in before her**: a `Puff` stream, orange, (6, 1.1, 0), (4.1, 1.25, .05), (2.9, 1.2, -.3), (1.7, 1.12, -.55), (1.15, 1.1, -.72), (1, 1.35, -.9). `n_first`. She hums on her way (a speaker of her own, like `story.hum` in `main.gd`, with `hum_ruth.wav`).
3. She sets the dish down before you at (1.05, .776, -1.09), cuts twice along +-30 degrees, moves piece 0 2.6 cm towards you. `r_cake`. The pieces smell with strength 1.8.
4. "E EAT": the fork goes into `CakeBite` and up to the bottom middle; `feast.dark` to 1, `feast.opens(place of the dish)`. Three times: `_shot(<a new name>)`, `_letter("M", {orange, goal: a Callable at your mouth (camera * (0, -.5, -.9)), patience 9, dim ~.55})`, `taste.chew("cake", i / 2.0)`, `feast.bites()`; wide / lit go to .55 / .45, 1.25 / 1, 2.3 / 1.
5. `burst` 0 to 1 in 2.6 s, `wide` to 3.4, `wood` 0 to 1 in 3.4 s, `fruit`, `bloom`, `falling`; look up to +.35 to +.55. `n_orange`. `taste.swallow()` with `feast.goes_down()`; `dark` to 0. Her hum goes on all the while. The tree comes back as the grove in chapter 7 ("She smelled of oranges").
6. `d_moms`; the hum stops and everybody stops. `f_whose`, `f_pass`; Ruth lays the knife on the table. **"E     PASS IT TO HIM"**: both your hands push the dish to z -1.3 and go back. Only when they are gone he drags it to (1.05, .776, -1.42).
7. `f_hurt`. Ruth stands there with the knife in her hand; `n_held`; she takes it to its place on the kitchen counter (13.45, .92, .05), you hear it from there; `n_counter` (this prepares "Mara! The knife! On the counter!" in chapter 9).
8. Meanwhile he eats all of it, your piece first (order 0, 3, 2, 4, 1, 5). The orange in the air goes into his mouth and green comes out. He scrapes the dish and hums her tune: `n_ate`. Ruth comes back and sits down.

## New lines (subtitles until the end)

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

## Still to write for it

- `you.rests()` (`_job += 1; _does.clear(); busy = false`): after `lifts` the hand stays busy.
- `stage.gd::_sets_down(p, thing, there, seconds)` for things carried in both hands: tween `thing.get_meta("holder").local` to `p.frame().affine_inverse() * there`, then `p.let_go(thing, there)`.
- `held.gd`: a `forget(what)`, because the look of a held thing is kept by its instance id and the dish loses its pieces.
- `stage._reset()`: `feast.stops()`, fork and cake away. `story.gd`: `WRITTEN` 4: "M", `Feast.prepare()` in the black, the new lines in `_someone_speaks`. Start word `cake`.
- `feast.gdshader`: pith and skins are a little grey.
- The table: top y .775 (x .7 to 2.3, z -1.85 to -.95), plates y .783: his (1.05, -1.72), Ruth's (1.95, -1.72), yours (1.05, -1.08), Danny's (1.95, -1.08), radius .14; fruit bowl (1.5, -1.4), radius .16. You sit at (1.05, .02, -.62), eyes 1.06. The knife: blade along +x to .205, handle to -.126, edge +z.

Then film it, look at the fps, run the law check, and show the user a sheet.
