# Furnish one room of the Godot 4.7.2 game Housecat: bedroom

## Goal
A lived-in room that looks like a photograph from 30 cm height (the player is a cat), built only by code with our mesh builder. As rich and careful as the finished kitchen.

## Read first
`game/src/gen/kit.gd` (header with a complete example, then the public functions), the header and the list of names in `game/src/gen/mats.gd`, `docs/briefs/T05.md` (section "Rules for furniture"), `game/src/house/furniture/leaf.gd`, `game/src/house/plan.gd`, and as the model for quality and structure `game/src/house/rooms/kitchen.gd` with `kitchen_places.gd`, `kitchen_cabinets.gd`, `kitchen_parts.gd`, `kitchen_life.gd`.

## Files you may write
`game/src/house/rooms/bedroom.gd` (with `static func steps() -> Array`, "at" between 330 and 380, like the kitchen) and `game/src/house/furniture/bedroom_*.gd` (at most 450 lines each). Nothing else.

## The room
BEDROOM: x 2.4..6.6, z -1..5. Door in the west wall at z 0.2..1.05, its leaf swings into the room (keep x 2.4..3.35, z 0.1..1.2 free). Windows: east wall z 1.2..3.0 (sill 0.6, radiator below), south wall x 3.8..5.4 (sill 0.6).
Build: double bed 1.6 x 2.05 with the head at the north wall, middle at x 4.65, wooden frame, 20 cm free space below, mattress, sheet, two pillows, a thick duvet with folds that hangs over the sides (its own node in the group `blanket`), a folded wool blanket; two different bedside tables with lamps (`add_lamp` ids `bed_left`, `bed_right`); wardrobe 1.7 wide at the west wall from z 1.7, with two `Leaf` doors, clothes on a rail inside and hat boxes on top; chest of four drawers (`Leaf` slides) with a mirror at the south wall left of the window; a chair with a heap of clothes; round rug; laundry basket; two storage boxes under the bed; pictures; a small shelf; curtain rods above the windows.
Loose things: alarm clock, glass of water, books, glasses, phone, hand cream, jewellery bowl, perfume bottles, candle, framed photos, socks, slippers, hair ties, a plant.
Stations: bed (pose lie), bed_edge (sit), wardrobe, dresser (stand).

## Constraints
- Only `Kit`, `Mats`, `Leaf`, `Plan`, `World` and helpers of the kitchen that are general. No image, sound or model files.
- True sizes in metres. +x east, +z south, floor y = 0. Things have thickness, bevels, gaps, seams, feet, handles, wear. Cloth hangs in folds.
- `Kit.solid` for every surface a cat can stand on, several boxes where there is room below, with `surf` and `gi`.
- Loose things are only listed with `Plan.loose_thing(kind, at, options)`, standing exactly on their surface, some near edges. Stations with `Plan.station`.
- Merge what does not move: at most about 12 mesh nodes per large piece, few materials. No loops over more than 20000 points.
- Typed GDScript with tabs, `class_name` with the prefix Bedroom, no one-line blocks, comments say why.

## Done when
`bash tools/check.sh` shows no mistake in your files (if Godot cannot run in your sandbox, say so and check types by reading). No node stands in a door way or inside another one: compute the boxes and check them.

## Reply
Changed files, what you ran, list of all pieces with their place and size, anything you were unsure about. Under 25 lines.
