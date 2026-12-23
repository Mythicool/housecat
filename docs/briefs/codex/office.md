# Furnish one room of the Godot 4.7.2 game Housecat: office

## Goal
A lived-in room that looks like a photograph from 30 cm height (the player is a cat), built only by code with our mesh builder. As rich and careful as the finished kitchen.

## Read first
`game/src/gen/kit.gd` (header with a complete example, then the public functions), the header and the list of names in `game/src/gen/mats.gd`, `docs/briefs/T05.md` (section "Rules for furniture"), `game/src/house/furniture/leaf.gd`, `game/src/house/plan.gd`, and as the model for quality and structure `game/src/house/rooms/kitchen.gd` with `kitchen_places.gd`, `kitchen_cabinets.gd`, `kitchen_parts.gd`, `kitchen_life.gd`.

## Files you may write
`game/src/house/rooms/office.gd` (with `static func steps() -> Array`, "at" between 330 and 380, like the kitchen) and `game/src/house/furniture/office_*.gd` (at most 450 lines each). Nothing else.

## The room
OFFICE: x 2.9..6.6, z -5..-1. Door in the west wall at z -2.15..-1.3, its leaf swings into the room (keep x 2.9..3.85, z -2.3..-1.1 free). Window: east wall z -3.7..-2.1 (sill 0.8, radiator below).
Build: oak desk 1.6 x 0.75 at the north wall, middle at x 4.9, with a drawer unit (`Leaf` slides); monitor on an arm with a screen surface of its own in the group `desk_screen`, laptop with a lid as `Leaf` (group `laptop`), keyboard with 80 single keys as one mesh plus a node in the group `keyboard`, mouse with cable, web camera, desk lamp (`add_lamp` id `desk`), head set on a hook; swivel chair with five wheels whose upper part is its own node (group `swivel`); bookshelf 1.2 wide at the west wall north of the door with files, books and boxes; printer on a low cabinet; cork board with notes and photos; waste paper basket with crumpled paper; cable mess with a power strip; guitar on a stand; two moving boxes in the corner, one open so that a cat fits in; a rug; a fern.
Loose things: mug, pens in a cup, stapler, paper stacks (`paper` kind, ten single sheets near the edge), sticky notes, phone, headphones, small figure, calculator, books, coffee glass, plant pot, snow globe, scissors case, tape.
Stations: desk (sit), printer (stand), bookshelf (stand).

## Constraints
- Only `Kit`, `Mats`, `Leaf`, `Plan`, `World` and helpers of the kitchen that are general. No image, sound or model files.
- True sizes in metres. +x east, +z south, floor y = 0. Things have thickness, bevels, gaps, seams, feet, handles, wear. Cloth hangs in folds.
- `Kit.solid` for every surface a cat can stand on, several boxes where there is room below, with `surf` and `gi`.
- Loose things are only listed with `Plan.loose_thing(kind, at, options)`, standing exactly on their surface, some near edges. Stations with `Plan.station`.
- Merge what does not move: at most about 12 mesh nodes per large piece, few materials. No loops over more than 20000 points.
- Typed GDScript with tabs, `class_name` with the prefix Office, no one-line blocks, comments say why.

## Done when
`bash tools/check.sh` shows no mistake in your files (if Godot cannot run in your sandbox, say so and check types by reading). No node stands in a door way or inside another one: compute the boxes and check them.

## Reply
Changed files, what you ran, list of all pieces with their place and size, anything you were unsure about. Under 25 lines.
