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
(not begun)
