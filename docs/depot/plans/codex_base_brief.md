# Technical audit for a third place in Housecat: "The Depot"

**Goal:** answer the questions below from the real code, so that a lead can fix the contracts for several builders. You only read.
**Read first:** `docs/depot/IDEA.md`, `docs/under/CONTRACTS.md`, `game/src/under/{start,boot,under,away,things,travel,way_in,way_out,air,close}.gd`, `game/src/under/vinyl/{platter,dancer}.gd`, `game/src/cat/{cat,cat_ground,cat_stunt,cat_float}.gd`, `game/src/goat/porch/snow_ball.gd`, `game/src/main.gd`, `game/src/sim/sim.gd`, `game/src/sim/save.gd`.
**Constraints:** no existing file may change (others work in this folder now). New code goes to `game/src/depot/` and starts from `res://depot.tscn`, whose script should extend `res://src/under/start.gd`, so that one program holds the house, the Under and the Depot. Godot 4.7.2, Jolt, GDScript, no `class_name` in new files. Weak processor (4 cores of 2011).

**Questions.** For each: a decision first, then the reason with `path:line`.
A. **Free space.** The Under owns x 14.5..58, y -0.5..29, z -30..30, and `Cat._stay_safe` carries the cat home beyond 60 m. Is the west side x -58..-14.5 free of bodies, areas and meshes that stay awake (garden, trees, porch, snow field, backdrop)? Or should the Depot use the same box as the Under, because both never wake together? Give exact numbers for `LAND` and `BOX`.
B. **Reuse.** For every file of the base of the Under: preload as it is, extend, or copy and adapt? Which constants tie it to the Under (`DOOR`, `BOX`, `ROOM`, `HALL` ..)?
C. **Both in one program.** What collides: keepers of the saved life, `Away.name_the_runs`, `Bus.spells_end` reasons, the building of both places at the same time in the background, `things.gd` and `Props.all`, `Cfg`, sound buses, environment and camera values? How does each stay asleep while the other is awake?
D. **Belts.** How do the cat and loose `Prop` bodies ride on moving ground here: `constant_linear_velocity`, `AnimatableBody3D`, or what `dancer.gd` does? What carries them exactly, what slips, what does each cost per body? Give a recipe for a straight belt of 0.4 to 3 m/s, a roller lane, and a slope.
E. **The cat in and under a box.** Which mode and hooks (ride, driver, locked, Nest, look) for: sitting in an open box that rides on a belt; a box put over the cat, which then walks on with it; a clear tube that carries the cat 40 m? What does the camera do in a closed box (`camera_only`, guide)?
F. **Lives.** What a keeper must offer, and how a third program can take over a life from the folder `Housecat The Under`, or else from `Housecat`, on its first start.
G. **The ten largest risks** of this plan, each with the cheapest way round it.

**Reply:** at most 230 lines of Markdown, headings A to G, exact signatures, no general advice.
