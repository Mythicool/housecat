# Furnish one room of the Godot 4.7.2 game Housecat: utility

## Goal
A lived-in room that looks like a photograph from 30 cm height (the player is a cat), built only by code with our mesh builder. As rich and careful as the finished kitchen.

## Read first
`game/src/gen/kit.gd` (header with a complete example, then the public functions), the header and the list of names in `game/src/gen/mats.gd`, `docs/briefs/T05.md` (section "Rules for furniture"), `game/src/house/furniture/leaf.gd`, `game/src/house/plan.gd`, and as the model for quality and structure `game/src/house/rooms/kitchen.gd` with `kitchen_places.gd`, `kitchen_cabinets.gd`, `kitchen_parts.gd`, `kitchen_life.gd`.

## Files you may write
`game/src/house/rooms/utility.gd` (with `static func steps() -> Array`, "at" between 330 and 380, like the kitchen) and `game/src/house/furniture/utility_*.gd` (at most 450 lines each). Nothing else.

## The room
UTILITY ROOM: x -1.6..0.4, z -5..-2.4. Doors: west wall z -4.3..-3.45 and south wall x -1.1..-0.25, both leaves swing into the room (keep x -1.6..-0.7, z -4.4..-3.4 and x -1.2..-0.15, z -3.3..-2.4 free). No window.
Build: washing machine and dryer side by side under a wooden worktop at the north wall, x -0.95..0.35, round glass doors as `Leaf`, drum with holes inside, dials, a running light (group `washer` on the machine node); wall shelf above with detergent, boxes, jars; the litter tray 0.45 x 0.35 with real grains as a small height field and a scoop (group `litter`) at the east wall near z -3.6; a wicker basket with fresh warm laundry (group `warm_basket`, the cat fits in, hollow collision) on the worktop; dock for a robot vacuum on the floor at the east wall near z -2.9 (group `vacuum_dock`, without the robot); broom, mop with bucket, dust pan on hooks; ironing board folded at the wall; a sack of cat food; pipes and a small boiler; clothes line with socks and shirts under the ceiling; a bulb lamp exists already.
Loose things: detergent bottle, clothes pegs, sponge, spray bottle, light bulb box, jar with buttons, single socks, brush, small flower pot, tin cans.
Stations: washer (stand), litter (stand), broom (stand).

## Constraints
- Only `Kit`, `Mats`, `Leaf`, `Plan`, `World` and helpers of the kitchen that are general. No image, sound or model files.
- True sizes in metres. +x east, +z south, floor y = 0. Things have thickness, bevels, gaps, seams, feet, handles, wear. Cloth hangs in folds.
- `Kit.solid` for every surface a cat can stand on, several boxes where there is room below, with `surf` and `gi`.
- Loose things are only listed with `Plan.loose_thing(kind, at, options)`, standing exactly on their surface, some near edges. Stations with `Plan.station`.
- Merge what does not move: at most about 12 mesh nodes per large piece, few materials. No loops over more than 20000 points.
- Typed GDScript with tabs, `class_name` with the prefix Utility, no one-line blocks, comments say why.

## Done when
`bash tools/check.sh` shows no mistake in your files (if Godot cannot run in your sandbox, say so and check types by reading). No node stands in a door way or inside another one: compute the boxes and check them.

## Reply
Changed files, what you ran, list of all pieces with their place and size, anything you were unsure about. Under 25 lines.
