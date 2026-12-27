# D0b: the hall. Building, light, cardboard and steel

GOAL
A parcel depot at night that a stranger takes for a photograph: bright islands on a worn concrete floor, dark lanes between them, steel trusses that vanish in the dark, snow that blows in below one door. And the two things that every other builder needs from you: cartons and steel.

READ `docs/depot/COMMON.md`, `PLAN.md` (part "The hall in numbers"), `CONTRACTS.md` (`light.gd`, `carton.gd`, `steel.gd`: keep every name), `docs/DESIGN.md` part "Look", `docs/depot/CHEATS.md` parts Kit and Mats when it is there. Then how the Under does it: `game/src/under/{air,shell,shell_work,shell_floor,close}.gd`, STATE of `docs/under/briefs/T0b.md`, and `game/src/props/shapes_desk.gd` (`_parcel`) for the cardboard of the house.

YOUR FILES `game/src/depot/{light,shell,carton,steel}.gd`, `game/src/depot/shell/`, `game/shaders/depot/{carton,steel,floor,wall,yard,snow_in,beam}*`, `game/tests/t_depot_hall.gd`. At the same time D0a builds `depot.gd` and the test bench. Until they exist, test with a small scene of your own (`extends Bench`, your nodes below `World.stage` at the right place, the house hidden).

STEPS, one commit each, in this order
1. **`carton.gd` and `steel.gd`, within the first 35 minutes, because others wait for them.** Cardboard is the main actor of this place. From 20 cm one sees: the waves of the board at a cut edge and shimmering through the paper, fibres, a torn spot, a dent with a soft highlight, crushed corners, brown tape with a wrinkle and dust under it, printed marks (two arrows up, a glass, an umbrella, a number, a bar code) in slightly uneven ink, and on some a white label. No two look the same (`seed`), but hundreds cost one draw. Loose ones are ordinary `Prop`s (`Props.make`, own shape or a kind that fits, weight by size) that belong to this place. `open()` has flaps that move.
   `steel.gd`: painted sheet with chipped edges and rust that begins there, bare steel with brushed light, black rubber, concrete, yellow and black stripes, acrylic, screens, printed words made of strokes.
2. **The building**: floor (concrete with saw cuts, tyre marks, old paint of lanes and numbers, wet spots by the open door), walls of folded sheet steel, eight trusses at y 11 without any column inside, roof with a skylight at x -1.5 to 1.5, z -14 to 6, the doors of the gate with rubber seals and hazard stripes, the frame of the rack with its three shelves, the control room as a building (floor at 4.5, glass to the south, balcony, steel stair, the open den below it). All of it solid where a cat walks, with the right `surf`, `gi`-free. Leave free what the plan gives to others: tower, belts, pool, table, printers.
3. **Light**: four lamps with shadows as in the plan, cheap ones for the rest, haze in the cones, faint blue through the skylight, `on()` and `off()` that give every value of the house back (environment, exposure, global shader values: see `air.gd`), `dim`, `beacon`, `alarm`. The gray cat must stand out against the floor on every island, and one must see where to walk in every lane.
4. **The yard** behind the van door at x -14: one sodium lamp, a street in deep snow, falling flakes, the back of a white van with open doors (its loading floor at the height of the ramp, solid). Below the door at x 14, open by 0.4 m, snow blows in and lies 1.5 m far.
5. **The small things that make it true**: cable trays, a sprinkler pipe, a fire extinguisher, a hose reel, a broom, a hi-vis vest on a hook, a cup with a dead tea bag, a wall clock that stands at five to three, one paper star that somebody has put up for Christmas. Merged, cheap.

TEST `t_depot_hall`: `parts` (each size of carton, open and shut, worn and wet, in one picture from 0.5 m), `look` (first look from `Depot.at(0, 2.3, 16)` to the north; four views from 0.3 m; from the balcony back), `walk` (the cat climbs the rack to the balcony and the stair, no rescue), `off` (values of the house are back), `cost`.
Compare every picture with what you know of real warehouses at night. Typical faults of code: everything clean, everything the same size, edges like knives, black shadows, a floor without a history.

DONE WHEN the first look holds up as a photograph at 960 wide (ask Gemini twice), the hall alone costs less than 260 draws and 4.5 ms of the card at 2560 x 1440, and the others can make a carton in one line.

## STATE
27 December, 06:45. Committed: `f3a5ac3` cartons and steel, `8ad930c` the whole hall with its light. Steps 1 to 5 of the brief stand. Test `t_depot_hall`: `carton light walk` green on the HP, `look` for pictures.

**For the next builders**
- Cartons, `at` is the middle of the bottom, long side and tape along x:
  `Carton.loose(Transform3D(Basis.IDENTITY, Depot.at(0, 0, 4)), &"middle")` · `Carton.into(k, Kit.put(-39, 0, 4, 20), Vector3(0.6, 0.45, 0.45), {"worn": 0.8, "words": "NOT A CAT"})` · `var m = Carton.many(zone, &"small", 200)`, `m.set_one(i, at, {"seed": 7})`, later the cheap `m.move_one(i, at)`, `m.hide_one(i)` · `var b = Carton.open(zone, at, size)`, `b.flaps(1.0)`.
  Give a `seed` when a carton shall look the same again. `loose` has 24 looks for each size, the first of each costs 2 to 4 ms. Before `into` in `depot.aside()` call once `Carton.Shape.board("carton")` on the main core.
- `Steel.paint(Color.WHITE, 0.5)` with `k.tint = Steel.ORANGE` keeps many colours in one draw. `Steel.sign(parent, "R 1", at, size, ink, back, glow)` is a plate with words, `back = Color.TRANSPARENT` only the letters, `glow = 2` a screen. A screen that changes: `var m = Steel.words(..).duplicate()`, then `Steel.write(m, "BREAD\n4.2 KG")`.
- An own shader: `Steel.own("file")` (shaders/depot/file.gdshader) gives it wear and concrete, `#include "res://shaders/depot/steel_light.gdshaderinc"` and `IRRADIANCE = vec4(hall_light(place, normal), 1.0); RADIANCE = vec4(hall_mirror(place, mirrored, roughness), 1.0);`. Materials of the house (`Mats.of`) work too, they get the light of the place of the cat.
- Light: `depot.light.spot(id, from, to, light.kelvin(3000), 20.0, reach, angle)`, without a shadow. Brightness later only with `light.power(id, share)`. A lamp of your own must be made by `spot` or `fill`, or it burns the coat white.
- The rack is the way up: 1.2 everywhere, 2.4 in the two western bays, 3.6 in the outer bays, then the balcony (x -5 to -4, open at z -17.6 to -16.5). The stair has a slope as its body. The control room is empty for D7, its door is at x -4, z -20.2 to -19.1.
- The loading floor of the van is solid, top at y 0, x -14.9 to -13.1, z 21.3 to 24.7, 1.95 high.

**Decisions**: walls, roof and floor throw no shadow (all lamps hang inside). The mesh that throws the shadow of the cat gets the layer of the room while the cat is here (`light.gd`, `_shade_of_the_cat`).
**Open**: does the cat throw a shadow (experiment on the HP)? · test `off`: exposure · draws counted · speed on the good card not measured, drive C: was full (355 MB), the lead stopped all games on this computer.
