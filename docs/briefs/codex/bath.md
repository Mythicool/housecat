# Furnish one room of the Godot 4.7.2 game Housecat: bath

## Goal
A lived-in room that looks like a photograph from 30 cm height (the player is a cat), built only by code with our mesh builder. As rich and careful as the finished kitchen.

## Read first
`game/src/gen/kit.gd` (header with a complete example, then the public functions), the header and the list of names in `game/src/gen/mats.gd`, `docs/briefs/T05.md` (section "Rules for furniture"), `game/src/house/furniture/leaf.gd`, `game/src/house/plan.gd`, and as the model for quality and structure `game/src/house/rooms/kitchen.gd` with `kitchen_places.gd`, `kitchen_cabinets.gd`, `kitchen_parts.gd`, `kitchen_life.gd`.

## Files you may write
`game/src/house/rooms/bath.gd` (with `static func steps() -> Array`, "at" between 330 and 380, like the kitchen) and `game/src/house/furniture/bath_*.gd` (at most 450 lines each). Nothing else.

## The room
BATH: x 0.4..2.9, z -5..-2.4, floor with small hexagon tiles is there already. Door in the south wall at x 1.3..2.15, its leaf swings into the room (keep x 1.2..2.25, z -3.35..-2.4 free). Window: north wall x 1.3..2.0 (sill 1.35).
Build: white bath tub with feet along the west wall (z -4.9..-3.3) with brass taps, a shower head on a pole and a ring rail for a curtain; toilet at the east wall near z -3.5 with a lid as `Leaf` and a water surface inside; paper holder on the wall beside it (group `paper_holder`, without the roll); wash basin on a small cabinet with two `Leaf` doors at the east wall near z -4.4, brass tap (group `tap`), a mirror above it (use a very smooth metal, the room has reflections) and a lamp (`add_lamp` id `bath_mirror`); subway tiles up to 1.2 m on the walls with a trim; towel rail with two towels that hang in folds (metadata `scratch`); shelf with bottles; laundry basket with a lid; bath mat with thick pile; scales; a small stool.
Loose things: tooth brush cup, two tooth brushes, soap, shampoo bottles, rubber duck, spare paper rolls, cotton jar, comb, nail polish, small plant, hand towel, candle.
Stations: toilet (sit), basin (stand), shower (stand).

## Constraints
- Only `Kit`, `Mats`, `Leaf`, `Plan`, `World` and helpers of the kitchen that are general. No image, sound or model files.
- True sizes in metres. +x east, +z south, floor y = 0. Things have thickness, bevels, gaps, seams, feet, handles, wear. Cloth hangs in folds.
- `Kit.solid` for every surface a cat can stand on, several boxes where there is room below, with `surf` and `gi`.
- Loose things are only listed with `Plan.loose_thing(kind, at, options)`, standing exactly on their surface, some near edges. Stations with `Plan.station`.
- Merge what does not move: at most about 12 mesh nodes per large piece, few materials. No loops over more than 20000 points.
- Typed GDScript with tabs, `class_name` with the prefix Bath, no one-line blocks, comments say why.

## Done when
`bash tools/check.sh` shows no mistake in your files (if Godot cannot run in your sandbox, say so and check types by reading). No node stands in a door way or inside another one: compute the boxes and check them.

## Reply
Changed files, what you ran, list of all pieces with their place and size, anything you were unsure about. Under 25 lines.
