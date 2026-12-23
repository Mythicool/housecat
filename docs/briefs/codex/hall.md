# Furnish one room of the Godot 4.7.2 game Housecat: hall

## Goal
A lived-in room that looks like a photograph from 30 cm height (the player is a cat), built only by code with our mesh builder. As rich and careful as the finished kitchen.

## Read first
`game/src/gen/kit.gd` (header with a complete example, then the public functions), the header and the list of names in `game/src/gen/mats.gd`, `docs/briefs/T05.md` (section "Rules for furniture"), `game/src/house/furniture/leaf.gd`, `game/src/house/plan.gd`, and as the model for quality and structure `game/src/house/rooms/kitchen.gd` with `kitchen_places.gd`, `kitchen_cabinets.gd`, `kitchen_parts.gd`, `kitchen_life.gd`.

## Files you may write
`game/src/house/rooms/hall.gd` (with `static func steps() -> Array`, "at" between 330 and 380, like the kitchen) and `game/src/house/furniture/hall_*.gd` (at most 450 lines each). Nothing else.

## The room
HALL AND ENTRY: hall x -1.6..2.9, z -2.4..-1; entry x 0.4..2.4, z -1..5, one space. Front door in the south wall at x 0.9..1.9. Openings: arch to the living room in the wall x 0.4 at z 1.0..2.8, arch to the kitchen in the wall x -1.6 at z -2.15..-1.25, doors in the wall z -2.4 at x -1.1..-0.25 and x 1.3..2.15, door in the wall x 2.9 at z -2.15..-1.3, door in the wall x 2.4 at z 0.2..1.05. A radiator stands at x 0.2..0.95, z -2.4. Keep a way of 0.9 m free everywhere.
Build: long runner rug in the entry with fringe (surf carpet); door mat with snow crumbs; coat rack at the wall x 2.4 between z 1.5 and 2.7 with a winter coat, a rain coat, a long scarf that hangs down (group `climbable`) and a bag; shoe rack below with boots, sneakers and shoes with laces; narrow console table at the wall x 0.4 between z 3.2 and 4.4 with a round mirror above, a table lamp (`add_lamp` id `entry_table`), a drawer (`Leaf`); umbrella stand; a small chest against the south wall of the hall at x -1.3..0.1; pictures in a row; a key board; a cat flap look at the bottom of the front door is not needed; a parcel in the corner.
Loose things: bowl with keys, letters, a vase with fir twigs, gloves, hat, dog-eared magazine, small wooden figures, sun glasses, umbrella, candle, framed photo, bell, an orange.
Stations: front_door (stand, facing the door), coats (stand), console (stand).

## Constraints
- Only `Kit`, `Mats`, `Leaf`, `Plan`, `World` and helpers of the kitchen that are general. No image, sound or model files.
- True sizes in metres. +x east, +z south, floor y = 0. Things have thickness, bevels, gaps, seams, feet, handles, wear. Cloth hangs in folds.
- `Kit.solid` for every surface a cat can stand on, several boxes where there is room below, with `surf` and `gi`.
- Loose things are only listed with `Plan.loose_thing(kind, at, options)`, standing exactly on their surface, some near edges. Stations with `Plan.station`.
- Merge what does not move: at most about 12 mesh nodes per large piece, few materials. No loops over more than 20000 points.
- Typed GDScript with tabs, `class_name` with the prefix Hall, no one-line blocks, comments say why.

## Done when
`bash tools/check.sh` shows no mistake in your files (if Godot cannot run in your sandbox, say so and check types by reading). No node stands in a door way or inside another one: compute the boxes and check them.

## Reply
Changed files, what you ran, list of all pieces with their place and size, anything you were unsure about. Under 25 lines.
