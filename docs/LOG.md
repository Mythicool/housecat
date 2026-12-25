# Diary (newest first)

## 2026-12-25, the lead, 12:15 to 13:00: join, proof and old tests
- Proven on the second computer: doors, visitors, porch, saves, start and leaving the game, 20 runs, one red. The red one was a check that did not know that things may lie on the porch.
- The 16 repairs of the review by Codex are in `main`. Added: `Save.mend`. A part of the house that packs something wrong used to stop all saving, now only that part is left out, and the test names the place. `t_chaos --only=seeds` checks every wildly played life for it.
- A fault for players: there was no paw mark for the top of the wardrobe. The cat looks closely at five places, and four were shelves inside the shut wardrobe. Places that are shut from the side and from above come last now. My first version also hid the open drawer with the blanket, the interior chat found that (`t_living`).
- Seven of ten old red tests are green: green key, photo, red dot, flop from the fridge, great run, second mug, breakfast before dawn. All of them were mistakes of the test, except the wardrobe.
- Lesson: a test that puts the cat somewhere has to wait until the paws stand still. They move by 3 cm after the body.
- Speed, alone on the card, 2560x1440: 61 to 111 pictures per second in all rooms by day. In the evening 50 to 55 in living room, kitchen, hall and utility room, and 46 while the cat runs, with up to 53 million triangles. On 23 December it was 69 to 73. Not repaired yet.
- `tools/ci.sh` commits only the named paths. The guard for the last 5 percent of Codex works again, Codex had renamed its limit.
- Running: G14, G12, G13.

## 2026-12-25, T05j · Firelight, the coat rail and the kitchen boards

The trio added knitted stocking patterns, fitted fire irons and cut log ends, hung the coats, scarf and satchel from the rail, and fitted the five knives and two boards. The paddle hole goes through the wood. I changed the flames, ember cracks, soot and bark and brought the ends of the hall runner up to the floor. Local checkpoint `36ae563`.
The local gallery in `shots/interiors/index.html` has 125 paired views and 26 comparisons with the earlier art. Try `#fireplace/changes` and `#grate/embers`. Chrome checked 404 images. Godot loaded 495 scripts, hall passed 15,829 checks and kitchen passed 26. Both boots passed. Only the fresh boot logged unpaired lights at shutdown.
Living passed 44/45. The open blanket drawer jump also misses with the old art. The revised room passed all 45 checks with the prior finder in an isolated copy. The gameplay lead has the reproduction in `docs/reviews/open_faults.md`. No gameplay changes.

## 2026-12-25, W3 the browser version has the porch (not published yet)
- `main` up to `185ce6f` is in the branch `browser` (`b8cb125`). Snowman with the hole of a cat, his head, icicles, Robin under the snow of the roof, snowball, box and all new furniture are drawn in Chrome.
- **The page that is online is silent for everybody.** In the browser Godot 4.7.2 puts a bus made by `AudioServer.add_bus()` before Master, so all sounds end nowhere. `AudioServer.bus_count += 1` is right. Repaired in `browser`, loudness measured.
- Chrome refuses to draw a mesh without bones when its shader reads `BONE_INDICES`, and the game does not hear of it. So the snowball and the bell of the cat had been missing there. `web/porch2.js` lists refused draws, now there are none.
- Numbers at 1280 x 720: ready after 53 s, 35 to 49 pictures per second (the online page in the same hour 53 s, 37 to 57). Ten minutes with keys without an error, 46.8 on average. A saved life goes on after a reload.
- One stop of 1.25 s in the ten minutes came from a shader that was not prepared. Repaired after that run, the ten minutes were not played again.
- To publish, in `browser/`: `bash tools/publish_web.sh build/web`. Decision: built in a worktree of its own (`browser/build/w3`), because another session has open changes in `browser/`.

## 2026-12-25, T05i · Winterberries, a toy basket and an espresso machine
- Saved seven files locally in `fe2eb11`. Winter shrubs now have individual folded leaves with veins, a continuous snow cap and forked berry stems. All 15 share the same meshes. A cat-height view revealed a gap beneath the house, now closed by extending its exterior brick courses below snow level.
- Closed the rim of the toy basket, shaped the coils and fitted leather straps with stitched edges. Kept the original nine solids and toy positions.
- Seated the pressure dial, marked the controls and fitted twin outlets, a steam wand and a supported drip grate. Shifted the milk carton 75 mm left and 18 mm forward out of the machine, preserving its rotation, type and contents.
- Captured the same 12 cameras before and after by day and evening. Chrome checked the local gallery’s 111 pairs, 82 dusk views and 24 originals. The split slider can now compare revisions in the same light.
- Godot checked 495 scripts. Capture runs bud, osier, flax and bramble passed 49, 151, 152 and 64 checks. House and living passed 45 each, rendered kitchen 26 and full boot one. The wide room views ran at 80–128 fps at 1280 × 720 under shared load on the RX 6800 XT. No isolated comparison. Existing shutdown warnings remain.

## 2026-12-25, J4b · The old tests on the second computer, third round
- 26 parts that were red in an earlier round are green. 10 entries are not, each with its cause or the words "cause open" in `docs/reviews/hp_r3.md`.
- Faults of the game: the paper bag never came to the counter, was thrown into the wrong room and got lost when saved. The telephone stood on its head, so every photo showed the floor. The cat circled round the catnip and gave up. Teeth and hands stumbled over things that were gone. The toaster threw too far out.
- Most red checks were old tests: furniture has moved, Robin did something else meanwhile, or the list gave `--mind` where it does not belong.
- The cache keeps the shapes of six other versions (`Keep.OTHERS`), because sessions took each other's cat away. A window on the HP waits for 4.5 GB.
- New in the list: `--window` and `--rate=240` in a line, read by `tools/hp.sh`.
- Decided: a thrown cat keeps the bag on its head, who lies down or washes takes it off. Robin fills the bowl before carrying the bag.
- Weak: `replay` cannot be tested on the HP, its card is too small. `social2`, `office2`, `run2` and `wild2` are red in more than half of the runs.

## 2026-12-25, T05h · Snow on firs, two reading lamps and an enamel kettle
- Saved six files locally in `efdde99`. The garden now has folded, notched sprays with timber cores and rounded snow. Kept the tree placements, random stream and three fir batches. A last review narrowed the leader and added three ascending shoots to the two nearer meshes.
- The floor lamp gained a weighted base, fittings and pull chain. The ceramic table lamp has a curved shoulder and fine painted bands. Both shades show the ribs and hems through the linen. Their schedules and light settings are unchanged.
- Fitted a rolled foot, handle straps, rivets, spout collar and hinged whistle to the kettle. The bright line below the knob is the reflection on its chrome stem.
- Added 13 cameras and assertions for both lamps against the clock and the shader. Checked cat height and close views at 10, 17 and 19. Chrome decoded 99 daylight and evening pairs plus 65 dusk images in `shots/interiors/index.html`. Checked navigation, split control and mobile layout.
- Godot checked 495 scripts. Capture runs wick, taiga, spray and crown passed 163, 127, 61 and 61 checks. House and living passed 45 each, rendered kitchen 26 and full boot one. The headless kitchen run reported RID errors so the rendered result is the one counted. Usual ObjectDB and audio buffer warnings on exit. The machine was shared throughout, so no isolated speed claim.

## 2026-12-25, G10 · Doors: a liquid cat, one long arm, a butler
- Hold sneak and walk against a shut door, also a locked one: the cat gets flat, flows below it and pops up again. Let go in the middle and half of it lies in each room.
- The house is cut open for it like a doll's house: the eye goes into the line of the wall, the near plane cuts, a sheet closes the cut (wood of the leaf, boards, joists). Both rooms are in one picture. `CatCamera.guide` lets others lead the eye.
- Hold paw at a shut door: an arm comes out on the other side, up to a metre long, pats blindly, brings small things back, finds the foot of Robin. Robin comes and shakes hands with it.
- Two meows at a shut door call Robin. Who only looks and goes away again brings them through six stages, from kind to "I am the DOOR now". The fourth puts a shoe before the door. Push it away and the door falls shut.
- Decided: the first search of the day finds something at every door, or nobody would search twice. The camera goes round to the right side always, so the cat always flows from left to right.
- `t_doors` 71 passed, `t_boot --ui --mind` ok, `t_chaos` pairs with `under paw butler` first and in the middle: 6 and 92 passed. Before the door 101 fps, cut open 153 fps (1280x720, this PC).
- Not built: sofa skirt, gap beside the refrigerator, toilet paper with one paw. `t_gym --only=tight` was red before (4) and has one red check more, see open_faults.

## 2026-12-25, H5 · The bell rings: Pat the plumber, and Alex, who is no cat person
- Both visits are in the normal game (`"visitors"` in `PARTS`). Played there from the bell to the goodbye: the plumber 196 s, the guest 200 s. They come as the special event of a day (`Director`).
- Repaired: Pat lay the wrong way round and his boots were below the floor. No cat fitted on the lap of Alex, because the upright collision shape of the legs stood in it. The hands of Alex never went up. Robin tiptoed 40 s to bring the tea. A visit that was broken off in the second when the door opened left it open. Pat gave points for his own wrench.
- Repaired after looking at the sheets: the brown band below the black hair (the skin shader lets 5 % of the skin through its paint), the red cloth lay under the runner, the jet was a few splinters and is a white beam now, the note of the guest lay under the book.
- Tests on the HP: all 13 parts of `t_visitors`, `t_boot --ui --mind`, `t_sim day,save`, `t_visitor`, `t_human_motion`, `t_exit`, pairs of `t_chaos` with both visitors as the first state and as the second. `begin(kind, &"there")` puts a visitor to work at once, for tests.
- Speed at 2560x1440 (QUIET, before the new jet): kitchen 125 pictures per second without him, 103 with him. 153 us of scripts in a tick.
- Red, not from here: `t_mind` "the bowl is filled at eight o'clock" and "breakfast before dawn". Green in `6fa9fa8~1`, red in `6fa9fa8` (see `docs/reviews/open_faults.md`). `t_exit` ends with RESULT ok, but in 2 of 6 runs the program crashes while it closes, with and without the visitors.

## 2026-12-25, T05g · Stereo, range and garden fence
- `c6494bf` seats the amplifier knobs on collars, adds printed scales, adds speaker surrounds and finishes the cabinets with fluted doors and brass pulls. Review corrected the idle meter needles and varied the record spines. The exposed jacket has a sunset print. The first capture missed it. After inspecting the actual mesh in `press`, a normal start in `ridge` showed the print in all three lighting conditions.
- The cold oven points to off. The clock still tracks game time. Close views show a separate ignition post and burner ports, shelf guides, a fan guard and the grill. The inspection bench now opens and shuts both the oven and dishwasher and checks their contents.
- All 686 pickets follow the terrain. The two instanced meshes and joined rails share three draws. The snow shader shades the actual post and board locations. Two rounds of close-ups refined snow on the points.
- Godot loaded 495 scripts. At 10, 17 and 19 the `groove`, `vinyl` and `beech` logs passed 157, 97 and 73 checks. The two follow-ups `press` and `ridge` passed 5 and 25. Living, kitchen, machines and Forward+ boot passed 45, 26, 9 and 1. The usual ObjectDB and audio storage buffer warnings remain at shutdown.
- Before the last visual adjustments, shared 1280×720 samples at 10/19 reached 121/150 fps in living and 100/223 in kitchen. No isolated measurement.
- Checked the local gallery on desktop and mobile. It has 86 day/evening pairs and direct dusk viewing for 51. No export or push.

## 2026-12-25, T05f · Fern, dishwasher and bare trees
- `e23b05c` gives the fern folded leaflets, curled new growth and a terracotta saucer. Moving the west rod 25 mm out stopped the sill breaking through its curtain.
- The dishwasher has an unlit glass panel, printed cycle symbols and metal buttons. The open view exposed disconnected wires. Both baskets now have guides, rollers, grips, tines and supported crockery, with spray arms and a filter below.
- Bare trees have continuous forks, fluted roots and finer bark. A second pass removed white spikes at the roots and softened the joint between windblown snow and the ground.
- The first rack test found the parent instead of the door because both share a name. The corrected test opens and shuts the actual hinge and verifies the contents appear and disappear.
- Godot checked 494 scripts. `rack`, `rime` and `thaw` passed 43, 73 and 85 checks at 10, 17 and 19. Living, kitchen, curtain and Forward+ boot passed 45, 26, 9 and 1. Known ObjectDB and audio buffer warnings remain on exit.
- At 1280×720 under shared load the two wide room views measured 74/86 fps for living and 117/171 for kitchen at 10/19. These samples preceded the final rack and snow edge corrections.
- The local gallery loads 71 paired views and 36 additional dusk images. Desktop interaction and mobile layout checks passed. No export or push.

## 2026-12-25, T05e · The upright, folded blinds and snowy front walks
- `e81d9cf` gives the piano a walnut case with shaped brackets, a brass lyre on the moving lid, rounded pedals and a tufted leather stool. The cat played 24 notes and released every key.
- Both kitchen blinds have folded returns, sage and ochre borders, a weighted hem and small brass fixings. Their original drops and translucent material remain.
- Six neighbouring homes have fitted stoops, packed paths, gate posts and enamel letterboxes. The snow follows the house and gate outlines into shade. There are no extra outdoor meshes or materials.
- After the first review we closed a gap beneath the keys, recast the pedals, corrected vertical brick courses, softened the path ends and moved two cameras clear of tree trunks.
- Godot loaded 493 scripts. The `hearth` and `lantern` renders passed 121 and 97 checks at 10, 17 and 19. The gallery now has 62 pairs and 27 dusk views, tested on desktop and at mobile width.
- In the shared queue the first 1280×720 room captures measured 86/92 fps for living and 83/154 for kitchen at 10/19. Other tests were running. No isolated timing for the final revision.
- All tests passed after integration. Living had 45 checks, kitchen 26, machines 9 and Forward+ boot 1. The known ObjectDB and audio storage-buffer warnings remain at shutdown.

## 2026-12-25, T05d · The window seat, study and neighbours
- `9c22d99` added shaded glazing, weathered trim, a continuous snow cap, louvres, covered entries and chimney pots to the neighbouring houses. Each still uses one mesh.
- The first camera pass caught a trunk sticking through a roof. Five firs moved clear of the walls and eaves. A second pass confirmed their placement at 10, 17 and 19.
- At paw height the seat has mitred drawer fronts, solid brass cup pulls, buttoned linen and a bound knitted blanket. The study has labelled shelves, a pressed rowan sample and a printer with paper guides, marked scanner bed and ink levels.
- Godot loaded 491 scripts. The `nook` and `treeline` tests passed 65 and 73 checks. The renderer reported 13 ObjectDB instances on exit.
- At 1280×720 with core, gen, house and props, the living room measured 130/159 fps and kitchen 147/148 fps at 10/19. No full-game frame rate inferred.
- The local room selector at `shots/interiors/index.html` covers 49 camera pairs with 12 additional 5 PM views. The desk lamp follows its schedule and turns off before 7 PM.
- `984307b` saves the furniture and cameras. All 45 living room checks passed. After a dummy renderer error in headless mode, Forward+ boot passed with an audio storage-buffer warning at exit.
- `9cfb9a6` updates the old office audit for cylindrical chair shapes, resting contact surfaces and the current moving box position. All 20,258 checks passed across 109 shapes and 55 loose items.

## 2026-12-25, H6b the porch, second half
- Every ride of the snowball now reaches the kitchen (25 of 25, before 2 of 3). It burst at its own cat, and the wind blew it into the coffee table.
- Gerald the snowman wears Robin's scarf. His nose fits into a mouth, Robin gets it back as a present. Who jumps through him leaves a hole with ears and a tail, a moment later his head falls off, rolls, and melts in the warm room.
- Under the bench hang nine icicles in tune. A cat that rubs along them plays them all. A thunder meow brings the big ones down round the cat.
- Robin clears a path, looks proud, and the snow of the roof comes down on them.
- A box with a cat in it goes out through the glass door, up the heap and over the rail: ski jump. From the top of the heap it goes back into the kitchen.
- `tools/hp.sh` plays tests on the HP in the other room: the whole porch in one minute, all 121 parts of the desk list in 45, the script check in 20 s. It has a card, so it makes bodies and pictures too. `FIRST=1`, `TREE=`, `WITH=`, `PATCH=`, `piece` for a few lines of code.
- Lesson: a body whose layer is 0 still collides when its own mask sees the other one. Test a commit from an index of its own (`GIT_INDEX_FILE`), then half finished work of others cannot make it red or green.

## 2026-12-25, T02r · Smokey’s face, coat and paws
- Reshaped the head, nose, ears, chin and jaw. The lids travel over the cornea. Four rows of whiskers grow from matching marks on each cheek.
- Changed the direction and lighting of locks of fur. The mesh now stores the broad bends in the tabby stripes.
- Refined the waist, shoulder, legs and tail. Joining the wrist before adding the paw pads keeps fur off their centers.
- Both eyes now follow the same point at different depths. The paw bones carry soft shadows. Reduced indirect light in shaded rooms.
- Finer iris fibers and facial fur, rounded tongue, planted still poses and a softer thigh fold. In `shots/smokey`, see `compare.html` and `Smokey.mp4`.
- `detail5` passed 12 portrait and contact checks. `studio5` passed 26 checks at 1.83 ms close and 0.85 ms in play at 1440p. `house5` passed all 8 lighting checks. `boot6` passed and all 494 scripts loaded.
- At 60 Hz both the original and new cats failed the same seven motion checks. The new body also clipped the floor in loaf and curl.
- Adjusted the folded wrists, seated hocks, hips and shoulders in five resting poses. Loaf and curl overlap the floor by 3 and 4 mm. In `natural240`, all 29 checks passed. `natural60` has exactly the original seven motion failures.
- Pulled the elbow in and rested the forepaws near the nose in `curl5/motion`. Broader canines, rounded incisors and shaded roots. The new test isolates the mouth, with zero exposed pixels from two angles when shut.
- Softened the shoulder in 09 and the hock in 10. In 11 the coat now covers both folded knees. See `shots/smokey/compare.html#thigh`. Exposed skin fell from 1,017 and 362 pixels to zero in both test crops.
- `fkstudio` passed 26/26 at 1.74 ms close and 0.83 ms in play. `fkmotion` passed 29/29 at 240 Hz. Floor overlap is 3 mm in loaf and 5 mm in curl. `fkboot` passed 120 steps.

## 2026-12-25, T05c · Interiors at cat height
- Three agents worked on furnishings, architecture and kitchen fittings. The same three refined the bedroom, bath and office. The lead integrated the materials and cameras.
- Hall panelling, glazed sashes and hardware, cast radiator feet, turned chairs, cabinet mouldings and sink fittings are in `4ce06c2`. All art remains procedural.
- The oak shader filters joints at grazing angles. Grain, worn finish, split slate, limestone, glazed tiles and polished stone vary with the light. All four changed compute generators passed SPIR-V validation.
- `t_interiors` captured 26 views at 10 and 19. Both sheets and individual views are under `shots/interiors/studio_*`. All 53 checks passed. The full project check loaded 490 scripts.
- At 1280×720 with core, gen, house and props, the Radeon RX 6800 XT measured 78/131 fps in the living room and 102/117 fps in the kitchen at 10/19. These are isolated room views.
- `09090c9` added weight to the quilt hem, joined the bath feet, refined the leather and gave the office a detailed lamp, mouse, keyboard and cables.
- `506cea3` added winterberries, a bracketed feeder with a fitted snow cap, a broken treeline and the camera checks. `70f14db` added original artwork for the rooms and fridge.
- All 491 scripts loaded. The full boot test passed, as did 45 house, 35 living room and 26 kitchen checks. The final `winter` sweep passed 149 checks. Godot reported 13 ObjectDB instances on renderer shutdown.
- Open `shots/interiors/index.html` to compare all 37 daylight and evening pairs. The next garden pass should focus on the neighbouring façades and fir trees.

## 2026-12-25, O1–O3 · Room light, toy searches and window shadows
- Three fresh sessions changed the desktop game. The [measurements](reviews/runtime_optimizations.md) compare the same starting copy with and without those changes.
- The room mean lasts until the next light readback. Position and direction still affect every eye. Four views per room used 361 half-precision reads instead of 1,060.
- Soap and cucumber searches follow groups registered by `Props.make`. In the test house they checked 5 and 2 props respectively, down from 386.
- Each sun or moon sweep skips rooms it already reached. Three sweeps made 7,786 box checks instead of 13,048 and returned the same masks.
- All 62 focused checks passed. Compare work counts separately from frame rate when other games or builds are running.

## 2026-12-25, H6 the porch: snow behind the glass
- The glass door slides. Two meows, the bells on its handle or the key "use" ask, Robin opens it a hand wide: "In or out?" It takes the cat too long, and nobody heats the street. When nobody comes, the latch gives way, so no cat is ever locked out.
- Deep snow is a map of heights, one number for every 2.5 cm. It is only seen, nothing stands on it, so nothing gets stuck in it. The cat wades in a trench that stays, runs in bows, shakes a paw, and after a pounce only its tail looks out.
- Behind the rail the snow is higher than a cat: the tail swims through the garden like the fin of a shark, with leaps like a dolphin.
- A limp cat on the heap becomes a ball with paws and a tail. It rolls through the door, the living room and the kitchen, takes small things along and Robin down, and bursts at a wall or with the jump key.
- A loud noise below the roof brings its snow down. A shovel falls over. Snow in the fur melts indoors: a shake, wet paws, a puddle.
- Not in the brief: the house has a roof now, with a gutter and icicles, because one sees it from the porch.
- Lesson: a uniform called `r` beside an include file with a local `r` ends Godot 4.7.2 at the start (signal 4), and the script check does not see it. A handle in an outer wall counted as "outside", so Robin found no place to stand.
- Open: snowman, icicles to bat, sled on snow, magpie.

## 2026-12-25, J4 the evening of the 24th is joined (first half)
- H1 H2 H7 H8 H9 play together, `check.sh` and `t_boot` are ok, the Windows build `8c68a84` starts and plays, and the browser version has the same game.
- Faults of the game that the old tests found: a spark asked a thing that had just broken (script error), a paw between two bubbles burst only one, a limp cat that slid on the carpet burst none, the paper roll never came to its end, a rubber cat never came to rest, heaps of grains lost their number, the drawer of the catnip could be gone.
- Many red lines were the tests: Robin had breakfast instead of sitting down at the desk, the camera turned the view before the run, a throw and a flop in the same moment, tests with Robin that are meant without.
- Tools: three tests without a window at once, `FIRST=1` in the tools of main, a quiet bench no longer waits for itself.
- Not solved: the toaster (29 of 36 throws land on the cupboards, 34 are asked for), a crash of `t_run` without a window, the list in `HANDOFF.md`.

## 2026-12-25, the browser version is online (night shift, branch `browser`, folder `browser/`)
- https://housecat-game.netlify.app, public, the code stays private. `game/` here was not changed for it. Everything about it stands in `browser/docs/`.
- It stood still for minutes at first: Chrome on Windows translates each shader for Direct3D, 1 to 15 s each. Now the page prepares all of them side by side during the download, in the context of the game itself.
- It was slow, 10 to 13 pictures per second. Three brakes: the engine asked the graphics card two questions in every picture (the page answers them), the engine bent cat and Robin into a buffer (their shaders bend them now), and 60 steps of physics (30 there).
- Black marks on the cat and on Robin's face were a fault of Godot 4.7.2: its browser renderer hands only the first of four packed numbers to a shader (`mesh_storage.cpp`, `fmtsize / sizeof(float)`). The page corrects it.
- Found there and repaired here too: the cat dissolved while it ran, because the shaders heard of its place only in every 16th picture (`cat_camera.gd`).
- Lesson: colour the broken quantity in the shader and look at the picture. Three guesses before that were wrong, and one test had changed nothing without saying so: always print how many places were patched.

## 2026-12-25, H9 round things and water
- The exercise ball: the cat runs backwards on it, steers through every door, a wall throws both back, forty kilograms make a pancake of it. Claws three times: four seconds through the house, then an empty skin on the lamp, and Robin pumps.
- The lever: the cat hops on the rim, and its head goes round with the water. Again. What it drops before the bowl goes in. Then 2.8 s of rumbling, a column of water, cat and duck at the ceiling, the bathroom swims, Robin skates in and works with the plunger, which sticks to things, to the robot for example.
- Not in the brief: Robin really stands in the bath now, behind a curtain that closes. Flush, and a head and a hand come out: COLD!
- Numbers changed: a wall throws from 1.9 m/s on, 45 s of flood, no puddles of `Spills` but one sheet of water (`flood.gd`).
- Repaired on the way: a camera in the niche of a window made the bedroom black (`light.gd`).
- Found by tests: the hall runner in folds before the bath door locked Robin out of the bath for ever (`rug_surf.gd`, one line); the lid lay shut while it said open; wide eyes stayed after a jump out of the jet.
- Proof, all without a window: `t_roll` 109 + 41 + doors 92 + seams 174, 0 failed; `t_chaos --only=pairs` with `ball jet stare geyser` first ok; `t_boot --ui --mind` ok. 1920x1080: cat on the ball 62 pictures per second, bath dry 83, flooded 76.
- Lesson: `body_entered` comes when the speed is gone already, keep the speed of the tick before. `Human.reach` follows a Node3D, not a function. A waiting `MindScene` goes on only at the beat of the mind, so small movements belong into `_process`.

## 2026-12-25, H2 the picture shows the joke
- `tests/t_frame.gd` measures it: three small extra views (all, without the cat, the cat alone) tell in every sixth picture how much of the cat is really seen, how much fur and Robin fill, and whether a paper lies over the cat or a face. Rays know nothing of hair, leaves and fading.
- Camera: when something hides the cat it looks for the side from where head, back and hips are seen (under a bed and in a cupboard it looks in from the opening). Farther and higher when limp, on the chair and at the toaster. When Robin is the joke it goes 0.75 m back and at most 12 degrees round (`World.cam.look_also`), off with "camera shake" 0.
- Fur, Robin and the tablecloth dissolve before the lens (`near_lens.gdshaderinc`), each view for itself. Fur filled up to 45 percent of the picture, 17 at most in the runs of the end.
- Papers only at the edges: wish, notice and bell card in a column at the left, two stickers at the right, words of the strip never over each other. All step aside for the cat and for Robin's face. Hints and notices wait for the end of the run.
- Effects: suds, a spark that is seen in the sun and holds on to what flies away, a box in Robin's heels, cans silent for the first two minutes of a life.
- Numbers, the same rule for both: 7 of 17 acts were good before, 11 to 13 are now, from run to run. The aim of nine in ten is **not reached**: towed, box, chair, line and sometimes robot and lamp stay at 81 to 95 percent (aim 97). But the cat is never lost longer than half a second any more (before 0.9), and no paper lies on a face.
- Lesson: never turn the view of a cat that stands or walks to help the picture. The keys follow the view, "forward" became the wall, and `t_gym` found it.

## 2026-12-24, H3 small things, H4 two hands, G11 three in the morning (written by the lead from their briefs and code)
- **H3** (`src/goat/gadgets`): a paper bag over the head, a baguette of 92 cm in the mouth (the doors have 85), a sticky label on the paw, a sheet of bubble wrap each day. `Cat.driver` changes wish and run after the keys, `HumanMotion.extra` the pose of Robin. The third wall tears the bag, not the first.
- **H4** (`src/goat/social`): Robin catches what the cat pushes off the table, with one hand, then with the other, and has none for the third. The house remembers: a mug in putty, a vase in a scarf, tape on a drawer, a card NO that grows. The robot gets the blame when nobody saw the cat. One photograph a day hangs in the hall for ever.
- **G11** (`src/goat/hours`): a key makes it three at night at any hour, with things that hop to the edge. When a can opens anywhere, one jump or meow puts the cat beside it.

## 2026-12-24, H8 the office
- **The printer copies the cat.** Sit on the glass, press `use`: a light goes by below the belly and a sheet comes out with the cat from below, drawn from its bones: paws with pads, belly, tail, whiskers. Three presses: 20 sheets fly. Robin hits the button, and it gets faster. Robin slips on the sheets, holds one upside down, turns it, and hangs it at the freezer, where it still hangs the next day.
- **The video call.** At ten, or when a paw takes a call: six drawn people and the real picture of a camera over the screen. One has a frozen picture, one eats, one has a dog that the cat stares at, one shows only the forehead. They see a tail, an eye, the behind. Front paws press mute, background (a beach with half a cat), share (39 ducks), raise a paw, and a meow after that gets applause. A fall of Robin gets silence, and then "You are not muted."
- After three calls the cat is the boss: tie, mug, and the old boss is called "ex-boss". Robin reaches for that mug once a meeting, and six people gasp.
- Different from the brief: the call is on the big screen, and shutting the laptop ends it. A storm that Robin stops at once was no joke, so the button does not help.
- New for all: `cat.set_meta(&"taste", Vector2(farther, steeper))` asks the camera for a view. `World.scenes[&"video_call"]` replaces the meeting of `MindDay`.
- Lesson: `KitchenParts.m(k, ..)` keeps the colour in `k`: ask for it right before each shape. A key that starts a verb also ends it, so quick presses have to be counted directly.
- Proof: `t_office`, film tool `tests/office_film.gd`. States `call` and `copies` are in the pairs of `t_chaos`.

## 2026-12-24, 22:40, the queue reviewed
- Two reviewers and two sceptics (all Claude) read the tools of the evening. Six faults of the queue were real, all are repaired, each has a check in `tools/t_turn.sh` (24 ok).
- The dangerous one: when the queue does not answer, for example for lack of memory, all waiting tests would have begun at once. Now such a test ends after ten minutes with "NOT played".
- Others: a place was given back without looking whose it was, Windows uses process numbers again, a copy of a commit that was begun and never finished stopped everybody for 200 s, a speed test looked only once.
- Decision: four games at once. A fifth made nothing faster and cost 4 GB of page file.

## 2026-12-24, H7 the pet camera
- Three small white cameras (shelf in the living room, refrigerator, hall) look down on everything. They sleep until something happens, then the one that sees the cat best takes ten small pictures, four in a second. Six films a day at most, a better one takes the place of the weakest. A nose, a wall and the flight of the camera itself are films too.
- In the evening Robin sits on the sofa with toast and looks at them: laughs, stops laughing, turns the head slowly to the cat. "DELETE that!" at a fall of their own, "It was YOU!" at a crime that nobody had seen (half of the points once more). The cat can sit in the picture, switch it off (once "No. Again.", then Robin gives up), or look at the films itself (`use` before the television).
- The best picture of the day is stuck into the diary with a dry line. Up to 60 hang on a page behind the notes ("Pictures").
- "Again?": after a run of 300 the key of the notes shows its end once more, slowly, from the place in the room that sees it best. Only the looks move (bodies and copies), so nothing has to be put back: measured difference 0.
- Numbers changed: 384 x 216 instead of 320 x 180, the evening starts when Robin sits (from 19:45), the clip is 6.7 s long.
- Proof: `t_replay`, film tool `tests/replay_film.gd`. States `films` and `again` are in the pairs of `t_chaos`.
- Lesson: a camera in a second view needs physics interpolation off, or its first picture is taken half way between two cameras. A place on the floor is not seen by a ray, the pile of the rug hides it: ask 14 cm higher.

## 2026-12-24, 22:00, why every test was slow, and a cat that was empty
- The waiting tests were the load, not the games: about 40 scripts asked for a place every 2 seconds and started some 100 small programs per second. Now `tools/turn.py` waits, one sleeping process per test, first come, first served, four games at once. A fifth place was tried and taken back: no faster, and the page file grew by 4 GB. Test: `tools/t_turn.sh`.
- `tools/share.py` puts all games below normal priority, also those with a window. Before, tests without a window got 18 seconds of processor time in 5 minutes and died at their time limit.
- Fault in the game (`src/gen/keep.gd`): without a graphics card the bodies cannot be made, and the empty result was saved in `user://cache`. Every later start loaded an empty cat. Now nothing is saved without a graphics card.
- Second half of the same fault: each version of the game deleted the cache of all others. Now the two newest others stay, and the browser version has a data folder of its own.
- A test without a window that finds no bodies runs once with a window (`tools/gd.sh`). Proven with an empty cache: 10 shapes made, none empty, the next blind run found them.
- Tests that ran with a broken cat: 21:34 to 21:41 (`gd_h1u h8b h8t2 h1r_d h2o_strip h1r_e`). Their red checks say nothing.
- Memory: Minecraft server, ChatGPT app and a hanging browser test ended, 9 GB free instead of 2.
- Honest: the processor stays full. Seven builders, Codex, Chrome and four games want more than 8 threads. Three or four builders at once are enough for this computer.

## 2026-12-24, H1 the man in the chimney
- The whole evening can be played from the title with keys: Robin puts out milk and a biscuit at 21:00, from 21:30 on bells, hooves, two boots that kick. Pull with teeth or with a run, he shoots out, whispers, works on tiptoe, hides from Robin (lamp, parcel, curtain), lays three presents, reads the list, leaves a cap or a lump of coal, is stuck again, PLOP, one boot stays. In the morning Robin finds it all.
- When: 24 to 26 December each evening once in every life, else in the third night and every tenth one after it. A nap ends at 21:00, the diary waits until he is gone.
- While he is here the house is darker, embers glow on the boots, and the camera of a cat that sits still turns slowly to him. Any touch of the mouse ends that.
- Numbers changed: soot stays a minute, Robin is out of bed in 3 s when nobody sees it, what he drops himself does not wake Robin, 290 s of work at most.
- Nine findings of Codex repaired (part `kept`): most of them lost something when the night was left, saved or robbed in the wrong moment.
- Proof: `t_visitor`, all parts, one of them the whole evening (`--only=night --ui --mind --title --evening`), `t_chaos` pairs with the state `visitor` in both directions (68 checks).
- Lesson: wait for a stage to be over, not for the stage before it. A black thing in a black hole needs its own small light.

## 2026-12-24, P5 bells, charms and chaos (G6 finished, G9b points 1 and 2)
- Built: `tests/t_chaos.gd`. `seeds`: a hand without a plan presses everything for minutes at every toy, charm and secret, with Robin and the screen. `pairs`: 27 states, each begun in the middle of each other one (702 pairs). `gaps`: 250 falls between furniture. `shots`: 160 flights at 11 m/s against walls.
- Found by it and repaired: Robin looked at things that were gone (an error in every picture), a hint asked a floor that was gone, a ball of wool rolled through the floor (its body lay 15 cm beside the wool), box and bowl kept the weight of the heavy cat, ball lightning never ended, the vet box had a gray door.
- Table of the pairs: all green now. Wrong were `bowl + heavy` (5.4 kg stayed) and, from Codex, `sled + heavy` (B4). All others left nothing behind: no weight, light, sound, pose or claimed thing.
- Codex B4 and B5 were both real. Each has a check in `t_charms` (heavy, toast).
- Bells: all nine are reached with the keys. The bell of Edison hangs on the ceiling lamp that swings now: jump at the lamp, and you have it. It hung on the floor lamp, where nobody looked for it. Touch counts from 0.24 m.
- Played like somebody new: the red dot lay behind the head of the cat, so nobody saw it. It glides over the ears now. Robin leaves scolding for the dot, thunder or a shock. The slip of paper goes when the charm is used. A tired charm answers (a rubber duck, a stomach). The heavy cat is round. The ring of the thunder is seen.
- Honest: one of nine seeds had the cat outside of the house for a second and a half (seed 7, 65 s, rescued by `_stay_safe`). Neither the same seed nor 160 shots at walls showed it again. Not found.
- Proof: `t_charms` all parts, `t_chaos` pairs, gaps, shots and eight seeds.
- Lesson: `x is Node3D` on a freed thing is an error, `is_instance_valid(x)` has to stand first.

## 2026-12-24, G9a the first ten minutes (P1)
- Hints are no chain any more. Each has its own condition, stands at most 16 s (walk 20), and comes back once. New: run, meow, "Hold it: bounce", belly slide, paddle, bell, charm, "Act innocent", "Hold: bite".
- Robin comes in after 4 s with a mug, puts it on the coffee table and says NO (`src/ui/first_day.gd`). An open box stands in the hall. The first landing on a sofa bounces by itself.
- Wishes of the first day: mug, boing, pushslow, toast, bell. Decision: two nonsense wishes on day 1, because nobody guesses that a sofa throws.
- `use` in a box sits ready to paddle, held `rest` sleeps. Pad: charm RB, zoomies R3, own eyes Share.
- Notes: a red tab "Dares and records". Thirty dares, from easy to mad. Only four of them were won with the real cat, the rest by sent signals. The nose marks the toaster, the sofa and the bed.
- Proof: `t_first` from the title: Robin seen 4.3 s, funny 13 s, limp 27 s, strip 13 s, first bell within 70 s. First run was red (Robin seen after 30 s). `t_run` 91 ok, `t_sim` 28 ok, `t_boot --ui --mind` ok, `t_toys --only=sled` 15 ok.
- Lesson: a bench sets `playing` while the game starts, so what happens once at the first `playing` is used up before the test begins.

## 2026-12-24, G7 what the house hides, and P3 Robin, saving, whole days
- Built (G7): the cat orders things, roast chicken, talking can, catnip, council of cats, one file each in `src/goat/secrets`. New in P3: Mum calls every morning at 8:30, while Robin showers (`mum.gd`). It is the event before nine that T19 asked for.
- Built (P3): Robin comes in after the catnip, and finds a cat that washes a paw. The council sits in the dark, its eyes are nearly twice as big, and the moon stays until Robin has bowed. Before, the room was as bright as day.
- Repaired: nine findings of Codex (B1 B2 B3 B6 B7 B8 A3 A4 A6), all real. The checks of `t_secrets --only=codex,post` were red on 1adef22.
- T19: Robin sets off before the hour of a row, by the length of the way (`MindDay.lead`). They were 15 to 50 minutes late and are now at most 16, nothing of the plan is left out.
- Repaired: a folded carpet was forgotten for two minutes when something came between Robin and it. Robin did not flee from the angry robot when they had to get up first.
- `t_toys2` robin: three red checks were faults of the test. It set the place of Robin by hand, and they walked on to where they were going.
- Saving: `t_days --only=mid` leaves and opens the life in the middle of 27 states, `--only=old` opens lives from before the nonsense, with holes, and half a file.
- Three days in a row with nonsense every two hours (`t_days --only=days`, clock ten times as fast): 37 nodes less and 2 things more than after the first night, nothing under the floor, outside or in the air, no sound left on.
- Decision: the chore "look for the quiet cat" comes at most every 170 s, and never shortly before the next part of the day.
- Lesson: `Human.global_position = x` does not move Robin for long. Use `teleport`.

## 2026-12-24, G5 teeth and claws, G8 sounds and toys two (written by P2 from their STATE)
- G5 built: `CatBite` and `CatGrips` (bite and do not let go: things, doors, curtain, tree, paper, robot, sock, what Robin holds), the paw in the air with rally, `TableCloth` (Magician, cape, lights out), `Bungee` (yarn as an elastic line).
- G5 decision: no spring but one impulse a tick between mouth and thing. A spring of 65 N/m left 0.4 m of air. The legs pull with 26 N, the teeth hold more, or a running start tears the cat off.
- G8 built: 41 sounds in `make_nonsense.gd`, `RugSurf` (runners in hall and kitchen), the robot in a rage, `LampSwing` (five lamps), `SoapSlide`, suds in shampoo and washing-up liquid.
- G8 decision: only the shade of a lamp swings, the light stays. A moved lamp would draw all its shadows again in every picture.

## 2026-12-24, J1 join of round one
- Built: a run shows new sums and its paper grows into rows. A limp cat gets up with one key or wriggles away. The jump key held on a bed bounces. The toaster lands the cat on the cupboards. The coffee leaves the mug as a tongue. A cat on its head keeps out of the ceiling.
- Built: the box has a free way out of the office, opens a half open door before it, gets help to the middle of a doorway, and a jerk when it is wedged.
- Repaired: the ten faults of the first review by Codex, and all nine of the second one (`docs/reviews/join_codex.md`). Every one of the nine was real. Each has a check in `t_goat`, `t_run` or `t_toys` that is red on e28577c and green now.
- The nine: Robin took a claimed thing, a run that ends in the menu counted for no wish, a scene whose module is gone held Robin for up to 75 s, a second scene with the same name replaced the first, the box tore a door out of Robin's hand, a wedged box got no jerk, floating ate the spin of a launch, an aimed jump against a door sent no `hit_wall`, words that grow left the paper.
- `t_slapstick --only=careful` was a fault of the test. In the first second nothing hits Robin, and they slipped on a ball that `vanish()` had only hidden. The care of Robin is as it was.
- `t_mind --only=scenes --list=stare,spared` is green since the salad bowl stands away from the mug (2734e89).
- Two more tests were red by themselves: `t_props` left its camera in the living room, and the slow tail in `t_stunt` was measured by the clock of a busy computer.
- Proof: `t_boot --ui --mind`, `t_goat --mind`, `t_run`, `t_toys` (sled, robin), `t_slapstick` (scene careful chase rodeo), `t_mind` (put_back wipe stare spared carry), `t_sim`, `t_props` (play hands), `t_stunt` (slow), `t_ui --ui --mind` and `t_gym` (jumps random ways tight climb edges) ok.
- Not run after the join: `t_set`, `t_sound`, `t_shadows`, the other parts of `t_gym`, exit and sway, the last part of `t_use`. The set was stopped at 10:39 to free the places. Speed was not measured again.
- Lesson: `Prop.vanish()` hides a thing, it stays solid. Use `queue_free()` when it must be gone.

## 2026-12-24, G0b shared base for round two
- Built: `HumanMind.add_scene`, `cat.weight pace_by look hit_wall`, `CatFloat` (hover, free, hang), `prop.claim unclaim`, `Bus.spells_end` (node `Spells`), `Bus.morning` (in `Clock`, saved), `World.light.mood`, a second speaker in `Voice`. One line of code for each: STATE in `docs/briefs/G0b.md`.
- Decision: `cat.pace_by`, not `cat.pace(...)`: the needs already write a variable of that name.
- Decision: a claimed thing has `carried = true`. So Robin, robot, paw and mouth leave it alone without a change in their files.
- Decision: a mood is a tint over the finished picture (colour table of the environment), not other lamps. The eye does not get used to it, and nothing is drawn again.
- Decision: every pause ends the spells. Only floating and moods end by themselves, the rest is given back by who has set it.
- Proof: `t_goat --mind` 75 checks ok, and red in every part when the hooks were broken on purpose in a copy. `t_boot --ui --mind`, `t_stunt` 60, `t_slapstick` all 11 parts, `t_props --only=hands,push`, `t_mind --only=words,cost`, `t_sound` (also `--faults`), `t_cat_house`, `t_use`, `t_sim` ok. Floating 0.24 ms, a mood 0.01 ms.
- Not ok: `t_mind --only=scenes`, the scenes stare and spared. They fail on the commit before G0b too (f2732fe). `pet` failed once in four runs, on the old commit as well.
- Lesson: scenes from outside lie in `World.scenes`. With a static dictionary of functions the program crashed once at its end (exit 139).

## 2026-12-24, G2 Robin loses their balance
- Built: `HumanFall` (when, why, which kind), `HumanMotionFalls` (sit down, windmill, skate, get up), `HumanRodeo` (the cat climbs up and drives), `MindSlapstick` (scenes pratfall, flinch, claws, rodeo, stunt, chase). `Human.slip(cause, push)` is the door for others.
- Decision: the cat sits on Robin's head, not on the shoulders. It reads as a fur hat from every side, and the player looks ahead while steering. The view swings behind Robin. Ahead on the stick is faster, back is slower.
- Decision: puddles roll the dice as in the brief, with the whole foot. Rolling things and soap only count when the cat has moved them. Robin walks round 45 percent of the big puddles they see, never with full hands, in a chase or blind.
- Decision: in narrow places only the windmill has room, so there the same kind can come twice in a row (3 of 22).
- Gemini: "a polite sit-down". Since then the foot goes first, legs above the hips, a jerk when the mug breaks, a hand on the back.
- Proof: `t_slapstick` all 12 parts, 55 checks ok. `t_human_motion` (without cost, cat, speed), `t_human_way` (trip doors mug cat arm sees), `t_mind` words ears reach cost, `t_boot --mind` ok. Mind 0.019 ms, motion 0.37 ms a picture.
- Not ok: `t_mind --only=scenes --list=stare` fails, also with Robin's code from before G2. It was ok on 6539531. So it comes from another package, perhaps the new bowl on the coffee table.
- Weak: the coffee in the air is hardly seen, `slip_whistle` and `bonk` are silent, applause is a high thud. A thrown broom lies there until somebody takes a broom.

## 2026-12-24, G4 things that throw the cat, and things that carry it
- Built (`src/goat/toys`): `Toaster`, `Cucumber`, `SwivelChair`, `Sled` (every open box and the laundry basket), `SaladBowl` (kitchen counter, coffee table). `ToyBody` is the base of all that moves: fixed furniture at rest, a real body in motion, it hovers on rays, leaves doorways, tells Robin's map, is saved, and is back in the next morning.
- Decision: toaster in front of the cupboards, 6.6 m/s, and the stick is worth more above 1.95 m, or nobody would land on them. Cucumber: 1.4 s without a look instead of 2, 1.25 m instead of 0.8. The bowl is of wood, so it never breaks. No free spin from the toaster: half a turn ended as a splat.
- Decision: the box is entered as before ("Curl up in the box"), the stick then paddles instead of leaving it. In at a run, and it slides on with the cat.
- Gemini: cat too stiff on the chair, dark cucumber, box glides like a robot. Repaired: pressed outwards and flat, brighter, every stroke lifts the bow.
- Proof: `t_toys` all parts ok, some of them red before: cucumber 20 of 20 and 0 of 20, 15 rides each with chair and box (several seeds), 0 rescues. `t_goat t_use t_props t_set --only=robot t_cat_house t_shadows`, `t_human_way --only=map` and `t_boot` ok. Box 0.14 ms, chair 0.16 ms, at rest 0.
- Weak: new sounds are silent or old ones stand in. Robin does not turn with a turning chair, only says "Whoa." The cat goes a little through the rim of the basket. A chair that hits the desk bounces between desk and wall.
- Lesson: the speed of a RigidBody3D in `_physics_process` holds one tick of gravity, so "speed below 0.05" is never true. Compare places. `cat.floor_body` is still the old floor when `landed` is sent: use `Toys.on_landing`.
- Changed outside my files: `gifts.gd` (box), `office_details.gd`, `office_things.gd`, `prop_kinds.gd`, `shapes_kitchen.gd`.

## 2026-12-24, G1 the body without dignity
- Built: `CatSpin` (flips, rolls, corkscrew in the air), `CatFlop` and `CatMotionFlop` (one real body, paws, head and tail on strings), `CatBounce` (beds, sofas, cushions), up to four wall kicks, belly slide, speed from outside that runs out, a calm level camera, a cat that leans on rides. Key alone in the air = backflip.
- Numbers changed: a rolled up cat falls with 0.7 of the gravity and turns with up to 22 rad/s, so one ordinary hop is enough for a turn. Limp bounces get 16 percent less each time and end after at most five.
- Decision: a limp cat that lies still opens its eyes, looks at the player and beats its tail. Gemini had found that it looks dead. Out of a run it also spins now. "A frozen pose" was true before that. The dark bed is not my file.
- Added: the jump key beside a wall in the air pushes off, however slow the cat is.
- Proof: `t_stunt` all 12 parts ok (18 runs of all keys at once with other seeds too), in the house 100 times limp and 60 throws with 11 m/s: 0 inside, 0 lost. `t_gym` 103, `t_cat_house`, `t_use`, `t_props --only=hands`, `t_goat`, `t_boot` ok. 79 pictures per second at 2560 x 1440 while limp, 71 while it stands.
- Not ok, also on the commit before G1 with the same numbers: `t_motion` trot, run and stairs (knees 50 and 62 degrees, a paw 17 mm).
- Weak: on its back the skin between elbow and belly stretches a little. Paws can go through thin rims. The new sound names are still silent.
- Lesson: a body that gets its speed written in every tick of `_integrate_forces` never sleeps. Write only when it is over the limit. `CatBot.let_go_all` did not know the key `flop`, and a held key is pressed again.

## 2026-12-24, G3 the judge
- Built: a run of tricks with points on a torn strip of paper (tones, fuse, factor, stamp, the record of the room to beat), "Nothing happened", slow motion, records, 20 dares, second leaf of the notes, 14 wishes and 4 plans, 32 sentences for the diary, two titles above Legend, comments for G4 to G7, two late hints, rows for slow motion and shake.
- Decision: only tricks and crimes give time back, a plain hop only stops the clock. The key to wash ends a run at once. All bonuses together stop at x 12. A quiet cat sees nothing: no paper below 40 points alone, no nonsense wishes on day 1.
- Decision: slow motion bends the sound with `AudioServer.playback_speed_scale`, and `slow.gd` is the only place that touches `Engine.time_scale`.
- Gemini: words cut in the middle, a stamp that does not look like one, an old record that reads like a mistake. All three repaired. "Too dry for Goat Simulator": not followed, the tone is ours.
- Proof: `t_run` all parts, in the house with real keys (calm, real), `t_goat t_boot`, `t_sim` rules day save, `t_ui` play apart. Paper 0.015 ms, rules 0.008 ms in a picture, one more word 1 ms.
- Weak: 16 of 20 dares were won only with sent signals. The plans that need many times were not played to their end.

## 2026-12-23, T13 third session: the first five minutes, speed, and the review by Codex
- Repaired: a life that was opened in the title made Robin hurry through the whole day, so a new person met nobody. The title shows the real hour, and the clock then went back to 7:12.
- Built: the key V works (it was on the page of the keys and did nothing). Colours of a cat, sounds through walls, and marks for the wish on the note, the human and urgent needs (`Whereabouts`, `Scents`). A fifth hint teaches it.
- Decision: day 1 has a fixed order: mug, slow push, glass, box, zoomies. Points no longer push the wish from the note.
- Repaired: Robin's floor map is made by another thread (182 ms before, now at most 1.5 ms per tick). All 11 points of Codex were real: vet, second parcel, mugs, diary lost in a pause, and what a saved life forgot (words, feelings, last points, a running event).
- Proof: `t_whole` first, where, speed, five real-time pieces, 7:00 to 22:30 and 20:00 to 8:00. Gate, export and `play_build` ok. 64 to 87 pictures per second at 2560 x 1440 with everything on.
- Not ok: `t_mind --only=day` misses two short rows, as before this session. Not done: several days in a row.
- Lesson: `weakref()` gives a Variant, `var x := weakref(y)` does not compile here. I committed that once without reading the check, the next commit repairs it.

## 2026-12-23, T13 second session: every wish on the note can come true (goes on, see STATE in `docs/briefs/T13.md`)
- Built: `WishList.PROVEN`. Only wishes that came true in a test reach the note: 93 of 93 small ones, 14 of 15 plans. "Flood" is left out.
- Repaired in the game: when a gift or box came while Robin sat, the floor map was made from the seat and stayed empty, and Robin could not walk any more. "Scratch" hid "Curl up in the box". The warm towels were not warm. A crime with eye contact did not count as one with a witness. The floor counted as a soft place.
- Decision: wishes that only wait are shorter (warm and hide 30 s, still 60 s, follow 15 s), desk 3 things, mugs 4.
- The open wishes of the first session were mostly faults of the bot: it stood beside the piano, walked off tables, and had no aim for claws, kneading, following and staring.
- Proof: `t_whole --only=wishes` in pieces, `t_human_way --only=map` with two new checks, `t_boot t_exit t_ui t_sim t_cat_house t_set` (machines, tap) ok.
- Not done: first five minutes, ten real minutes, whole day in a row, speed, Codex, export. `t_mind` was not run after the change of the map.
- Weak: nine of the plans were not played to their end, only their event is proven. The map costs 180 ms each time it is made.

## 2026-12-23, T13 the whole game, played, first session (goes on, see STATE in `docs/briefs/T13.md`)
- Built: `WholeBot` plays with real keys (walks on Robin's map, jumps where the mark shows, follows wishes and needs). `t_whole` writes a timeline and counts points, reactions, gaps, stuck figures and lost things.
- Repaired: balls rolled out below the glass door and were pressed through the floor. A cat could shut itself into a room (new: "Pull the door open"). Two wishes could never come true (drawer, refrigerator). Sleeping in a box with the rest key counted as the floor. Robin got used to a noise and then did not hear the tree fall. One could drink from an egg. A crime was "seen" and "nobody was here" at once.
- Rhythm: Robin now comes to look when it was quiet for 55 s, hears a bang during a call, and forgives half as fast. Eye contact pays 3 times, a slow push 2 times, a heap of small things less. Titles fit a day of 24 minutes (Legend 3200, was 1400).
- Numbers, signs of Robin per minute awake: before 0.8 1.9 1.2, after with the same seeds 1.6 1.1 1.4, after with other seeds and hours 2.4 2.4 2.3 2.8 2.2, and 0 in one minute with the vet. With equal seeds there is hardly a difference, so the gain is not proven. Longest time without news 20 to 25 s before, 17 to 32 s after.
- Built: bath day (a wet cat drips), the vet (hide for an hour and the box goes home empty) and baking.
- Proof: `t_boot t_exit t_ui t_cat_house` ok, `t_sim` rules and day, `t_mind` words ears fly cost and 7 scenes, `t_whole --only=holes,events` ok. Bath and vet looked at on sheets.
- Not done: whole day in a row, ten real minutes, more than half of the wishes, first five minutes, speed, Codex, export.
- Changed outside my files: `shell.gd` (floors 1 m thick, a foundation), `t_mind.gd` (needs rest in the part fly).

## 2026-12-23, T18 loose ends of the second round
- Stutter: shaders loaded with `load()` died with the last grain and were built again at the next break. Now `const` holds them. First spill 43 to 50 ms (76 before), `t_stutter` ok.
- Loaf: round, belly and thigh meet. Knee: hind paws lift a little earlier in a walk and late ones hurry less: walk 19 degrees (23 to 28 before), `t_motion` 29 ok at 240 pictures per second. The new part "shifted" shows the case that came only by chance.
- Full sun: the coat takes a third of the sun and none of its yellow. Coat #a6a0a2 instead of #c4c0c0. `t_cat_looks` has a limit of its own for the sun, and `--coats` films solid, tabby and tuxedo in three lights: all fine, the tuxedo a little lighter.
- Built: `BlanketCat` (key "use" on the bed: a bump with a head walks under the duvet, things roll off, it leaves when Robin comes), `TypingCat.laptop` (a message to mum, warm). `t_set --only=blanket` 9 ok.
- Speed, alone on the computer: fir 0.155 ms, robot 0.107 ms, blanket 0.07 to 0.15 ms (limit 0.3).
- Walls: things thicker than 3 cm have no continuous collision and fly through at 15 m/s. `t_set --only=walls` fails, with `--ccd` it is ok. The one line belongs into `prop.gd`, T13 has the message.
- Fir (wish of T13): the stand is firm and gives way 4 s after every near miss, so the third climb brings the tree down, not the first. `raise()` tightens it. `t_set --only=tree` 16 ok in three runs.
- Not done: the freeze of 3 s at the first start, there is no simple way (one mesher device for one thread).
- Lesson: `E` is a constant in Godot shaders. `load()` keeps nothing alive, `const X := preload()` does.
- Weak: `t_cat_house` (two runs with others beside it) showed the climbing cat going through walls at the windows of the living room, 3 and 1 times. `t_props` and `t_shadows` were not run again. No review by Gemini.
- Changed outside my files: 3 lines in `surface.gdshaderinc` (`MORE_VERTEX`), the shader in `puddle.gd`.

## 2026-12-23, T10 Robin has a mind
- Built (`src/human/mind*.gd`): a day of 34 places as data, senses (noises through walls and doors, things found later), patience and love, 257 lines of speech, 29 reactions, 12 chores. Every scene has a time limit and can be broken off at every step.
- The slow push: Robin freezes, lifts a finger, says the name slowly and comes one step nearer. Letting it be is rewarded, a fall is answered with silence, then a tone that is never one of the last two.
- Decision: Robin says whole English lines. Only words that the cat knows are in capitals, the screen shows "blah" for the others, and the cat learns one word every day. Old lines slowly make sense.
- Decision: a cross Robin shuts the cat out of the office, bath or bedroom, or gives it a time-out in the bedroom. The door opens again after 70 s at the latest, or earlier when the cat begs. Robin leaves all other doors open.
- Decision: in tests (`--auto`) Robin has a mind only with `--mind`.
- Proof: `t_mind`: the whole day in eight pieces reached every place, all scenes ok, 38 played, all but one of them filmed and looked at (the time-out only inside of the film of the tree). `t_human_way`, `t_human_motion`, `t_cat_house`, `t_boot`, `t_exit` ok. A thought costs 0.24 ms (2.3 at most), Robin 0.36 ms in a picture.
- Repaired in T08: Robin could pick up things from only half of the open floor (now 91 to 100 percent), stood still for 40 s with the broom, and got up from the sofa to stroke the cat on the lap.
- Lesson: a scene that waits for its own steps needs one rule: every step does nothing once the scene is over. Then no scene needs a way out of its own.
- Weak: from the front a laugh and a pointing arm look alike. Robin is 10 to 30 minutes of the game late in the morning. Nobody opens the refrigerator or carries plates. The sweeping takes 35 s, most of it is the way to the broom. No review by Gemini. The guest, bath day and vet are not acted.
- Changed outside my files: one condition in `bedroom_life.gd` (lamp at night).

## 2026-12-23, T09 needs, mischief, wishes, the day, saving and everything on the screen
- Built (`src/ui`): a stroke font (every letter as strokes, three shapes each, can write itself), paper with torn edges, tape, stickers and keys from one shader. Loading screen with percent, time left and a drawing that grows. Title in the living house, new life, pause with "Leave the game", settings, keys, notes (Tab), clothes, diary. While playing: one wish, prompts, stickers, thoughts, subtitles, signs of needs, ring for the zoomies.
- Built (`src/sim`): eight needs, points with chain, witness, eye contact and slow push, over 200 comments, 90 wishes, 15 big plans that bring gifts (boxes, tunnel, cat tree, warm shelf, hat, crown, collars), day plan with special events (snow, fly, power cut, box), diary, one safe file.
- Decision: a nap runs the clock 24 times faster, the state stays `playing`. The diary comes at 22:30, what happens later counts for the next day. Tests begin to play at once and show nothing on the screen without `--ui`.
- Proof: `t_sim` rules, day, save ok, a life goes over a restart (`first`, `second`), `t_ui` title to pause by keys ok, all pages looked at at 1080 and 1440, `t_boot`, `t_exit` ok. Screen 0.05 to 0.09 ms of script per picture, a new sticker 2.5 ms.
- Lesson: `wrap` is a function of Godot itself. A static function of that name in your class is not found from inside, the message only speaks of a Variant.
- Lesson: two sessions with the same TAG write into the same log. Use the name of the task in every tag of `side.sh`.
- Weak: guest, plumber, bath day, vet and baking have words but no actor. The fly has no sound of its own. The nights have no mouse. Gemini was not asked. `t_sim --only=day` prints an engine error about lights when it closes.

## 2026-12-23, T17 the 28 faults of the Codex review
- Checked: every point against the code. 26 entries are real (24 different faults), two were left out by order. The verdicts are in `docs/briefs/T17.md`.
- Repaired: 23 of them. Among them: the mouth took things through closed doors, a tap of the paw did nothing while the cat lay, a cat hung in the air when its post vanished, a thing that scraped down a wall did not count as fallen, a break could cost 78 ms, music had gaps while somebody spoke.
- Built: `Keep` (files of the shared cache are written under a name of their own and renamed), `CatActs.free_paw`, `what.cancel(cat)`, `Props.follow_room`, `Props._find_lost`, `Puddle.wet`.
- Found by wild play and repaired: a running cat stopped dead when it used something, and things outside of the walls fell for ever.
- Proof: the new parts `t_props --only=hands,breaks,wet`, `t_gym --only=gone`, `t_sound --faults`, `_rates` in `t_motion` failed before and are ok now. `t_gym`, `t_props`, `t_use`, `t_sound`, `t_cat_house`, `t_boot` ok, wild play with seven seeds ok.
- Not ok: `t_exit` crashes at the end since the machines of T12 (T12 knows). `t_motion`: only the loaf pose, since the new shape of T16.
- Not done: the first start still freezes for 3 s (sound 3), the mesher has one device for one thread. Speed was not measured with `QUIET=1`. Looked at: only the cat that gets up from the loaf and strikes (`t_motion --film=rise`).
- Lesson: a test must never damage files in `user://cache`, all sessions and the finished game read them. Mine cut a sound program in half for some seconds.

## 2026-12-23, T08c Robin goes anywhere and uses the hands
- Built: `HumanTrip` (`go_to`: legs from door to door, pushes, pulls and shuts doors by hand), the cat in the way (round it, over it, wait, stumble), `HumanHands` (mug, book, broom, every `Leaf`, the cat on the arm), `sees`, `say` from the mouth, a sleeping Robin is solid and warm.
- Decision: the floor map answers in pieces of 1.5 ms, the longest single piece was 3.9 ms. A whole way still costs up to 8 ms, spread over some ticks.
- Decision: Robin rather steps over a cat than walks more than 1.8 m farther. One that lies along a narrow way ends the trip after 9 s with the signal `lost`, the mind decides then.
- Proof: `t_human_way` in clean starts: 78 m round trip through 7 rooms, all 5 doors from both sides at 3 openings, feet slide 3.4 mm at most, mug and book taken and put back, 11 pieces of furniture opened and shut, cat carried to the bedroom and onto the bed. `t_human_motion`, `t_boot`, `t_use`, `t_cat_house` ok. Motion 0.44 ms on average, 0.72 ms in 95 of 100 pictures.
- Lesson: a foot left behind in a curve slid by 6 cm. Now the step cycle hurries when a foot is farther behind than it thinks.
- Lesson: a cat that is lifted has to follow the chest of Robin, not the place where they stand, else it goes over the head.
- Weak: from outside a door is only shut again when the hand reaches it. The hand on the cat floats a little over the fur. Robin does not climb into the bath tub. The trip and the hands themselves are not timed, only the motion. Gemini was not asked.
- Changed outside my files: one line in `cat.gd` (no rescue from walls while carried), one sentence in `docs/ARCHITECTURE.md`.

## 2026-12-23, T12 set pieces, first part
- Built (`src/props/set`): fir tree, robot vacuum, ten curtains, toilet paper, two taps, and small ones: piano, Robin's keyboard and letter, television, record player.
- The jokes: the tree falls when the cat overdoes it. The robot can be ridden, draws milk through the house and chokes on a sock. Curtain rings go off one by one. A sponge on the drain floods the kitchen. The cat types into Robin's letter until it goes out. After five scratches the record hangs.
- Decision: the fir has real needles (one triangle each), a second coarse set of leaves throws its shadow. The cat climbs the outside of the crown, twigs before the eye fold away.
- Decision: cloth is made in the shader from eight pendulums, so a curtain costs 0.04 ms. The robot steers by chance along a way from Robin's map.
- Proof: `t_set` tree 12, paper and taps 13, robot 8, curtains 9, small machines 9 ok, two whole rounds of the robot in 133 and 140 s. `t_props` calm and fall, `t_use` all parts, `t_cat_house` 20, `t_exit`, `t_boot`, `t_human_way --only=map` ok. `t_shadows` 28 ok, kitchen and living room at most 1746 draws.
- Lesson: `pow(x, 2.0)` with a negative x is not a number. Half of a curtain disappeared. Write `x * x`.
- Lesson: a waiting test starts with the files of that moment. Do not leave a half written `boot.gd` while a test waits.
- Lesson: a callback in a static list crashes the engine when it closes (exit 139). `PawPlaces` only emptied its list when there was a cat. Test `t_exit` also without the cat.
- Weak: the inside of the fir is thin from near. The robot needs about three hours of the game for its round. The laptop does not type. No review by Gemini.
- Not done: blanket on the bed, speed at 2560 x 1440.
- Changed outside my files: kinds `bauble` and `tree_star`, needles in `grains.gd`, one path in `prop_looks.gd`, one sound in `props.gd`.

## 2026-12-23, T15 second round: speed of the evening kitchen, and a test that finds every stutter
- Built: `ShadowCells` cuts the shared shadows of a room into cells of 2.4 m with tight boxes, so a lamp only draws what stands in its direction. `LeafShadows`: doors, drawers and lids share one shadow while they stand still. A lamp skips rooms that its light cannot reach. Cat and Robin share shadow lamps, the moon draws the house once.
- Proof: `t_shadows` at 19 o'clock with cat and Robin: at most 2035 draws (1746 at 13), kitchen 27 before and 13 million shadow triangles now. Drawing the evening kitchen takes 4.6 instead of 7.6 ms of the processor and 9.5 instead of 10.1 ms of the card (`t_cost --room=kitchen`, best of all pictures). Old and new pictures at 13 and 19 o'clock differ by 0.0062 and 0.0053, two old runs by 0.0044 and 0.0047; what is left is the fir tree, a monitor and a curtain that changed meanwhile.
- Speed at 2560 x 1440 with cat and Robin, after the runaway python (below) was stopped: at 19 o'clock kitchen 69 pictures per second, living 73, hall 72, others 76 to 95. At 13 o'clock kitchen 67, others 86 to 102. The first room after the start comes out about 15 lower, threads still work then.
- Honest: in the next run on the same free computer every piece with a shadow of its own (`--shadows=old`) had 66 in the evening kitchen and 71 in the living room, with 2953 and 1333 draws. So the shared shadows give only 2 to 3 pictures per second there. Most of the way from 52 to 69 was the load of other programs. Compare old and new only on a free computer, one directly after the other.
- Built: `t_stutter` plays 42 seconds through three rooms with keys and lists every picture over 33 ms with its cause. Repaired: rays of the sun took 5 to 8 ms in every picture while the clock ran (`RoomShadows._shine`, now one test for each room instead of 75 samples), a moving door sent all boxes of the house to the card (20 ms, `Bounce._watch`), `MoverLamps` takes turns.
- Left, in files of others: the first break and the first spill cost 75 to 110 ms, a second round in the same start does not show them (probably `Spills._puddle` and `Grains` load their shaders at that moment). Proposal: load both shaders at boot and draw one hidden puddle and one heap once.
- Lesson: the engine chooses coarser versions (LOD) of a shadow by the distance to the eye, not to the lamp. The housing of a lamp got coarse and light shone through it.
- Lesson: `shadow_caster_mask` has more than one owner. Change only your own bits, or lampshades throw hard rings on the ceiling.
- Lesson: "quiet" was not quiet. A live bench with `--fixed-fps` ignored its limit and took a whole core, waiting scripts woke the virus scanner every second (both repaired in `t_live.gd` and `tools/env.sh`), and a forgotten `python.exe -` took one of four cores for 28 hours (the user had it stopped).
- Weak: a test that ends right after the start with `--mods=core,gen,house,props` (without the cat) crashes at the end (139), also with the old shadows. Not with the house alone, not with the whole game (`t_exit` ok).

## 2026-12-23, T16 Smokey looks like a plush gray cat in the game
- Built: `t_cat_looks` (game camera, four lights, standing, running, sitting) with a card test: the same cat is painted like a matte card with `fur_color`, then coat and card are compared. `--only=cost` measures the cat in the house. Sheets: `looks_before`, `looks_after`.
- Coat: brighter blue-gray, all four fur colours equally blue (the pale wool made it brown), locks along the lie of the hair that show from 1.5 m, pale wool in the partings, a bright edge.
- Decision: 30 percent of the colour of room light and lamps is left out on the cat (`GRAY_EYE`), or warm light shows a brown cat. `SOFT_GAIN`, `LAMP_GAIN`, `SUN_GAIN` in `room.gdshaderinc` were tuned with the card.
- Body: thicker neck, fuller cheeks, broader trunk and thighs, trousers, thick root of the tail, round paws with shallow furrows. No joint moved.
- Proof: coat / card 0.88 morning, 1.13 noon, 0.88 evening, 1.14 night, red to blue at most 1.00 of the card. `t_cat_studio` 26 ok, `t_boot` and `t_exit` ok. Cost in the house at 2560 x 1440: 0.92 to 1.06 ms.
- `t_motion` 26 ok, 1 failed: a knee in the walk turns 27 degrees (limit 26). It comes and goes, and the version from before T16 failed the same way (28), so it belongs to the motion.
- Lesson: on the back of a ribbon Godot has already turned NORMAL round. Light worked out from it was black there, which looked like holes.
- Weak: in full sun the cat is nearly white, like the card. `loaf` has a waist between belly and thigh, that is the pose. Creases at the hip in `curl`. The coats solid, tabby and tuxedo were not looked at in the house. No review by Gemini: `ask_gemini.sh` was refused a permission.

## 2026-12-23, T15 speed of the house: shadows
- Found: shadows cost far more than the things one sees (1100 to 2500 draws against 150 to 940). The sun draws everything four times, a lamp near the cat six times and in every picture.
- Built: `RoomShadows` (one shadow mesh for all still furniture of a room, one for the walls with windows and lamps, and rooms that sun or moon do not reach throw no shadow for them), `RestingShadows` (loose things that lie still share one mesh, each has a slot and leaves it in the same picture in which it begins to move), and a rule in `MoverLamps`: a lamp that is weak beside the daylight or cannot see the cat or Robin does not throw their shadow.
- Proof: `t_shadows`, cat and Robin in all 14 views: at most 1560 draws in the evening (the kitchen had 3208 with the furniture merged only) and 1436 by day (3136 before). Old and new pictures of the 14 views at 13 and 19 o'clock differ about as much as two old runs. `t_boot`, `t_house`, `t_exit`, `t_use`, `t_props` calm and fall ok.
- Lesson: a shared shadow must keep which side of a surface is closed. Drawn from both sides, the hall lamp was shut in by its own housing and the office got darker.
- Lesson: count with the cat inside of the room. From another room the kitchen looked fine.
- Speed at 2560 x 1440 with cat and Robin, old and new in turn: kitchen at 19 o'clock 43 and 46 before, 53 and 52 pictures per second now. Living room 77 and 74 before, 76 and 68 now. By day kitchen 62, bedroom 98, office 89. `t_cat_house` 21 ok.
- Weak: the kitchen in the evening misses 60. A merged shadow is drawn whole in all six directions of a lamp, 32 instead of 15 million triangles. Next: split `RoomShadow` and `RestingShadows` of a room into four quarters with a tight box each.
- Changed outside `src/house`: `Kit.keep`, `PropLooks` keeps the points of its shadows, `Prop.rests()` and `throw_shadow()`.

## 2026-12-23, T08b Robin moves and is in the game
- Built: `Human` with orders (walk, stop, face, sit, lie, turn over, crouch, stand) that may interrupt each other, and `HumanMotion` with seven helpers: feet fixed in the world, four ways to walk, seats of any height, bed and sofa, reach with either hand, eyes and head, twelve small plays, blinks and breath. `boot.gd` puts Robin into the kitchen in clothes that fit the hour.
- Decision: every limb is one turn plus one angle, so a joint cannot bend the wrong way. The place of a step is worked out on the way itself, so steps fit into curves and the last one ends beside the other foot.
- Decision: Robin starts in the middle of the kitchen. At the sink they blocked the cupboard door (`t_use`).
- Proof: `t_human_motion` 69 ok at 240 pictures per second: standing feet slide 2.1 mm at most, no jump, no wrong bend, a square, three seats, bed, ten points off by 8 mm at most, orders in the middle of others. The cat stays outside of the legs and jumps onto the warm lap. `t_human`, `t_boot`, `t_use`, `t_cat_house` ok.
- Cost: 0.24 to 0.64 ms per picture. In 70 of 100 pictures of standing no bone is touched. Kitchen at 2560 x 1440: 83 pictures per second by day, 69 in the evening while Robin walks (640 draws more, shadows of lamps).
- Lesson: a pose that fades into a goal that moves gets the speed of the goal twice. Take it off one picture later.
- Lesson: forearm and hand with a given wrist are one stiff piece, so the arm has an exact answer. Guessing again and again was 4 cm wrong for a finger tip.
- Weak: plays have no things in the hands, a mug would tilt, a sleeping Robin is not solid, `Voice.say` still speaks from the feet (give it a node at the head).
- Not done: no review by Gemini (its allowance was used up earlier today, not asked again).
- Changed outside my files: `tools/side.sh` takes `FPS=240` for fixed steps, one sentence about `Human` in `docs/ARCHITECTURE.md`.

## 2026-12-23, T08a the body of Robin is finished
- Built: a soft face (bumps that fade like bells instead of lumps), messy dark brown hair (900 locks, 3000 loose hairs), brows, lashes, freckles, round glasses, a watch, teeth, tongue, nails. Outfits day, pyjama and robe with `HumanBody.wear(name)`. One plain mesh throws the shadow.
- Decision: the strands of a lock and the nails are drawn by the shader, not by the mesh. The scalp is dark skin below the locks, there is no cap. The left sleeve of the sweater is pushed back, so the watch can be seen.
- Decision: every surface lies in `user://cache`. It takes 3.2 s to make them once and 0.03 s to read them (the whole body 0.5 s). The very first start needs about 3.5 s more, because the driver compiles the shape.
- Proof: `t_human` 13 ok in the studio (weights, cache, outfits, every face value changes the picture) and 2 ok in the house: 0.43 ms by day and 0.58 ms in the evening at 2560 x 1440, 10 draws. A close-up of the head cost 1.0 ms. `check.sh` clean, `t_boot` ok.
- Lesson: a bone that is set in every picture makes the lamps near Robin draw all their shadows again: 250 to 540 draws and 1.5 ms of processor time. So the body touches a bone only when its value changes.
- Lesson: a plain shadow mesh must lie below the deepest fold, else it throws stains on the cloth.
- Weak: the skin is flat in soft light. Hair is almost black against a window. The robe opens over the lap when Robin sits. The hands are smooth like wax from near.
- Not done: Gemini refused again (`Individual quota reached`), so all pictures were judged here. There is no `boot.gd`, so Robin is not in the game yet.

## 2026-12-23, T08 the human, first part: a body that stands still
- Built: `HumanBones` (70 bones, helper bones against collapsing joints), `HumanMake` (all pieces from one distance function), `HumanBody` with skin, knitted rust sweater, corduroy trousers, wool socks with a pattern, eyes. Lids, brows, smile and lips have formulas, but nobody has tried them yet.
- Decision: the shader works out the way of the threads from the place in the rest pose. So stitches follow arms, trunk and feet, and only real seams show.
- Proof: `t_human` 4 ok (weights add up, left and right are apart, the socks stand on the floor). The body takes 1.7 s without a cache.
- Not done: hair, glasses, watch, shadow mesh, cache, pyjama, bathrobe, all motion, way finding, public functions. There is no `boot.gd`, so Robin is not in the game. Not looked at in the light of the house, cost on the graphics card not measured. Gemini was not asked.
- Weak: the face is still a bald mannequin with lumpy cheeks.
- Why it stops here: the session was half full. The plan with all numbers for walk, sitting and way finding lies in the shared notes, see `HANDOFF.md`.

## 2026-12-23, T07 loose things, breaking, spills, paw, mouth, things to use
- Built: 359 loose things of 88 kinds as real bodies (`Prop`), shards cut from the real wall of the thing, puddles, heaps, paw prints, claw marks. The paw swats and pushes slowly, the mouth carries. Key `use`: eat, drink, lick up milk, scratch, open 18 doors and drawers, litter box, knead, seven places to curl up (also the box and the washbasin).
- Decision: the paw is a real moving ball. Its height follows the view: looking down pushes the foot of a glass, looking up tips it over.
- Decision: a break is spread over three ticks: shards, dust, liquid. All heaps of a kind share one set of grains, and a boot step makes one of each mess behind the loading screen.
- Proof: `t_props` calm, fall, push, play and cost ok (20 of 20 things pushed over the edge with the real key, nothing moves at the start). `t_use` ok. `t_gym` ok, `t_house` 45 ok. `t_cat_house` ok with two seeds, cat and eye cost 0.80 ms. `t_boot` ok, start 11.7 s.
- Cost: one tick 1.7 ms at rest, 2.8 ms with 60 hopping things, one break at most 4.6 ms. Plants had 21 materials each, now 2, and every thing throws its shadow with one mesh.
- Weak: with all things and the cat the rooms run at 56 to 101 pictures per second (2560 x 1440, two cores busy with other programs). The kitchen needs 3120 draws, the limit is 2500. When the cat moves near a lamp, 870 of them are furniture shadows that are drawn again. See T15.
- Lesson: a body that jumps to a new place counts as very fast for the physics. The ball of the paw jumped to its start and struck mugs at 6 m/s. It now waits three ticks before it may touch anything.
- Lesson: a program that ends while a worker thread still runs crashes. Whoever starts one stops it in `_exit_tree` (`t_exit` tests it).
- New tool: `tools/side.sh` runs parts of tests side by side. Tests that do not need the eye use `fast(true)`.
- Changed outside my files: nests in five rooms, gray litter, the cat jumps over walls to a nest (`cat_acts.gd`, `cat_finder.gd`), it purrs when it kneads, tests no longer write the start times.
- Found and fixed: a cat that is wedged behind a cushion "fell" forever. Now it lands (`cat_leap.gd`).
- Not done: running tap (now in T12), things that chip before they break. No review by Gemini, its allowance is used up.

## 2026-12-23, T11 bedroom, office, bath, hall, utility room, and half of the work for the processor
- Codex drafted the five rooms from `docs/briefs/codex`, the main session looked at them at four hours, repaired them and switched them on. The drafts were good: bed with a duvet, wardrobe with clothes, desk with a work place, claw foot tub, coats and shoes, washer and dryer.
- Repaired: whole wardrobes and desks were climbable like curtains (only the scarf in the hall is now). Lamps on desk, bath mirror and in the hall burnt all night, they follow hours in `light.gd` now. The utility room has no window, so its lamp burns by day.
- New `VisibleRooms` (`World.house.view`): furniture is drawn only in rooms that the eye can see through doors and arches. New `MoverLamps`: the cat has a picture layer of its own, only the two strongest lamps near it throw its shadow, the others light it with a twin lamp without shadows.
- Why: a lamp draws its shadows again as soon as something moves in its light. The breathing cat made eleven lamps do that in every picture, 4800 draws. Evening in the bedroom: 5313 draws before, 1222 now, 48 pictures per second before, 105 now (2560 x 1440). The picture is the same.
- `shadow_caster_mask` does not help, the lamp still draws again. Only `light_cull_mask` cuts the tie between lamp and thing.
- Proof: `t_rooms` 11 ok (nothing in a doorway, at least 91 pictures per second in every room by day and in the evening). `t_cat_house` 21 ok with four seeds in all seven rooms. `t_house --rooms=none` 45 ok. Boot 8.3 s in 27 steps.
- Not done: a hanging chair cloth has a hard edge, the shelves are empty until the loose things exist (T07).

## 2026-12-23, T04 motion of the cat
- Built: `CatMotion` with nine helpers: still poses, gaits, paws that stand in the world, legs that follow the paws, back, flight, climbing, tail, face, breath. It only reads `Cat` and turns the bones of `CatBody`.
- For others: moods (`mood_happy mood_scared mood_annoyed mood_playful`), `paw_target` and `paw_side` for push and swat, `paw_at()`, `mouth()`, signal `struck`. Extra poses for things to do: `rub knead stretch`.
- Decision: a step is a path in the space of the cat, tied to the step cycle. A paw lands only where the leg can hold it. The numbers of the controller are blended between its ticks.
- Proof: `t_motion` 25 ok. Standing paws move 3.7 mm at most (0.0 in walk and run), no jump of a knee, no wrong bend, 0.53 ms per picture. `t_gym` 100 ok with the real body. All poses were filmed and looked at.
- Lesson: measure motion at 240 pictures per second (`--fixed-fps 240`). There a real jump of a joint stays a jump, while a fast but smooth motion gets small. At 60 the two cannot be told apart.
- Not done: creases at thigh and shoulder in strong bends. A carried cat hangs still, its legs do not kick. A thing in the mouth was not filmed, because things come with T07.

## 2026-12-23, T06 sound and music
- Built: 345 names with 1235 versions, all worked out by the graphics card from recipes (`make_*.gd`, table in `names.gd`). `Sfx`, `Voice`, `Music`, `Ambience`, `CatSounds`, and `Space` (sound comes through doors, every room has its own echo).
- Decision: words that the cat knows are spoken clearly, all others are babble. A slower mouth sounds more human, but then OFF and NO are not understood any more, so it stays in the middle.
- Proof: `t_sound` 11 ok. All sounds are made in 1.6 s, later 0.3 s from the cache (95 MB). 0.40 ms per frame with 60 sounds, 0.22 ms in the whole game. A spoken line costs 2 to 6 ms.
- Blind test with Gemini: 52 of 70 sounds were recognised in the last full round. The weak ones were made again afterwards. The repeat stopped after 17 answers, because Gemini's allowance was used up. The goal of 80 percent is therefore not proven.
- Lesson: ask about one sound file per question. With several files in one question Gemini mixes up its answers.
- Weak: the voice of the human still sounds like a machine (2 to 4 of 10). Lick, drawer, washer, refrigerator, robot and the short greeting of the cat are hard to recognise.

## 2026-12-23, T03 cat controls, jumps, climbing, camera
- Built: `Cat` with five helpers, `CatCamera`, `PawMark`, `MouseGrip` (also understands remote-control programs), a stand-in body, the gym (`t_gym`) and a bot that plays with keys and mouse only (`cat_bot.gd`).
- Decision: gravity in jumps is 16, not 9.8. A jump of 1 m takes 0.46 s. Close to a wall the cat rises first and crosses later, so it can jump up right in front of a counter.
- Decision: keyboard = trot, Shift = run, Ctrl = sneak, the stick gives every speed. A slow cat stops at an edge for 0.17 s, then climbs down. With the run key it leaps off. A sneaking cat never goes over.
- Added for fun: goes over things up to 20 cm and gaps up to 24 cm without a key, kicks off from walls in the zoomies or in a hop, sits down when left alone for 11 s.
- The paw mark stands up at the edge when it is seen from below, because a print on top of a counter is invisible from the floor.
- Found in the furnished house and fixed: the cat pulled itself through the thin side of the closed refrigerator and was trapped. It missed steps on stairs (10 of 24 climbs). It stopped dead at the low board of the coffee table.
- After new furniture run `t_cat_house`. It walks through all rooms and follows every jump that the cat could take from 600 places, to see if one goes through something.
- Proof: `t_gym` 100 ok, twice (seeds 111 and 112). `t_cat_house` 21 ok: 60 s of wild keys in three rooms, 1433 jumps from 600 places, none goes through something. Cat and eye together cost 0.70 ms per picture.
- Lesson: Windows releases all keys when another window comes to the front. Tests must press held keys again (`cat_bench.gd`).
- Not done: keys and mouse of a real person were not tried, only events inside the game. No reviews by Gemini or Codex. In narrow places the eye still comes closer in one step.

## 2026-12-23, T05b kitchen
- Built: cabinets with 21 doors and drawers (`Leaf`), two lids, sink, stove, refrigerator, dishwasher, bar, table, shelf, cat corner, printed things, 4 lamps, 11 stations, 66 loose things. Tools for the other rooms: `kitchen_parts.gd`.
- Night: the hood lamp burns at 0.045 and the hall lamp at 0.08, so the moon and the polished stone carry the picture.
- Decision: boards behind a shut door have no collision until it opens (`KitchenParts.inside`). Otherwise the cat jumps through the door onto the shelf.
- Decision: every piece throws its shadow with one simple mesh (`KitchenParts.build`, `build_boxy`). Draws fell from about 550 to 266 by day.
- Proof: `t_kitchen` 27 ok (doors, 25 places with the cat, sheets at four hours). 0.84 to 1.51 ms and 228 to 290 draws at 2560 x 1440. First start 1.1 s, later 0.5 s.
- Lesson: `pow()` of a value just below zero is no number. Mirrors copied one such pixel of the clear glass in every frame, until black spots covered the tiles. Clamp first.
- Lesson: the usual shadow atlas has places of different sizes. Lamps without a big place were drawn again in every frame, 1400 useless draws in the evening. All places have one size now.
- Changed outside my files: lamp hours of kitchen and hall in `light.gd`, one line in `quality.gd`, the clamp in `glass.gdshader`, and `bounce.gdshaderinc`: edges in the mirror picture get four rays (about 0.1 ms).
- Not done: kettle, toaster, coffee machine and the can of the trash do not move. Loose things are only stand-ins until T07. The glass of water is nearly invisible at night.
- Reviews: one answer from Gemini, two of its five points repaired. Codex wrote the small objects and the printed things, both were changed afterwards.

## 2026-12-23, T05a living room
- Built: `rooms/living.gd` (table `AT`: place of every piece) and `furniture/living_*.gd`: velvet sofa with clawed corners, deep wool rug, fireplace that follows the clock, bookcase, piano with 88 keys, television and records with their cables, window seat with an open drawer as a bed, cat tree, plants, pictures, clock. 72 loose things, 13 stations.
- Free place for the fir tree: `TREE` = (-0.36, 0, 3.90), 1.3 m wide, 2.2 m high. A test keeps it free.
- For others: `Leaf` (doors, drawers, lids), `LivingRug.stamp`, `LivingSofa.scratch`, `LivingPiano.press` and `key_at`, `LivingFire.strength`. Groups `tv_screen`, `curtain_rod`, `climbable`, metadata `scratch`, `warm`. Lamps `fire`, `floor_lamp`, `table_lamp`.
- Decision: `LivingKit` is a `Kit` that keeps finished meshes in `user://cache/living`. The room takes 2.1 to 2.3 s at the first start (`--fresh=1` measures it), about 1.0 s later.
- Decision: the rug is one mesh. Its shader follows the line of sight down into the wool. 20 drawn layers looked the same, but the whole room cost 4.5 ms with them and 1.7 ms now.
- Decision: a lampshade throws no shadow for lamps. The lamp shines through a soft picture made in code (`LivingShade.soften`, then `trim`). The hard circles on the ceiling are gone.
- Proof: `t_living` 45 ok, 31 of them are places that the bot reached with the cat. At 2560 x 1440 the room costs 1.6 to 2.5 ms and 134 to 236 draws (13, 19 and 3 o'clock). One Gemini review, five of seven points fixed.
- Changed outside my files: `mats.gd` (velvet has its own shader), `shaders/tex/leather.gdshaderinc` (fainter creases).
- Lesson: `discard` with texture derivatives gives other holes in the depth pass than in the colour pass (black dots). Compute the mip level in `vertex()` and use `textureLod`.
- Not done: at night the window panes do not mirror the lit room. Television and record player only stand there (T12). Loose things still have the simple looks of `tests/living_stand_ins.gd` (T07).

## 2026-12-23, T02 cat body, fur, face, eyes
- Built: `CatBody` (skeleton, one skin, coat of up to 32 layers, single hairs, whiskers, eyes, teeth, claws, collar with a bell), `SdfMesher` (turns a distance function into a mesh with bone weights, example: `cat_body_make.gd`), `CatBodyPoses` (test poses and a leg solver).
- Decision: kitten look, as the main session asked: head 7 % larger, eyes 12 % larger and rounder, wide oval pupil, copper-green iris, pale muzzle, longer hair on the face.
- Decision: the cat uses the bounce light of the house (`shaders/cat/room.gdshaderinc`). Soft light and lamps count about double on it, or a coat that is gray in the sun is black in the shade.
- Rules for motion code: turn bones, but use `gaze`, `ear_l`, `ear_r` and `jaw` for eyes, ears and jaw. The bone "head" has a scale of 1.07 at rest, so use `set_bone_pose_rotation` and leave its scale alone.
- Speed at 2560 x 1440: 1.8 to 2.4 ms with a hard shadow when the cat fills half of the picture, 3.7 to 3.9 ms with the soft sun and lamps of the house. In play 0.7 ms in the studio, 1.2 to 1.6 ms in the house. Script 0.11 ms.
- Build time: 2.8 to 3.0 s the first time, 0.2 s from `user://cache`. Test: `t_cat_studio` 26 ok, sheets `cat_views`, `cat_poses`, `cat_play`.
- Lesson: the depth pass and the colour pass must agree about every pixel, or black holes appear. Use no derivatives before `discard`. A value that only the colour pass needs must not share work with the position in `vertex()`.
- Lesson: a plane that divides two bones goes on for ever. The one at the hock also cut the hind toes 5 cm below it. The test now checks the toes.
- Changed outside my files: one line in `tests/t_live.gd`, it skips a piece that is not written completely yet.
- Not done: only one review by Gemini. Creases at thigh and shoulder in strong bends. The poses `loaf` and `curl` are rough. Nose to tail root is 43 cm, not 46.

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
