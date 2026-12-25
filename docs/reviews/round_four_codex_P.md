# Codex (GPT-6-Astra): teeth, toys, charms and the screen (P1, P2, P5), 2026-12-24 19:30

Check each finding against the code before you repair it, and prove the repair with a check that was red before.

Read-only review. No files changed; no game or tests started. Each finding was checked twice against the current code.

1. **Annoying — a queued box entry can cancel a jump (needs a test).** [game/src/goat/toys/sled.gd:62](<F:/CLAUDE PROJECTS/housecat/game/src/goat/toys/sled.gd:62>)

   Press use to enter a box, then jump just as the entry finishes. `Nest.tick()` queues `mount()`, but `Cat._physics_process()` handles the buffered jump before that deferred call runs. `mount()` rejects only carried cats, so it can replace the new jump with `RIDE` while the cat remains within the box.

   Add this guard at the start of `mount()`; its landing callback already mounts after landing:
   ```gdscript
   if not is_instance_valid(cat) or not cat.listening():
       return
   if cat.mode != Cat.Mode.GROUND:
       return
   ```
   Test: press jump on the tick when `Nest.time` reaches 0.10; assert the deferred call does not replace the jump with `RIDE`.

2. **Annoying — merely approaching a moving box can lose its saved position.** [game/src/goat/toys/sled.gd:51](<F:/CLAUDE PROJECTS/housecat/game/src/goat/toys/sled.gd:51>)

   Push the hall box elsewhere, approach it as it slows below 0.35 m/s, then save and reload. The hint search calls `Nest.can()`, which freezes the box with `_sleep()` without updating `_good`. `ToyBody.pack()` saves `_good`, so this newly resting box reloads at its previous resting place, possibly home. The normal settling path updates `_good` and calls `_rested()`; this shortcut bypasses both.

   Replace the direct sleep call with:
   ```gdscript
   sled._good = sled.global_transform
   sled._sleep()
   sled._rested()
   ```

3. **Annoying — a charm preview can fade or stop another sound (needs a test).** [game/src/goat/charms/charms.gd:169](<F:/CLAUDE PROJECTS/housecat/game/src/goat/charms/charms.gd:169>)

   Change charms during a noisy collision, or pause during the preview and resume. `_taste()` retains a pooled sound player and later changes its volume and stops it. `Sfx._free()` can give that player to a louder sound before the tween finishes; pausing also suspends the tween while `Sfx` keeps advancing. The delayed cleanup then acts on the replacement sound.

   Use an owned sound handle instead of a pooled player:
   ```gdscript
   var h := Sfx.loop_at(n[0], cat.global_position + Vector3.UP * 0.2,
       n[2], n[1])
   get_tree().create_timer(TASTE).timeout.connect(
       func() -> void: Sfx.stop(h, 0.06))
   ```
   Test: start a preview, reuse its player for another clip, then advance past 0.21 seconds; assert the replacement clip remains playing at its intended volume.

4. **Annoying — an old phone answers a different phone’s call.** [game/src/goat/secrets/mum.gd:66](<F:/CLAUDE PROJECTS/housecat/game/src/goat/secrets/mum.gd:66>)

   Answer the kitchen phone, leave it on the floor, and wait until Mum calls another phone on a later day. Press use beside the old phone: it offers “Answer the phone” and answers the distant one. `_off()` leaves the `Answer` node attached, while `Answer.can()` checks the global ringing state without checking which phone owns the call.

   Add identity checks in both `can()` and `tick()`:
   ```gdscript
   if MumCalls.now == null or MumCalls.now.phone != get_parent():
       return false
   ```

5. **Annoying — staying on the angry robot does not complete its dare.** [game/src/goat/tricks/dares.gd:146](<F:/CLAUDE PROJECTS/housecat/game/src/goat/tricks/dares.gd:146>)

   Follow “Stay on the angry robot until it is over” and remain aboard until it calms down: the dare stays open. It requires `"Rodeo"`, which `RobotVac.get_off()` emits for jumping away near a bump. Staying aboard emits `"Held on"` after eight seconds and nothing at natural completion. Jumping off early can therefore win the stay-aboard dare.

   Emit a separate result in `_rage()` when its timer expires, before `calm()`, and match that result:
   ```gdscript
   if on:
       Bus.trick.emit(&"robot", "Rage survived", 50, c.global_position)
   ```
   ```gdscript
   "rodeo": return what == &"trick" and id == &"robot" and more.words == "Rage survived"
   ```

6. **Annoying — loading another life keeps the previous life’s dare counters.** [game/src/goat/tricks/dares.gd:189](<F:/CLAUDE PROJECTS/housecat/game/src/goat/tricks/dares.gd:189>)

   Load a life into the existing scene after launches, slips or spills. `unpack()` replaces only `done` and `open`; `_thrown`, `_log`, `_lakes` and the flight counters remain. For example, two launch sources from before loading can combine with one afterwards to complete “three different things in one run,” even though `Tricks.unpack()` cleared that run. Old puddle locations can also qualify a new slip.

   Clear transient evidence before loading the saved dare lists:
   ```gdscript
   _log.clear(); _lakes.clear(); _towed.clear()
   _thrown.clear()
   _launched = &""; _slid_in = &""
   _flips = 0; _bounces = 0
   _high = -1e9; _up = false
   ```