# T0b: the world. Sky, floor, light, and old things that are very big

GOAL
The cat slides out of a sleeve, stops, and looks. The player says "oh". A hall as high as a cathedral lies below the floor of the house: boards 3.2 m wide are the sky, three cracks pour golden light down through dust that has hung there for forty years. And everything in it is something that somebody has lost.

READ
`docs/under/COMMON.md`, `docs/under/CONTRACTS.md` (your promise: `air.gd` and `giant.gd`), `docs/under/PLAN.md` when it is there, in `docs/under/gemini/PLAN_GEMINI.md` part 2 "The Place Itself" and T0, in `docs/under/gemini/AUDIT_GEMINI.md` the parts 1.5, 1.6 and the light in part 2. Then `src/gen/kit.gd` (header), `src/gen/mats.gd`, `src/props/prop_looks.gd` (`PropLooks.of(kind, o)` gives a `Look` with `mesh`, `fill`, `shapes`, `box`), `src/house/light.gd`, `shaders/house/gi.gdshaderinc`, `shaders/house/surface.gdshaderinc`. Look at `shots/under/under_try_a.jpg` and `_b.jpg`: coin, dice, yarn, keys and hair tie of today at 9 to 10 times their size, in the light of one quick lamp. That is the direction, and you can do much better.

YOUR FILES
`game/src/under/{air,shell,giant}.gd`, helpers beside them (`shell_*.gd`), `game/shaders/under/`, `game/tests/t_under_look.gd`. At the same time T0a builds `under.gd`, the ways and `under_bench.gd`: until they exist your test builds the shell itself and puts the cat there with `World.cat.teleport`.

WHAT TO BUILD, one commit each, in this order
1. **`giant.gd`**, first, others need it (30 minutes). `into stand loose thing block` as promised. The trap: a texture for a coin is a blur at ten times its size. Wood, cloth, paper and plaster from `Mats` take a scale, so give them 1 / times and the grain stays true. Things with an own shader (coins, dice, records, books, yarn) need a second fine layer: hairline scratches, dust in the hollows, fibres. Make one include for that (`shaders/under/close.gdshaderinc`) and materials that carry it, without changing an old shader. Shapes for bodies: copy and scale them, a scaled body does not work in Jolt. Big loose things fall slowly (gravity_scale about 0.4, some angular damping): that alone says "big".
2. **`shell.gd`**: the hall x 18 to 54, z -28 to 28, floor 0.5, sky 24. As if a house stood on it, sixteen times too big: boards of honey-coloured old oak from below, dark beams (1.1 m wide, 2.6 m deep) across, points of nails as long as a cat, cobwebs like ropes between them, walls of huge old bricks with soft mortar, a copper pipe, a cloth cable. The floor: felt-gray dust over old planks, pressed hard in the paths, deep in the corners, with small lost things half sunk in (merged, only looks). Everything that stands still in few meshes with few materials. And the overlook: the opening of a giant tweed sleeve at (20.2, 4.2, 0), below it a bolster of moss-green velvet as a slide down to (23, 2.4, 0), room for the bellows of T0a at (19.6, 2.4, 0) (1 m free around it), shoe boxes as steps down to the floor to the north and to the south. The east edge of the overlook stays free: the bridge of T1 begins at (25.5, 2.4, 0). Leave the zones of the others empty, but the floor and the dust are there.
3. **`air.gd`**: one sun through the cracks (`DirectionalLight3D`, two splits, warm), real shafts in volumetric fog, slow motes, a cool deep shade that is never black, warm light coming back from the floor. Try both ways and choose by picture and cost: (A) `gi_on` stays 1, `sky_up sky_side sky_down` become your colours, and `gi_far` a tiny neutral texture of your own: the fur keeps its plush look and metal mirrors these colours; (B) `gi_on` 0 with an own `Environment` with a sky for ambient light and mirrors, perhaps SDFGI. The cat must look as good as in the house. Exposure is a fixed number, but the eye gets used to the dark in the first second after arriving. `off()` gives every value back exactly.
4. **The first look**: stand on the overlook as the player does (the camera of the game, not only a free one) and compose it: something near, the shafts in the middle, a dark far end that makes one curious. Then the same hall from the middle of the floor, and from 15 m up.

TEST `t_under_look`, parts `giant shell air cost`: every kind of a list of 40 giant things is made, has a body that the cat stands on, and no material is stretched; no body reaches out of `Under.BOX`; nothing falls through the floor; all values of the light are the same after `on()` and `off()`; draws from the overlook below 350, whole shell in at most 25 meshes. Speed once at the end with `QUIET=1` on this computer at 2560 x 1440: the graphics card needs at most 8 ms for shell and air with the cat in the picture.

DONE WHEN three pictures (overlook, floor, from above) would pass as photographs of a huge model, Gemini has judged them once and you have repaired the biggest fault, and the others can write `Giant.stand(...)`.

## STATE
26 December, 11:45. Built and committed: `9c13e79` (giant things), `d1c8d64` (hall, light), `a5cd964` (bricks, tweed, tests). All in the test `t_under_look`, parts `giant stands shell air cost film`.

**For the next builders**
- `Giant.stand / into / loose / thing / block` as in the contracts. `Giant.old("oak", tint, grain, {"dust": 0.8, "worn": 0.5, "grime": 0.6})` gives any material of `Mats` the look of the place: use it for all your own Kit shapes. A plain `"oak"` gets only the simple light of the cat's place, not the strips of sun on the floor.
- An own shader: `#include "res://shaders/under/cave.gdshaderinc"`, then `IRRADIANCE = vec4(cave_light(world_place, world_normal), 1.0)` and `RADIANCE = vec4(cave_mirror(world_place, mirrored_look, roughness), 1.0)`. Call `Close.need_cracks()` before you load it, `Close.give_maps(m)` gives it lint and scratches (`close_map`, `close_relief`). Examples: `stone`, `tweed`, `floor`.
- `Giant.loose` is a Prop in `World.props`, `parent` counts only for its place. It never breaks and falls with 0.4 of the weight.
- Making a new form (kind + size + options) costs up to 40 ms, the same again nearly nothing. For many small ones take one size and scale the Transform3D of `into`.
- `air.cracks`: 0 above the crown of the spire, 1 dunes, 2 records, 3 a short one that shines on the overlook. Strips lie on the floor 8.2 m further west and 12.9 m further south. If you move a crack: `LINES` in `air.gd` and `CAVE_CRACK` in `cave.gdshaderinc` (the part `air` compares them).
- Beams lie at x 21 27 33 39 45 51, under side y 21.4. The lamp `overlook` has one of the four shadows.

**Decisions**
- Light, way (A): `gi_on` stays 1, `gi_far` is a neutral texture, `sky_*` follow the cat. The coat looks as upstairs. Old things and the hall work out their light for each pixel.
- `light_angular_distance` of the sun must stay 0. With a size Godot let the sun through the boards over half of the floor.
- `close.gd` reads the text of the old shaders when the game runs and adds a layer behind `fragment()`. When Codex improves a shader, the giant thing improves too. If it no longer finds `fragment()`, the thing keeps the old material and a warning appears.
- Only ten kinds get more corners (`FINE` in `giant.gd`): the builders of the others count points, and more corners made errors in vase and toy mouse.
- Not covered: Gemini could not judge the pictures (its allowance is used up until about 15:00). I judged them myself.

**Weak**: the hall is dark in the north-east corner on purpose, but may need a lamp of T3. In the camera of the game one sees the lower part of the shafts only: T12 could lift the look for a second on arrival. The ends of the bolster cords. The cable on the south wall is hardly seen. `9c13e79` also took in `way_gap.gdshader` of T0a, because I named the whole folder; nothing is lost.

**After the notes of the lead and of T0a** (26 December, 12:00)
- The coat has the same slate gray as in the living room (`shots/under/coat.jpg`, both side by side). The desk lamp was the reason. Lamps of `air.spot` and `air.fill` now leave the cat out, and a weak twin (`Coat`, 0.16 of the energy) shines on the cat alone and follows the lamp. So never make lamps of your own: they would burn the coat white. Way (B) was not built, because the coat is right with (A).
- The strip of sun shows the nap of the velvet, the first picture in the sleeve is brighter (`DARK_AT_FIRST` 0.70), 0.8 m around the bellows (24.2, 2.4, -2.35) are free.
- The hall is drawn on another core (`shell_work.gd`: `Work.mesh(under, func(k: Kit) -> void: ..)` and `Work.show(parent, name, mesh)`, use them too). The main core works 130 ms in all, before it was seconds. Longest bite on the HP without a window: 15 ms, that is a new shader. It cannot be cut, so the goal of 5 ms is missed there. Not measured on this computer.
- `await Giant.prepare(under, kind, times, o)` makes a form in small bites. After it `stand into loose` cost nearly nothing. Call it before each new form in your `build`.
- Speed of the final version (12:16, `9bfd2e7`, this computer alone, 2560 x 1440, with the cat): graphics card 5.2 ms with the camera of the game, 4.5 to 5.1 ms in the other views, 208 to 216 draws, 171 pictures per second or more. The limit was 8 ms and 350 draws. `QUIET=1 TAG=under_cost bash tools/gd.sh 88 --resolution 2560x1440 -- --auto=t_under_look --mods=core,gen,house,props,cat --only=cost`
