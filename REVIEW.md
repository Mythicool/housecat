# Housecat code review

**I would hold the next release until save recovery and build verification are fixed.** A fresh process replaced two copies of a day-nine life with day one. The Windows exporter also reported success after a simulated failure and labeled an old executable with a new revision.

Reviewed on 25 December 2026. The desktop snapshot was taken from `main` at `6799bff` with local porch, door and visitor work in progress. The browser snapshot is the separate `browser` worktree at `fe2294e`. The desktop and browser versions use identical `save.gd` and `sim.gd` files. I reproduced the save failure on desktop. The [H5 brief](docs/briefs/H5.md) deliberately keeps the visitor module out of normal startup. Its type error blocks the full desktop script check, while the registered game can still start.

## High priority

### 1. Loading a damaged save can destroy the good backup

[save.gd lines 11–42](game/src/sim/save.gd#L11) · [sim.gd lines 80–89](game/src/sim/sim.gd#L80) and [124–150](game/src/sim/sim.gd#L124) · Both versions

I wrote two valid day-nine saves with 1,234 points, then changed only the primary file’s `stats` field to `null`. The JSON still parsed and its version was valid. `Save.read()` selected it. `_unpack()` failed at `stats.merge()`, and `wake_up()` continued into the morning and save routines with partially initialized state. **Both files ended at day one with zero points.** The existing truncated-JSON test passes because that file fails much earlier. [Fresh-process log](build/review-snapshot/logs/t_review_fresh.log#L5)

Validate each candidate into temporary state before applying it. Accept absent optional keys from older saves, but reject present values of the wrong type. Try the next candidate on failure. Make loading return an explicit success result and inhibit all writes during restoration. Preserve the last good file until the replacement passes the same validation. Add this regression alongside [the existing corruption test](game/tests/t_sim.gd#L158).

### 2. Leaving the game silently discards progress when saving fails

[sim.gd lines 98–108 and 161–168](game/src/sim/sim.gd#L98) · [ui.gd lines 154–162](game/src/ui/ui.gd#L154) · [pages.gd line 93](game/src/ui/pages.gd#L93) · [web_page.gd lines 43–46](browser/game/src/core/web_page.gd#L43)

With an unavailable destination, `keep()` returned false and no file was written. `leave()` discarded that result. The pause menu promises a save, then quits unconditionally. Autosave and the browser hide handler also ignore the failure. The test exercised the failed write and return value. The quit path was traced in source. [Failure log](build/review-snapshot/logs/t_review.log#L20)

Return the outcome from `leave()`. For an active life, keep the menu open on failure and offer retry or explicit exit without saving. Route window-close requests through the same decision. Surface failed autosaves while the player can still act and retry later. Check the intermediate backup and rename operations in `Save.write()` too.

### 3. Failed checks and Windows exports return success

[check.sh lines 7–11](tools/check.sh#L7) · [gd.sh lines 26–38](tools/gd.sh#L26) · [export.sh lines 5–11](tools/export.sh#L5) · [play_build.sh](tools/play_build.sh#L5)

The scripts finish with cleanup or display commands that replace the original exit status. A Git Bash fixture ran the copied wrappers with failing substitutes for the engine and archive steps. Both test wrappers returned **0** for `RESULT BAD`. The exporter printed exit 7, returned **0**, left the previous executable in place and wrote the new revision into `version.txt`. This can make `export.sh && play_build.sh` test the previous build. The test desk partly mitigates this by [checking the output itself](tools/desk_run.sh#L33). [Fixture log](build/review-snapshot/logs/wrappers.txt)

Save each status before formatting or cleanup, fail on timeout and script errors, and require the expected success marker for finite tests. Export to a fresh staging directory, validate the new executable, then promote it with the matching version file. Capture the source revision once and use it for both the archive and label. Preserve the previous release on failure.

### 4. The visitor code fails to compile

[plumber.gd line 373](game/src/goat/visitors/plumber.gd#L373) · [cat.gd lines 229–237](game/src/cat/cat.gd#L229) and [445–446](game/src/cat/cat.gd#L445) · [goat/boot.gd line 16](game/src/goat/boot.gd#L16) · Desktop work in progress

Two independent imports reproduced the same failure. `c.look(he.mouth, {"pupil": 0.8})` passes a node to a parameter typed as `StringName`. The first argument identifies the owner of a facial override. The method-existence check cannot make that call type-correct. This breaks the visitor dependency chain. The full check found one failing script among 475. [Compiler output](build/review-snapshot/logs/t_check.log#L3)

Use a stable owner such as `&"plumber"` and remove that override with an empty dictionary after the reaction, including cancellation. Use `attention` separately if the cat should look at the caller. Keep the registration decision separate. Exercise visits in a copy with the feature enabled before adding it to `PARTS`.

## Gameplay and persistence · Medium priority

### 5. Resuming just before 06:30 can skip the whole morning

[ui.gd lines 108–125](game/src/ui/ui.gd#L108) · [clock.gd lines 15–31](game/src/core/clock.gd#L15) · [director.gd lines 34–47](game/src/sim/director.gd#L34) · [sim.gd lines 170–194](game/src/sim/sim.gd#L170) · Both versions

The title transition advances time for half a second before play starts. The director ignores that interval and initializes its previous time after the boundary. In the actual UI test, a day-two save at 6.496 hours opened past 6.5. The clock recorded day two, while the simulation still had day one and issued no new wishes. The clock’s `Bus.morning` and the director’s separate morning event disagreed. [UI reproduction](build/review-snapshot/logs/t_review_world.log#L34)

Use one idempotent morning handler keyed by day. Keep simulated time frozen during the transition or seed the director from the restored hour and process any crossings. Exercise both sides of dawn, bedtime and midnight, including a routine resume later the same day.

### 6. Completing a wish changes the score for a single accident

[props.gd lines 168–190](game/src/props/props.gd#L168) · [wishes.gd lines 108–113](game/src/sim/wishes.gd#L108) · [sim.gd lines 105–108 and 211–223](game/src/sim/sim.gd#L105) · [mischief.gd lines 92–125](game/src/sim/mischief.gd#L92) · Both versions

A slow-pushed mug finishes the first-day slow-push wish as soon as the fall is emitted. The synchronous wish handler saves, which settles the pending score before the break event can join it. I sent the fall and break events for one test mug in the order used by `Props._hit()`. That mug produced 24 points for falling, then 60 for breaking. It counted as two objects and two chain steps. The [ordinary mug test](game/tests/t_sim.gd#L89) lacks the slow-push condition. [Event trace](build/review-snapshot/logs/t_review.log#L4)

Request a save on wish completion and flush it after the 0.35-second scoring window closes. Keep explicit settlement for exit and end of day. Assert one object, sticker and chain step while both wishes still complete.

### 7. Rejected pet-camera clips accumulate on disk

[pet_eye.gd lines 148–159](game/src/goat/replay/pet_eye.gd#L148) · [pet_cams.gd lines 343–372](game/src/goat/replay/pet_cams.gd#L343), [381–399](game/src/goat/replay/pet_cams.gd#L381) and [437–441](game/src/goat/replay/pet_cams.gd#L437) · Desktop

Every completed readback writes a JPEG before the selection callback runs. Lower-weight clips become `_maybe`. Replacing or clearing that reference leaves the file outside the six-film retention list. With synthetic pixels supplied to the real encoder, two unpromoted candidates left two JPEGs after morning cleanup and zero films in the save. [Disk check](build/review-snapshot/logs/t_review.log#L23)

Write only when a film is promoted, or explicitly dispose of each rejected and expired candidate. Prevent late callbacks from repopulating a cleared day. Count the directory after many rejected clips, a promotion, a day change and a restart.

### 8. The snowman uses fallback boxes for its head and nose

[prop_looks.gd lines 34–42 and 99–104](game/src/props/prop_looks.gd#L34) · [prop_kinds.gd lines 68–84](game/src/props/prop_kinds.gd#L68) · [snow_shapes.gd lines 4–12](game/src/goat/porch/snow_shapes.gd#L4) · [snowman.gd lines 221–229](game/src/goat/porch/snowman.gd#L221) · Desktop work in progress

The [rendered porch](build/review-snapshot/shots/review_head.jpg) shows the hat and coal face floating above the scarf. The [close-up](build/review-snapshot/shots/review_detail.jpg) shows an orange cube for the nose. The shape builder exists but never gets called. Neither kind has a physics entry. The running game reported a 6 cm cube with plastic physics for the intended 27 cm head. The carrot lacks the carry flag, so [ordinary mouth selection](game/src/cat/cat_mouth.gd#L129) skips it after a drop. The special stealing action calls `_grab()` directly and can hide that defect. [Boot warnings](build/review-snapshot/logs/t_boot.log#L8) · [Live object measurements](build/review-snapshot/logs/t_review_world.log#L36)

Register the existing builder and both kinds together. Use the intended head collision and a carryable carrot. Exercise steal, drop, retrieve and roll through the usual controls. Fail a boot check for unknown prop kinds that are part of the shipped house.

### 9. Walking away freezes indoor melting and icicle regrowth

[porch.gd lines 245–270](game/src/goat/porch/porch.gd#L245) · [snowman.gd lines 394–411](game/src/goat/porch/snowman.gd#L394) · [icicles.gd lines 141–161](game/src/goat/porch/icicles.gd#L141) · Desktop work in progress

The porch disables its physics loop when the cat is far away, dry and the door is closed. It omits loose snow and ice from the decision. I placed a detached head indoors, advanced its melt timer to 25.9 of 26 seconds and shortened a broken icicle’s wait. Neither advanced over 65 frames away. Both progressed when the cat returned. [Near and far comparison](build/review-snapshot/logs/t_review_world.log#L38)

Track elapsed unpaused game time for these states independently of proximity. Keep collision and drawing work local. Test that a head melts exactly once while the cat is in another room and that return restores the correct ice size.

## Browser-specific findings · Medium priority

### 10. A failure during optional shader preparation can block startup indefinitely

[warm.js lines 37–63](browser/web/warm.js#L37) · [main.gd lines 48–50](browser/game/src/main.gd#L48)

After the manifest is parsed, `warm.all` is positive. If program construction throws before the completion loop, the catch logs a warning and resolves with `done < all`. Godot waits on that condition every frame. The Node test used the real loader and the exact wait expression with a mock WebGL implementation. Normal and missing-manifest cases released the wait. An injected allocation failure left it true after the warm-up promise resolved. [Browser fault tests](build/review-snapshot/logs/browser.txt#L1)

Track completion independently of counters. Set a terminal success or failure state in `finally`, bound the wait, and allow Godot to compile on demand. Release any partial programs. Test a failed allocation and a compiler that never signals completion.

### 11. Browser cameras cannot create new films on the configured renderer

[world.gd lines 35–36](browser/game/src/core/world.gd#L35) · [pet_eye.gd lines 117–123](browser/game/src/goat/replay/pet_eye.gd#L117) · [pet_cams.gd lines 343–357](browser/game/src/goat/replay/pet_cams.gd#L343) · [television.gd lines 43–49](browser/game/src/props/set/television.gd#L43)

The browser game defines `World.web` by the absence of a rendering device. The only pet-camera readback path immediately returns false in exactly that case. It never delivers a frame to the callback that keeps the film. The TV interaction requires a nonempty list. This is a source-level incompatibility. Existing films and the separate live replay feature are different paths.

Add a bounded compatibility readback for selected moments, or disable capture and dependent features explicitly if the cost is prohibitive. Exercise a real high-value capture, TV playback and reload in the Web export. The current [browser smoke test](browser/game/tests/t_browser.gd#L6) checks other systems.

### 12. Missing pointer lock prevents even the compatibility message

[page.js lines 112–117 and 149–163](browser/web/page.js#L112)

The bootstrap calls `.bind()` on both pointer-lock methods before testing WebGL or input capabilities. With the pointer APIs absent, the real script threw before displaying its fallback. The same fixture with pointer lock present reached the expected unsupported-WebGL message. [Browser fault tests](build/review-snapshot/logs/browser.txt#L5)

Check both methods first, then install the hooks only if supported. Allow the keyboard, gamepad and unsupported-device paths to initialize on their own. Cover this combination with a lightweight page startup test.

## Test and release reliability · Medium priority

### 13. Two legacy-save assertions mistake the snowman’s parts for leaked items

[t_days.gd lines 86–94](game/tests/t_days.gd#L86) · [t_chaos.gd line 311](game/tests/t_chaos.gd#L311) · [snowman.gd lines 197–205 and 221–229](game/src/goat/porch/snowman.gd#L197)

The legacy life loaded at the expected time and score. Both cleanup assertions then failed on the head, hat and carrot. The shared check regards every nonempty `claimed_by` as a leak, including the three intended attachments. [Legacy-save log](build/review-snapshot/logs/t_days.log#L33)

Compare with the intended live owners by instance. Allow only the current snowman’s correctly attached parts. A detached part with a stale claim or a duplicate from an earlier reset should still fail. Check both the intact and dismantled states.

### 14. A named Web export smoke-tests the default build

[export_web.sh lines 7 and 37–40](browser/tools/export_web.sh#L7) · [browser.mjs lines 7–11](browser/tools/browser.mjs#L7)

With `NAME=_try` and testing enabled, output goes into `build/web_try`. The call to `browser.sh` omits `--dir`, so the runner serves `build/web`. A previous release can therefore pass for the candidate. This was traced in source. Pass `--dir="$O"` and assert the served version matches the revision being built.

### 15. An uncaught browser exception can leave the test green

[browser.mjs lines 33–40](browser/tools/browser.mjs#L33) and [67–69](browser/tools/browser.mjs#L67) · [bench.gd lines 44–45](browser/game/tests/bench.gd#L44)

The real Chrome run reported 14 passing assertions. The next message was an uncaught `TypeError` in `SampleNode._pause` reading `currentTime` on null. The process exited with status 0. The runner prints page exceptions but only changes its result for specific failures such as a bad `RESULT`, failed step or crash. The timing points to audio teardown just after the bench requests quit. I did not reproduce an audio failure during play. [Chrome log](build/review-snapshot/logs/chrome.txt#L30)

Record uncaught exceptions separately, monitor through shutdown and fail the run on unexpected exceptions. Check the same sound sequence with and without quitting. If an engine shutdown error is confirmed harmless, limit any exception to that exact signature and phase.

## Resource cleanup · Low priority

### 16. Each snowman creates one physics body it never frees

[snowman.gd line 29](game/src/goat/porch/snowman.gd#L29) and [lines 76–96](game/src/goat/porch/snowman.gd#L76) · [porch.gd lines 210–211](game/src/goat/porch/porch.gd#L210) · Desktop work in progress

The field initializer allocates a `StaticBody3D`. On entering the scene, `_ready()` creates a second body, replaces the first reference and adds only the second one as a child. The first remains outside the scene tree. The [native run](build/review-snapshot/shots/gd_render_review.log#L34) reported one leaked Jolt body at shutdown. A [focused test](build/review-snapshot/probes/t_review_body.gd) skipped mesh and prop construction but kept the real field initialization and `_ready()`. [After freeing three snowmen](build/review-snapshot/shots/gd_review_body.log), all three original bodies survived without parents and all three attached bodies were gone. The test then freed the extra bodies. This is one leak per snowman instance. A daily reset reuses the same instance.

Declare `var _solid: StaticBody3D` without constructing it. Allocate the specialized body once in `_ready()`. Check that the body is parented and that no body survives the owner.

## Architecture and repair order

The [boot sequence](game/src/main.gd#L32) lets tests load just the modules they need. It also explains how startup can succeed while an unregistered script fails to compile. Keep both checks. For procedural content, add a check that every requested prop has a shape and physics definition. Otherwise a missing registration can pass a gameplay test with a box in place of the intended object.

The [event bus](game/src/core/bus.gd#L9) is a useful way to keep interactions independent. I counted 127 desktop runtime scripts referencing it. Nineteen scripts subscribe directly to `Bus.morning`, including [pet cameras](game/src/goat/replay/pet_cams.gd#L132). [The simulation](game/src/sim/sim.gd#L45) instead listens for the director’s separate event. That allows replay cleanup to start a new day while the wish list remains on yesterday. Add one test that checks the clock, wishes, saved day and replay list together across that boundary.

1. Protect the last good life and expose save failures. Add recovery tests for valid JSON with invalid field types and an unavailable destination.
2. Make the command-line checks trustworthy, repair the visitor compile error and correct the three legitimate prop claims in the cleanup test. Run a full script check as well as the ordinary boot.
3. Give one owner responsibility for the morning boundary and for flushing a completed scoring group. Re-run the slow mug and dawn tests in both versions.
4. Register the snow pieces, decouple timers from visibility and bound replay storage. Add a browser-specific capture check and make optional startup work fail safely.

The main snapshot has 403 runtime scripts, 72 test and helper scripts and 156 shader files. Of the runtime scripts, 27 exceed the project’s approximate 500-line guideline. The largest is [visitor_night.gd](game/src/goat/visitor/visitor_night.gd) at roughly 1,500 lines. The browser worktree has 392 runtime scripts, 69 of which differ from or are absent in the desktop snapshot. Those differences reach every major module, including 15 scripts in `goat`, 10 in `house` and 9 in `cat`. Focus shared regression tests on save data, scheduling and input. Keep platform differences near the renderer, audio and storage adapters.

## What I checked

I compared the code with [the design](docs/DESIGN.md) and [architecture](docs/ARCHITECTURE.md), followed the state and event paths behind the findings, and ran Godot 4.7.2 against isolated source copies. A scan of literal script, shader and scene references found 139 distinct desktop targets and 136 browser targets, all present. Dynamic loading and the manual registries still need runtime coverage. Each platform had its own full script check. Runtime scenarios were selected by risk.

| Check | Result in the reviewed snapshot |
| --- | --- |
| Desktop and browser script loading | [Desktop](build/review-snapshot/logs/t_check.log) checked 475 and flagged the plumber. [Browser](build/review-snapshot/logs/web_t_check.log) checked all 465 without a failure. |
| Desktop startup | [Boot](build/review-snapshot/logs/t_boot.log) finished 116 steps and passed. It warned about both snowman pieces. |
| Simulation, menus and doors | [Rules, day and save](build/review-snapshot/logs/t_sim.log) passed 28 assertions. [Selected UI flows](build/review-snapshot/logs/t_ui.log) passed 8. [Doors](build/review-snapshot/logs/t_doors.log) passed 30 across two rounds. |
| Save compatibility and visitors | [Old saves](build/review-snapshot/logs/t_days.log) passed 6 and failed 2 on prop claims. [Visitors](build/review-snapshot/logs/t_visitors.log) failed the module presence check with the compile error. No actual visit ran. |
| Porch | All 19 scenarios completed across two runs. [The first 8](build/review-snapshot/logs/t_porch.log) logged 50 passes including setup before a 300-second timeout during `ball`. [The remaining 11](build/review-snapshot/logs/t_porch@remaining.log) restarted at `ball` and passed 95 assertions including setup. Neither run logged a failed assertion. |
| Review tests | The [four headless Godot probes](build/review-snapshot/probes/) had 11 passing and 11 failing assertions. Each failure tests the desired behavior described above. The [browser fault tests](build/review-snapshot/logs/browser.txt) passed 4 and failed 2. The [shell fixture](build/review-snapshot/logs/wrappers.txt) reproduced 3 incorrect success codes. |
| Desktop rendering | [Vulkan Forward+](build/review-snapshot/shots/gd_render_review.log) ran on a Radeon RX 6800 XT. The [room](build/review-snapshot/shots/review_game.jpg) rendered and the porch existence check passed. Inspection of the actual images revealed finding 8. |
| Chrome on localhost | The [export at fe2294e](build/review-snapshot/browser/build/web/version.txt) prepared 107 of 107 shaders. All 14 assertions passed. [The log](build/review-snapshot/logs/chrome.txt) also shows the subsequent exception in finding 15. [Rendered game](build/review-snapshot/browser/shots/review/review.jpg) |

**Performance.** Both samples used 1280 × 720 on a busy workstation. The desktop view averaged 41 fps over three seconds, with a longest frame of 49.4 ms and 1,768 draws. Verify [the 60 fps desktop target](docs/ARCHITECTURE.md#L107) separately at 2560 × 1440, quality 2, in a quiet run. Chrome reported 48 fps in the active view, 59 with the scene paused and 60 with 3D disabled. Its longest active frame was 97 ms. This sample meets [the browser brief’s 30 fps and 200 ms goals](browser/docs/briefs/W4.md#L11). The difference between active and paused play makes physics and active scripts worth profiling. The views and renderers differed, so these numbers cannot rank the two versions.

**Limits.** I used disposable saves and a separate Chrome profile. The headless renderer logged a dummy texture read at [kitchen_parts.gd line 367](game/src/house/furniture/kitchen_parts.gd#L367). It did not recur in the native rendered run. Some tests also emitted resource warnings at exit. The first editor import reported a settings write warning. A [separate clean check](build/review-snapshot/logs/check_native.txt) reproduced the plumber error without that warning. The save recovery failure used real, readable files. The Windows export failure used a substitute engine. I did not rebuild or run the packaged Windows executable, deploy a build, verify audio by ear or run every long-duration simulation.

The full review copies and [reproduction instructions](build/review-snapshot/HANDOFF.md) are under `build/review-snapshot`. A separate `build/housecat-review.zip` preserves this report, the cited files and the evidence. It contains selected source files, so use the workspace copies to run tests. The log and image links are local evidence and will disappear if that directory is cleaned. Other sessions continued to edit the desktop cat artwork and portrait test during the review. The findings refer to the snapshot. No game code, player data or release files were changed by this review.
