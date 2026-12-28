# Housecat • Combined performance results

26 December 2026 · Windows desktop · Godot 4.7.2 Forward+ · Radeon RX 6800 XT · 2560 × 1440 · High

**Eight of 11 views reached a median of 60 FPS.** [Claude’s report](performance_2026-12-26.md) showed three. The archived game rerun here reached seven. The best direct comparison is the rerun, where the combined build improved 10 of 11 view medians. The median change across views was **+14.3%**. Only five views reached the target in every combined sample.

**The kitchen and garden still need work.** The kitchen managed 60 FPS in one of six daytime samples and three of six evening samples. The garden never reached 60. One daytime office sample had a **3.81 s stall**. It remains in the data. The other 65 combined samples had worst frames below 100 ms. The cause is unknown.

[All 132 samples in CSV](../../build/joint26/results/samples.csv) · [Raw results and pictures](../../build/joint26/results/) · [Packaged gameplay sheet](../../build/joint26/results/demo.jpg)

## Frame rate

Each row uses six samples per build. The change column compares the two local medians. A pass requires at least 60 FPS and fewer than 2,500 draws. The combined build passed 45 of 66 samples, up from 41 of 66. Every sampled end-of-interval draw count met the limit. The separate moving-shadow test below caught short spikes that those counts missed.

| View | Claude FPS | Archive rerun | Combined | Change | Passes | Combined FPS range |
|---|---:|---:|---:|---:|---:|---:|
| Office 19:00 | 37 | 52.9 | 77.9 | +47.3% | 6/6 | 61.0–80.8 |
| Living room 19:00 | 43 | 67.1 | 77.1 | +14.9% | 6/6 | 72.7–80.3 |
| Kitchen 19:00 | 47 | 52.0 | 59.4 | +14.3% | 3/6 | 46.2–72.0 |
| Bedroom 19:00 | 59 | 66.2 | 94.1 | +42.1% | 6/6 | 75.6–102.4 |
| Bath 19:00 | 59 | 71.9 | 93.4 | +29.8% | 6/6 | 84.7–107.5 |
| Hall 19:00 | 62 | 65.4 | 79.3 | +21.3% | 6/6 | 60.2–87.2 |
| Utility 19:00 | 66 | 75.7 | 81.3 | +7.4% | 4/6 | 44.6–100.2 |
| Living room 13:00 | 50 | 76.2 | 74.3 | -2.5% | 4/6 | 40.1–100.4 |
| Kitchen 13:00 | 52 | 53.7 | 54.3 | +1.0% | 1/6 | 30.1–69.9 |
| Office 13:00 | 65 | 66.4 | 68.1 | +2.5% | 3/6 | 0.5–92.2 |
| Garden 10:00 | 46 | 52.4 | 54.5 | +3.9% | 0/6 | 45.3–58.3 |

The original report measured one short run per view with other applications using about a third of the CPU. Its FPS baseline already included the snow fix. The archive rerun alone moved from Claude’s 43 to 67.1 FPS in the evening living room. The additional change to 77.1 FPS is the more useful comparison. Room visibility, active lights, and actor positions also varied. For example, Claude’s evening office drew 8.6 million triangles, while the archive median here was 5.0 million. Small differences are within the variation observed between runs.

## Rendering work

The columns show archive → combined. GPU time and CPU time spent rendering are separate per-frame measurements. Draws and triangles are final-frame counters for each interval, summarized by the median. The last column shows the single longest frame across all six samples.

| View | GPU ms | Render CPU ms | Draws | Million triangles | Worst frame ms |
|---|---:|---:|---:|---:|---:|
| Office 19:00 | 12.7 → 8.7 | 5.7 → 4.5 | 1,108 → 1,114 | 5.0 → 4.2 | 61.6 → 28.6 |
| Living room 19:00 | 12.7 → 10.1 | 4.6 → 4.8 | 1,417 → 1,404 | 11.0 → 9.9 | 48.7 → 45.7 |
| Kitchen 19:00 | 14.0 → 11.5 | 6.8 → 6.7 | 2,130 → 2,127 | 11.1 → 10.3 | 41.7 → 41.1 |
| Bedroom 19:00 | 9.6 → 7.0 | 4.0 → 3.2 | 1,036 → 1,037 | 3.5 → 3.5 | 36.0 → 38.5 |
| Bath 19:00 | 9.6 → 7.6 | 3.6 → 3.6 | 1,021 → 1,022 | 6.0 → 6.0 | 35.2 → 24.1 |
| Hall 19:00 | 12.8 → 9.5 | 4.5 → 4.7 | 1,170 → 1,381 | 8.2 → 9.2 | 72.5 → 54.9 |
| Utility 19:00 | 9.1 → 8.3 | 3.6 → 4.3 | 961 → 1,096 | 5.8 → 7.0 | 34.2 → 32.2 |
| Living room 13:00 | 10.5 → 9.6 | 3.7 → 4.5 | 1,290 → 1,286 | 9.0 → 8.3 | 65.0 → 94.6 |
| Kitchen 13:00 | 12.9 → 12.5 | 6.7 → 7.5 | 2,447 → 2,449 | 12.4 → 11.6 | 42.4 → 53.6 |
| Office 13:00 | 10.7 → 9.8 | 4.7 → 5.4 | 1,659 → 1,661 | 9.2 → 8.4 | 32.8 → 3806.9 |
| Garden 10:00 | 13.2 → 12.2 | 5.8 → 6.2 | 2,114 → 2,114 | 10.3 → 9.4 | 57.0 → 72.2 |

GPU time improved in all 11 medians. The daytime kitchen still drew about 2,449 calls and 11.6 million triangles, with a higher render CPU time than the control. The garden’s triangle count dropped while draw count stayed almost identical. The [second combined pass](../../build/joint26/results/gd_joined2.log) logged a Jolt job-limit warning. It recorded no frame longer than 94.6 ms in the timed windows. The [first pass](../../build/joint26/results/gd_joined.log) logged no specific error for the office hitch. Its affected sample contained only two frames.

## Resource use and startup

| Measurement | Claude | Archive rerun | Combined |
|---|---|---|---|
| Renderer video memory after the views | About 1.9 GB after snow fix | 1,771–1,772 MiB | 1,177 MiB |
| Of that, textures | About 1.35 GB | 1,289 MiB | 737 MiB |
| Peak Windows private memory in the two timed processes | 4.5 GB after snow fix, 8.4 GB as released | 4,283 / 4,327 MiB | 3,860 / 3,802 MiB |
| Peak working set | 2.5 GB after snow fix | 2,381 / 2,352 MiB | 2,494 / 2,431 MiB |
| Engine clock at benchmark entry | 73–80 s to ready after snow fix | 55.0 / 63.4 s | 53.4 / 63.2 s |
| Living room scripts per frame | 5.7 ms | 5.68 / 5.75 ms | 3.26 / 6.80 ms |
| Three shadow scripts per frame | 3.06 ms | 3.08 / 3.17 ms | 1.03 / 2.31 ms |

**GPU memory fell by about 594 MiB, or 34%.** The [tile test](../../build/joint26/results/gd_baker.log) measured 426 MiB of savings from BC7 alone. The total also reflects changes to MSAA, geometry and spare cats. The shadow scripts took 66% less time in the first pair and 27% less in the reverse pair. Total script time varied substantially. Windows private memory fell, while the physical working set rose slightly. Each process was sampled once a second.

The [first combined boot](../../build/joint26/results/gd_boot.log) took 87.84 s for all 127 steps. The [repeat](../../build/joint26/results/gd_reboot.log) took 63.46 s. The timed game entries in the table were close to the matching archive. This comparison does not establish a further startup speedup beyond the snow fix. The original 8.4 GB build was excluded to stay within the workstation’s memory budget.

## Integration checks

All 18 sessions completed. The snapshot contained [1,586 matching game files](../../build/joint26/results/manifest-check.txt), including uncommitted release files. The [script check](../../build/joint26/results/check.log) loaded all 582 project scripts. The temporary performance probes were added to the test copies after that check and excluded from the export. The separate “The Under” scene and its scripts and shaders arrived after the snapshot. These results cover the 18 optimization tasks and exclude that later work.

- [Eight headless suites](../../build/joint26/results/headless.txt) passed 252 assertions covering idle behavior, restart settings, shadow masks and movement, cache retention, rival cats and ghosts.
- [Rendered checks](../../build/joint26/results/rendered.txt) passed 91 assertions for texture packing, distance geometry and spare-cat mesh sharing. The sound test passed six checks and failed one. Both the [archive](../../build/joint26/results/gd_oldsound.log) and [combined game](../../build/joint26/results/gd_sound.log) requested six missing sounds in guest and plumber code.
- [Queue memory tests](../../build/joint26/results/t_turn.txt) passed 27 checks and [wrapper tests](../../build/joint26/results/t_wrappers.txt) passed 37 cases. The [exclusive live bench](../../build/joint26/results/live-piece.log) accepted a command, returned GPU counters and exited successfully.
- The [separate Windows export](../../build/joint26/results/win-engine.log) with compressed scripts passed five checks, including movement and pushing a mug off a table. It measured 59 FPS at 1280 × 720 during a four-second gameplay sample and [exited with code 0](../../build/joint26/results/win-exit.txt). This is a different scene and resolution from the comparison. The existing release was untouched.
- Both the [archive boot](../../build/joint26/results/gd_baseboot.log) and combined boots logged light/geometry cleanup errors after the success marker. The renderer also reported one leaked storage buffer on both builds and in the packaged game. The new mesh code produced a Godot deprecation warning for `SurfaceTool.generate_lod()`.

### Moving shadows

The [combined shadow test](../../build/joint26/results/gd_shadowwalk.log) passed 31 checks and failed three. The evening route averaged 869 draws and 6.3 million triangles, within its limits of 1,100 and 11 million. The bot missed three waypoints, which limits the route coverage. The failures are still open.

- **Bowl after a 2 mm push.** The [motion-only trace](../../build/joint26/results/gd_observed.log) showed the bowl’s own shadow active from frame 2 through frame 12. The bowl rested at frame 12 and returned to shared shadows at frame 13. The old assertion waits for 10 mm of movement or 60 frames, plus two more frames. It saw the shared state and failed. The [archive trace](../../build/joint26/results/gd_basewalk.log) still showed a separate shadow at frame 60 and passed. A [previous 2 mm failure](open_faults.md) predates this pass. Check actual movement and eventual rest separately before changing rendering behavior.
- **Living room at 19:00.** The test reported 2,883 and 2,889 draws on the combined game and 2,806 and 2,814 on the archive. The [separate draw run](../../build/joint26/results/gd_views.log) passed 27 of 28 checks. View 1 dropped to 1,330, but view 0 reported 2,862. The test adds independent maxima of 1,179 visible and 1,683 shadow draws. The largest simultaneous total was 1,030 + 1,683 = **2,713**. That frame exceeded the budget even after correcting for the counting method. The trace shows rooms being released over those frames. The isolated run disabled Robin’s mind as in the documented draw test, so its result does not isolate a single cause.

## What to check next

1. Reproduce the daytime office hitch with a frame trace. The draw counts during the affected sample were similar to other office samples. Neither a GPU stall nor a script stall has been established.
2. For the kitchen and garden, capture the CPU drawing cost and shadow passes on the same frame. At 13:00 the kitchen has only about 51 draws of headroom at the median. Garden view GPU time dropped, but CPU rendering rose from 5.8 to 6.2 ms.
3. Record shadow ownership during actual motion and check re-entry after rest separately. Measure simultaneous visible and shadow draws through room transitions, then measure again after all departing rooms have been released.
4. Correct the six visitor sound references and investigate renderer and audio resource cleanup separately from performance.

## How to reproduce the comparison

The two private project copies are in [build/joint26](../../build/joint26/). The control came from [the release source archive](../../build/archive/Housecat-source-20261226.zip) with only the zero `SSS_STRENGTH` assignment removed from game code. The original checker was used on that copy because its Low preset still uses FSR 2. The new checker was used on the combined source. The gameplay tests ran with a disposable profile seeded only with generated caches, dummy audio, fresh defaults and shared queue locks. No saved games or player settings were copied.

The original live room script was unavailable. The [first probe](../../build/joint26/game/tests/t_joint26.gd) uses `t_rooms.VIEWS[room][1]`, brings the cat and Robin into view, and reproduces Claude’s garden placement. The [repeat](../../build/joint26/game/tests/t_repeat26.gd) counts each timed frame and pipeline changes. Within each round the same probe ran on both builds. The order was [archive A](../../build/joint26/results/gd_before.log), [combined A](../../build/joint26/results/gd_joined.log), [combined B](../../build/joint26/results/gd_joined2.log), [archive B](../../build/joint26/results/gd_before2.log). Each process measured the garden three times for 3 s, then ten indoor views three times for 1.6 s per view. The CSV reports frame counts and 95th percentiles only for round B, which collected durations inside the timed loop.

Use Git Bash in either staged project with `APPDATA` set to a private profile, `TURNS_DIR` pointed to the shared queue and `SHOT_DIR` set to a new results folder. Run one process at a time. Keep the renderer uncapped during measurements, with no fixed-step or headless flags. Use a unique tag and side name for each copy.

```bash
QUIET=1 TAG=repeat bash tools/gd.sh 720 --resolution 2560x1440 --audio-driver Dummy -- --auto=t_repeat26 --fresh --ui --mind --side_name=repeat
```

High used full resolution on both builds. The archive used 4× MSAA and soft filter 3, the combined game 2× MSAA and filter 2. This is a comparison of the complete preset changes as well as the code changes. Screenshots are available for the [office](../../build/joint26/results/joined_office.jpg), [living room](../../build/joint26/results/joined_living.jpg), [kitchen](../../build/joint26/results/joined_kitchen.jpg) and [garden](../../build/joint26/results/joined_garden.jpg). The build directory holds local test evidence and is ignored by Git.
