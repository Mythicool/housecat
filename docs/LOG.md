# Diary (newest first)

## 2026-12-23, T01 house, materials, light, garden
- Built: `Kit`, `Mats` (44 materials), `TexBaker`, the empty house from `Plan`, doors that the cat pushes open, lamps with hours, sky, snowy garden, dust in the sun. Example with collision, `gi` and lamp: top of `kit.gd`, more in `tests/t_still.gd`.
- Decision: own bounce light (`bounce.gd`, 6000 light probes) instead of VoxelGI (dark lines in corners, no light from the sky) and SDFGI (lags and jumps, needs every mesh). Every room has its own grid, so no light leaks through walls. It sees only the `gi` boxes.
- Decision: the exposure follows the light of the room, not the picture. A dark cat close to the camera does not make the room white.
- Decision: textures are drawn again at every start (about 1 s in the background). Only the translated shaders are kept in `user://cache/tex`.
- Decision: doors move with their own hinge code, not with physics joints. Kitchen floor is checkered stone, utility room square tile, bath hexagon tile. The kitchen and bath windows are wider than in the first plan.
- New global shader values in `project.godot`: `gi_*` and `sky_up sky_side sky_down`. Changed rooms in `Plan` need the same numbers in `bounce.gd` and `gi_core.gdshaderinc` (`t_house` compares them).
- Speed at 2560 x 1440, quality 2, nine views measured twice: 4.5 to 6.0 ms, plus 0.3 to 0.7 ms for the bounce light. Boot steps of gen and house: 4.5 s with empty caches, 2.1 to 2.8 s later.
- Tests: `t_house` 45 ok, `t_kit` 20 ok, `t_shots`, `t_still`, `t_mats --means=1` (average colours), `t_cost` (what each part of the picture costs).
- Not done: the two Gemini reviews of the brief. `kit.gd` has 740 lines and could be split.

## 2026-12-22, main session
Skeleton: message bus, shared references, clock, settings, controls, boot by modules with measured progress, test bench, tools. Four look pictures were made first, but the user wants no visual assets in the project at all, so they were removed and the look is described in words in `docs/DESIGN.md`.
