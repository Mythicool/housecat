# Codex: bug hunt in J1 and G0b (2026-12-24, commit e28577c)

Nine findings, not yet checked against the code by us.

Reviewed `e28577c`, including the ten earlier repairs. No files changed; no runtime tests run. Line numbers refer to that commit.

1. **Annoying — [game/src/human/human.gd:619] — Robin can take a claimed item.**

   Pick up an item just as Robin closes their fingers around it. Both the mouth and Robin’s hand can then control it.

   Robin checks `carried` at line 611, waits 0.22 seconds, then calls `hands.grab()` without checking again. A mouth or spell claim made during that wait is ignored.

   Immediately before `hands.grab()`:

   ```gdscript
   if not is_instance_valid(thing) or thing.carried or thing.is_broken:
       let_go(_with)
       grip(_with, -1.0)
       _give_up.call_deferred()
       return
   ```

2. **Annoying — [game/src/sim/sim.gd:100] — Quitting from pause still loses wish progress.**

   Make a qualifying run, pause before it banks, then quit. The points and record survive, but progress toward the run and lifetime-points wishes does not.

   `leave()` now finishes the run, but `Wishes.hear()` rejects every event while `World.state != &"playing"`. Dares received an exception; wishes did not.

   Replace the body of `leave()`:

   ```gdscript
   var previous := World.state
   World.state = &"playing"
   if alive: close_day()
   World.state = previous
   keep()
   ```

3. **Annoying (needs a test) — [game/src/human/mind.gd:197] — Freeing an external scene’s owner can stall Robin.**

   Trigger a registered scene whose owning Node disappears while its function awaits a scene step. Robin can remain assigned to that dead scene until the watchdog expires—75 seconds by default.

   Callable validity is checked only before starting. `_watch()` never checks whether the running external scene still has an owner.

   After the null check in `_watch()`:

   ```gdscript
   if World.scenes.has(scene.id):
       var run: Callable = World.scenes[scene.id]
       if not run.is_valid():
           _cancel()
           human.stop()
           return
   ```

4. **Annoying — [game/src/human/mind.gd:142] — Duplicate registration can replace Robin’s existing behaviour.**

   With two packages registering the same scene name, triggering it runs only the second package. Registering `vet` also replaces the built-in vet scene despite printing an error.

   `push_error()` does not stop execution, and `_run()` prefers `World.scenes` over built-ins.

   Replace the existing registration guard:

   ```gdscript
   if World.scenes.has(called) or called in MindSlapstick.ALL or called in MindEvents.ALL:
       push_error("Robin has a scene %s already" % called)
       return
   ```

5. **Annoying (needs a test) — [game/src/goat/toys/sled.gd:233] — The box overrides doors Robin is holding.**

   Paddle near a partly open door while Robin closes it or holds it still for the cat. The box commands it to open at speed 4, potentially producing repeated reversals or pushing the box.

   `_through_door()` checks distance and opening speed, but neither Robin’s active door nor an existing movement goal. Negative closing speeds pass its guard.

   Inside the door loop, before `open_to()`:

   ```gdscript
   var h := World.human as Human
   if h and h.trip and h.trip._door == d: continue
   if d._goal >= 0.0: continue
   ```

6. **Annoying (needs a test) — [game/src/goat/toys/sled.gd:352] — A wedged box can fail to perform its escape jerk.**

   Hold straight forward while the box is blocked. Its stuck timer can repeatedly reset even though the box makes no progress.

   The timer measures `flat` **after** adding propulsion. At 60 Hz, a full stroke adds up to 0.25 m/s, exceeding the 0.22 threshold every 0.37 seconds—before the required half-second can accumulate.

   Remove that timer assignment and calculate it before adding steering or propulsion:

   ```gdscript
   var actual := Vector2(s.linear_velocity.x, s.linear_velocity.z).length()
   var stuck := grounded > 0 and actual < 0.22 and absf(s.angular_velocity.y) < 0.6
   _jam = _jam + dt if rider and _rowing and stuck else 0.0
   ```

7. **Annoying — [game/src/cat/cat_float.gd:101] — Leaving a float erases the next launch’s spin.**

   While floating, receive a launch with spin. The cat travels along the launch but loses its supplied rotation and associated turns.

   `CatStunt.launch()` sets the new spin immediately. On the next physics tick, `floating.check()` ends the old float and calls `spin.let_go()`, which sets that new spin’s pace to zero.

   End the previous float at the start of `CatStunt.launch()`, before applying the launch:

   ```gdscript
   if not cat.floating.how.is_empty():
       cat.floating._over()
   ```

8. **Annoying — [game/src/cat/cat_leap.gd:210] — Aimed jumps can hit doors without sending `hit_wall`.**

   Make an aimed jump as a door moves into its path. The jump is interrupted, but effects listening for a wall hit receive nothing.

   `_fly()` detects the obstruction and reverses horizontal velocity without reporting it. Wall reporting exists in free fall, floating and limp movement; this jump branch bypasses it.

   Before `fall()` in that branch, report the swept contact:

   ```gdscript
   var hit := cat.move_and_collide(p - cat.global_position, true)
   if hit and CatStunt.is_wall(hit.get_collider()):
       var n := hit.get_normal()
       if absf(n.y) < 0.5:
           cat.stunt.meet_wall(n, -v.dot(n))
   ```

9. **Small — [game/src/ui/run_strip.gd:127] — Growing trick names can overflow an upper paper row.**

   Chain enough quick actions to move a trick into a nearly full upper row, then upgrade it—for example, from “Backflip” to “Double backflip.” That row can extend beyond the paper.

   `grow()` changes the word’s width, but `_fit()` only wraps the bottom row. Existing upper rows are positioned again without checking their new widths.

   Rebuild the rows from the retained words at the start of `_fit()`:

   ```gdscript
   _rows = [[]]
   _low.assign(_words)
   ```