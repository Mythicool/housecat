# Shapes of 37 loose things for the Godot 4.7.2 game Housecat

## Goal
Small household things that look real when a cat looks at them from 20 cm: right proportions, thickness, seams, caps, stitches, wear. They are built only by code with our mesh builder `Kit`. No image, model or font files.

## Read first
- `game/src/gen/kit.gd`: header example and the public functions (`box slab cylinder sphere lathe tube rod extrude pillow sheet`).
- `game/src/gen/mats.gd`: names of the materials in `LIST`.
- `game/tests/kitchen_stand_ins.gd` and `game/tests/living_stand_ins.gd`: how kinds of this size are built (these kinds exist already, do not build them again).
- `shots/kinds.txt`: every kind with the options and sizes that the rooms pass (size is a Vector3 x, y, z in metres, or one number).

## Files you write (nothing else)
- `game/src/props/shapes_wear.gd`, `class_name PropShapesWear`: button clothes_peg glove hat scarf shoe hand_towel comb hairbrush hand_cream lip_balm nail_polish perfume soap shampoo toothbrush toothbrush_cup rubber_duck cotton_jar paper_roll umbrella
- `game/src/props/shapes_desk.gd`, `class_name PropShapesDesk`: binder box storage_box parcel light_bulb_box tape sticky_notes calculator stapler pen_cup scissors_case tin_can coin bell detergent_bottle spray_bottle brush

Each file: `extends RefCounted` and one function
`static func build(k: Kit, kind: StringName, o: Dictionary) -> bool` with a `match kind:`. It returns false for unknown kinds. One private static function per kind that needs more than about six lines.

## Rules
- Origin: middle of the underside. The thing stands on y = 0 as it lies in the room, its front looks to -z. Never set `k.frame`.
- Use `o.get("size", default)`: when it is a Vector3 the finished thing fills that box within 3 mm, whatever the values are. Real default sizes when it is missing.
- Use `o.get("color", default)` for the main colour: `Mats.of("plastic", color)`.
- At most 3 materials per kind (each material is one draw call), at most about 2500 triangles, for tiny ones (button, coin, peg) at most 300. Use `k.tint` for more colours inside one material and set it back to `Color.WHITE`.
- Details that tell the story: four holes in a button (dark dots), the spring of a peg, ribs at the cuff of a glove and hat, laces and sole of a shoe, a folded towel with a hem and visible layers, teeth of the comb, bristles in tufts, pump head and cap of bottles, layers and cardboard core of a toilet paper roll with one loose sheet, packing tape and a shipping label on the parcel, keys and display of the calculator, 5 to 7 pens in the cup, a folded umbrella with a strap and a wooden handle.
- Hollow things that can break (toothbrush_cup, cotton_jar, perfume, pen_cup) get a real wall: go up outside and down inside in one `lathe` profile.
- Typed GDScript with tabs, comments say why, no clever one-line blocks, at most 420 lines per file.

## Done when
`bash tools/check.sh` shows no mistake in your two files. If Godot cannot run in your sandbox, say so and check all types and argument orders by reading `kit.gd`.

## Reply
Changed files, what you ran, the kinds with their default sizes, anything you were unsure about. Under 20 lines.
