# Desktop runtime optimizations

The review covers the Godot desktop game in the working tree based on `26e705e`. The browser checkout has its own renderer and release process. Existing work on visitors, the porch, doors and replay storage remains separate.

## Plan

Each task has a fresh implementation session. The comparison uses a copy of the starting game so other sessions can continue to work in the checkout.

| Task | Repeated work | Change | Check |
| --- | --- | --- | --- |
| O1 · Room brightness | Every eye in the same room decodes the same light samples until a new GPU readback arrives. | Reuse the room mean until the data changes. Sample each eye's position and direction on every call. | Compare different rooms and headings, then replace the light data. |
| O2 · Toy lookup | The cucumber searches every loose prop five times a second. Soap repeatedly filters the same list, including on every moving tick when none is found. | Limit each search to relevant props. Keep gameplay timing and order. | Exercise creation, removal, respawn, slipping and the cucumber startle. |
| O3 · Sunlight and moonlight | Each row of a window checks rooms that earlier rays have already reached during the same sweep. | Carry forward the rooms found in this sweep. Start fresh on the next sweep. | Compare masks through time changes, including the two-sweep delay before rooms go dark. |

The comparison keeps resolution, quality, simulation frequency and gameplay rules unchanged. A reduction in repeated work does not by itself establish a higher frame rate.

## Measured work

The [counter probe](../../build/perf-baseline/probes/t_opt_counts.gd) ran both versions in one Godot physics frame, using the same loaded house and the same synthetic brightness samples. The [combined log](../../build/perf-after/shots/lookup.log) includes the toy lifecycle checks.

| Operation | Before | After | What matched |
| --- | ---: | ---: | --- |
| Half-precision values decoded for four views in each of eight rooms | 1,060 | 361 | All 32 brightness results |
| Room bounding box tests across 09:00, 12:00 and 15:00 | 13,048 | 7,786 | All three shadow masks and 1,920 rays |
| Objects visited per cucumber refresh | 386 | 2 | Same cucumbers in order |
| Objects visited per soap refresh | 386 | 5 | Same soap in order |
| Objects visited when filling bottles | 386 | 7 | Same bottles in order |

The room cache removes 66% of decodes in this test. Its benefit depends on how many eyes share a room between readbacks. The shadow change removes 40% of box tests in the three sweeps. None of those sweeps lit every room, so the early exit did not reduce the ray count here. A separate [saturated sweep test](../../game/tests/t_shadow_sweep.gd) checks the early exit and the timing of transitions.

## Verification

The [baseline script check](../../build/perf-baseline/check.log) flagged a type mismatch in the unfinished plumber. The live visitor code changed independently while the review ran. The [live check](../../build/perf-after/shots/live_check.log) loaded all 490 scripts successfully. The [room-light checks](../../build/perf-after/shots/bounce.log) passed 9 assertions. The [shadow checks](../../build/perf-after/shots/shadows.log) passed 7, including equal masks after each of 150 rows. The [toy and comparison checks](../../build/perf-after/shots/lookup.log) passed 25.

The [cucumber](../../build/perf-after/shots/cucumber.log) and [soap](../../build/perf-after/shots/soap.log) gameplay tests passed 8 and 13 checks respectively, for a total of 62. The standalone regression tests are `t_bounce_cache --mods=none`, `t_shadow_sweep --mods=core` and `t_toy_lookup --mods=core,gen,house,props,cat,goat`. The last test has 9 assertions. In the verification copy it also runs 16 comparison checks before the toy checks.

The live checkout needed to build the cat's meshes on the GPU. Its first headless boot printed a passing result alongside script errors, so that run was discarded. The [rendered boot](../../build/perf-after/shots/gd_live_boot.log) passed with the UI and Robin enabled. The [screenshot](../../build/perf-after/shots/boot.jpg) is local.

## Frame rate

**The 60 FPS target remains open.** The second comparison ran both copies back to back with warmed caches in one exclusive test slot. The project requires at least 60 FPS and fewer than 2,500 draws. One of the three optimized samples met both targets. Neither version passed the whole benchmark.

| Version | Kitchen FPS in run order | Draw calls in run order | Longest frame per sample |
| --- | --- | --- | --- |
| [Starting copy](../../build/perf-after/shots/perf-baseline-rooms.log) | 30.5, 5.2, 33.3 | 2,529, 4,836, 4,852 | 50, 3,168, 43 ms |
| [Three changes](../../build/perf-after/shots/perf-after-rooms.log) | 43.2, 60.1, 50.4 | 2,486, 2,208, 2,194 | 45, 47, 36 ms |

Both ran `t_rooms --only=speed --look=kitchen,kitchen,kitchen --hours=19`. The camera setup matched but the amount of geometry drawn diverged. The original game drew over 43 million triangles in the last two samples, compared with about 15 million in the optimized copy. Its second sample also included a 3.17-second stall. The work counts above provide a direct comparison. The FPS samples cannot establish how much speed these changes added.

For the next pass, record visible rooms, extra camera views and shadow draws on the frames where the geometry count changes. Compare the same fixed simulation state before changing graphics settings.

Timing used Godot 4.7.2, Vulkan Forward+, the detected Radeon RX 6800 XT, quality 2, a 2560 × 1440 window, the kitchen at 19:00 and both `--ui` and `--mind`. The instrumented `t_stutter --deep` runs gave [27 FPS before](../../build/perf-baseline/shots/gd_opt_before.log) and [55 FPS after](../../build/perf-after/shots/opt_after.log). The first run had greater system memory pressure and a colder cache. The difference cannot be attributed to these patches. Both copies warned about the unfinished snowman models and a physics body at shutdown.

Local logs and source snapshots live in the ignored `build/perf-baseline` and `build/perf-after` folders. They use a disposable player profile. No player saves or settings were copied.
