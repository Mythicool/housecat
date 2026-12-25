# Codex (GPT-6-Astra): the man in the chimney (H1), 2026-12-24 19:31

Check each finding against the code before you repair it, and prove the repair with a check that was red before.

Read-only review of the current files. No files changed; no game or tests started.

1. **Breaks the game — Robin can prevent the visit by keeping hold of the cat.** [visitor_robin.gd:25](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_robin.gd:25>)

   Be carried by Robin at 21:00, then do nothing. The visitor scene interrupts Robin’s previous scene and sends Robin to bed without releasing the cat. `_sim_free()` rejects `CARRIED`, while Robin’s night loop waits for the visit to finish; the visit cannot start.

   Before `_evening()` or going to bed:
   ```gdscript
   await s.empty_hands()
   if s.over: return
   if s.human.hands.cat_on_arm:
       s.human.hands.free_cat()
   ```

2. **Breaks the game — closing the window while he is stuck loses tonight’s presents.** [visitor_night.gd:1334](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_night.gd:1334>)

   Close the window during `sky`, `stuck`, or `out`, then reopen the life. `Spells` ends the visit before the UI saves. `go_away()` supplies no presents in those stages, but retains `night` and `date`; the saved life therefore refuses another visit tonight. A power cut during these stages has the same missing-present path.

   Remove the stage restriction around the existing fallback:
   ```gdscript
   for nr in range(gave.size(), 3):
       var at := Transform3D(Basis(Vector3.UP, 0.5 + nr * 1.1), SPOTS[nr])
       gave.append(VisitorThings.present(at, nr))
   ```

3. **Breaks the game — the normal deadline can end the night without all three presents.** [visitor_night.gd:357](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_night.gd:357>)

   Keep interrupting his work with noise or cap theft until `MOST`, then promptly help him exit. `_working()` abandons pending jobs at 290 seconds and follows `_away()` → `_cork()` → `_finish()`. Only `go_away()` supplies missing presents, so finishing before the later emergency timeout bypasses that protection.

   Before `_go(&"away")`, add:
   ```gdscript
   for nr in range(gave.size(), 3):
       var at := Transform3D(Basis(Vector3.UP, 0.5 + nr * 1.1), SPOTS[nr])
       gave.append(VisitorThings.present(at, nr))
   ```

4. **Annoying — reloading during work loses the cat’s own gift.** [visitor_jokes.gd:660](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_jokes.gd:660>)

   Leave through the pause menu before he gives the cat its parcel or coal, then continue. The night’s save supplies missing family presents and marks the visit completed, but `jokes.pack()` saves only an already-created gift. Nothing creates the pending gift after loading.

   Track delivery separately from opening the parcel; insert these lines at the indicated locations:
   ```gdscript
   var gift_done := false # Member.
   gift_done = false # In begin().
   gift_done = true # In lay_gift().
   # In pack(), before returning:
   if n.is_on() and n.stage not in [&"sky", &"stuck", &"out"] and not gift_done:
       d.gift = ["hat" if was_good() else "coal", -1.7, 0.04, 3.4]
   ```

5. **Annoying — the same reload also loses the permanent sleeping boot.** [visitor_night.gd:1423](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_night.gd:1423>)

   Save and reload during `work`, before the boot falls. `boot_at` is still null, so the save contains no boot. Loading finishes the visit and recreates only a non-null saved boot; its sleeping spot never appears.

   In `pack()`, supply the promised boot for a visit being completed by loading:
   ```gdscript
   if is_on() and stage not in [&"sky", &"stuck", &"out"] and d.boot == null:
       var at := _hearth(-0.30, 1.16)
       d.boot = [at.x, at.y, at.z, fire.global_rotation.y + 0.5]
   ```

6. **Annoying (needs a test) — departing inside the sack carries the cat through solid chimney bricks.** [visitor_night.gd:1195](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_night.gd:1195>)

   Enter the sack after the last present and remain inside as he leaves. `_put_sack_away()` moves the sack into the chimney and deletes it without releasing its passenger. `tick_ride()` directly copies the seat transform, bypassing collisions; after deletion, the cat starts falling from inside the chimney. The safety code may then teleport it elsewhere.

   Release the passenger before moving the sack:
   ```gdscript
   if jokes.in_sack():
       jokes._get_out(_out_way() * 2.0 + Vector3.UP * 2.6)
   ```
   Test: remain aboard through departure; fail if the cat overlaps chimney solids or `cat.rescues` increases.

7. **Annoying — interrupting a biscuit bite can leave a permanently frozen orphan.** [visitor_jokes.gd:384](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_jokes.gd:384>)

   Steal his cap while he holds the first biscuit, before eating it. The interrupted wait returns without releasing the biscuit. After the chase, `snack` retries and grabs the second biscuit into the same hand. `HumanHands.grab()` overwrites `held[0]`; the first biscuit remains carried, frozen, and collisionless, with no hand left owning it.

   Replace that early return:
   ```gdscript
   if not await n.step(0.75, r):
       if is_instance_valid(he) and he.held("l") == b:
           he.hands.let_fall(0)
       return false
   ```

8. **Annoying — saving during the cap chase deletes the stolen cap.** [visitor_jokes.gd:663](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_jokes.gd:663>)

   Steal the cap, leave through the pause menu during the chase, and reload. The save deliberately excludes the cap while `thief` is true, but loading also removes the visitor permanently for that night. Neither the visitor nor the stolen cap returns.

   Save every surviving cap:
   ```gdscript
   if is_instance_valid(cap):
       d.cap = [cap.global_position.x, cap.global_position.y, cap.global_position.z]
   ```

9. **Annoying — sleeping after the boots arrive skips the encounter.** [visitor_night.gd:1346](<F:/CLAUDE PROJECTS/housecat/game/src/goat/visitor/visitor_night.gd:1346>)

   Wait until he is stuck, then hold the sleep key. `_on_end()` ignores sleep in `stuck`, claiming the bells will wake the cat, but those bells and both wake calls have already happened. Sleep accelerates the clock to 24×; morning can terminate the visit before his 180-second automatic release.

   Wake the cat when ignoring this interruption:
   ```gdscript
   if why == &"sleep" and stage in [&"sky", &"stuck"]:
       _wake_cat()
       return
   ```