# Planning brief: the goat layer

You plan, you do not build. Change, create or delete no file. Another AI (Claude) builds from the merged plan with a few parallel agents.

## The wish of the player, word for word
"continue to add features that are fun to play. somewhat like Goat Simulator but for cats."
Earlier wish, still valid: "Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets."

## What the game is today (read `docs/DESIGN.md`, `docs/ARCHITECTURE.md`, `HANDOFF.md`, the top 150 lines of `docs/LOG.md`, then the code in `game/src`)
Godot 4.7.2, GDScript, Forward+, Jolt physics, 56,000 lines, everything made by code. A realistic house with seven rooms, 359 loose things that slide, tip, spill and break, a very well animated cat, and one human (Robin) who has a day, a mind, 257 lines of speech and 29 reactions.
Already there, so do not propose it again: slow push over the edge with eye contact, swat, mouth, exact jumps, wall kick, climbing curtains, shelves and the fir tree (it falls), pounce, zoomies (15 s, double points), a robot vacuum that can be ridden, toilet paper, taps and a flood, piano, typing into Robin's letter, television, record player, a bump that walks under the blanket, boxes, tunnel, bath day, vet, baking, a fly, a power cut, cat senses, 93 small wishes, 14 big plans with rewards, points with chain and witness, titles from Angel to Legend, a diary, saving.
Missing against Goat Simulator: the physics are always sober, the cat never tumbles, nothing launches anybody, no tricks in the air, no silly powers, no secrets to find, Robin never loses their balance, and there is no reason to try the same corner twice.

## Hard limits
- Everything is code: no image, sound, model or font files, no downloads. Sounds come from our synth (`src/audio/make_*.gd`), shapes from `Kit` (mesh builder) and `SdfMesher`.
- The picture stays realistic. The comedy comes from real-looking things that behave absurdly.
- Slapstick yes, injury no: nobody gets hurt, no animal suffers, no death, no real brands.
- The PC: i7-2600K (4 cores of 2011, no AVX2), RX 6800 XT. Today 64 to 87 pictures per second at 2560 x 1440. Limit for this layer: 1.5 ms of script per picture on average, no picture above 50 ms.
- Builders are Claude agents that work side by side in one checkout. Two agents may never own the same file. At most three Godot tests run at once. The total budget is about 8 to 10 work packages, so rank by fun for the work.
- The calm game must stay whole: whoever wants to be an ordinary cat can. The daily life (needs, wishes, Robin's day) goes on while the nonsense happens.

## What I want from you, in this order, at most 3500 words
1. **Pitch.** Five sentences. Then the first ten minutes with the new layer, minute by minute, as the player lives them.
2. **Diagnosis.** What makes Goat Simulator fun for hours, which of that this game has, which it lacks. Point at `file:line` where the present code stands in the way (for example how `cat.gd`, `cat_leap.gd`, `cat_ground.gd`, `prop.gd`, `human.gd` and `mischief.gd` would have to open up).
3. **Features, ranked by fun for the work.** 14 to 20. For each: name; what the player presses, sees and hears, second by second; the joke; why it is still fun the twentieth time; which other features it multiplies; how to build it here (files, hooks, signals, physics, camera); the risk; size S, M or L; the test that proves it.
4. **The glue.** How tricks, combos, powers, collectables, secrets, wishes, the diary and the gifts become one loop. Exact numbers for points where you can.
5. **Work packages.** Round one: four packages that can be built side by side without sharing a file, with the exact public functions and signals between them. Round two: four more. Say which small changes in shared files (`bus.gd`, `controls.gd`, `world.gd`, `cat.gd`) must be made first, by one person.
6. **Traps.** What will go wrong with physics, camera in small rooms, motion sickness, speed, saved games, Robin's scenes, and how to avoid each.
7. **The three moments** that make somebody call a friend to the screen.

Be concrete. No general advice. A sharp idea with a number beats a paragraph. If you think something in this brief is wrong, say so.
