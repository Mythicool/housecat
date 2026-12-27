# Cheat sheet for builders of "The Depot" in Housecat

**Goal:** a reference that saves eight builders from reading the old code. They write interactive machines and toys for a cat in new files below `game/src/depot/`. You only read, your answer is the document.
**Read:** the header comments and public functions of `game/src/gen/{kit,mats,sdf_mesher}.gd`, `game/src/props/{prop,props,prop_kinds,interact,uses}.gd`, `game/src/cat/{cat,cat_stunt,cat_float,cat_camera,cat_acts,cat_finder,cat_mouth,cat_paw,cat_motion}.gd`, `game/src/core/{world,bus,controls}.gd`, `game/src/audio/{sfx,names,voice}.gd`, `game/src/goat/tricks/{tricks,run,slow}.gd`, `game/src/goat/gadgets/{label,bubble_wrap}.gd`, `game/src/under/{giant,close,air}.gd`, `game/src/under/sound/` and `game/src/under/parts/sound.gd` (how a new place adds its own sounds from outside), `game/tests/{bench,under_bench}.gd`, and the parts STATE of `docs/under/briefs/*.md` and `docs/under/LOG.md` for traps.
**The document has these parts**, each with exact signatures from the code and one example of 3 to 8 lines that would run:
1. `Kit` and `Mats`: parts of the builder, all names that `Mats.of` knows with four words each, how to pass an own `ShaderMaterial`, how to merge many things into one mesh.
2. Loose things: `Props.make`, the kinds with weight and size, own shapes as a `Prop`, `shove`, `touch`, `by_cat`, `claim`, signals, sleep and freeze, how to know that the cat caused something.
3. Things to use: a whole small `Interact` with `can begin tick end`, `Nest`, climbable, scratch, `surf`, `bounce`, `warm`.
4. The cat: launch, flop, ride, get_off, float_on, driver, locked, pace_by, look, attention, teleport, `light_bones`, what `Cat.Mode` values exist, how to hear a swat, a push, a rub, a meow, a landing, zoomies.
5. Camera: kick, guide, snap, limits for a low eye.
6. News: the `Bus` signals that matter for toys, `Bus.trick`, `Bus.moment`, `World.noise`, `Bus.thought`, `Bus.human_said`.
7. Sound: play, loop, tune, stop, impact, own sounds from outside, `Voice.say` for a machine voice.
8. Many moving things for little: MultiMesh, custom data, `AnimatableBody3D`, what must not be done in `_physics_process`, `MoverLamps`, shadows.
9. Tests: `Bench` functions with signatures, blind tests, what hangs without a window.
10. Traps: at least twenty, one line each, with `path:line` or the brief that tells it.

**Reply:** only the Markdown document, at most 380 lines. Never invent a name: every function must exist in the code.
