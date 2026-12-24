Reviewed `e2afe4e` plus the files on disk. Nothing changed; no runtime tests run.

1. **Annoying — [game/src/goat/toys/salad_bowl.gd:111](<D:/CLAUDE PROJECTS/housecat/game/src/goat/toys/salad_bowl.gd:111>) — Flopping out leaves the bowl occupied.**

   Pour into a stationary bowl, stay still, then press X. The bowl retains its rider, refuses another entry, and leaves the cat’s bones compressed.

   `ToyBody._ready()` disables physics processing. Mounting never enables it, so neither cleanup check calls `_part()` unless the bowl subsequently wakes. Flopping only clears the cat’s ride reference.

   Add after assigning `rider`:

   ```gdscript
   set_physics_process(true)
   ```

2. **Annoying — [game/src/goat/tricks/tricks.gd:105](<D:/CLAUDE PROJECTS/housecat/game/src/goat/tricks/tricks.gd:105>) — Quitting loses the active run.**

   Make a valuable run, pause before its countdown ends, then leave and reload. Its points and record disappear.

   `pack()` excludes the active run, `unpack()` clears it, and both exit paths save without finishing it. Ordinary mischief is settled before saving; tricks are not.

   Before `keep()` in both quit paths, allow scoring through the paused menu and bank the run:

   ```gdscript
   World.state = &"playing"
   if World.sim: World.sim.mischief.settle()
   if Tricks.me: Tricks.me.run.finish()
   ```

3. **Annoying — [game/src/sim/sim.gd:186](<D:/CLAUDE PROJECTS/housecat/game/src/sim/sim.gd:186>) — Bedtime moves an unfinished run into tomorrow.**

   Keep a run going when the evening diary opens. The diary omits it; after continuing, its points and best-run entry belong to the next day.

   `_evening()` snapshots totals and clears both daily counters without finishing the run. The surviving run banks afterward into those cleared counters.

   Insert before updating `stats` or writing the diary:

   ```gdscript
   mischief.settle()
   if Tricks.me: Tricks.me.run.finish()
   ```

4. **Annoying — [game/src/goat/tricks/tricks.gd:82](<D:/CLAUDE PROJECTS/housecat/game/src/goat/tricks/tricks.gd:82>) — The box-ending dare cannot recognise a box.**

   Finish a run worth 100 inside an office or gift box. “End a run of 100 in a box” does not complete.

   The ending checks `Wishes._place_here()`, which searches only `Plan.nests`. The old box entry was removed; movable boxes create `Sled.Nest` directly. None of the remaining planned nests returns `"box"`.

   Before the existing loop in `_place_here()`:

   ```gdscript
   for s in Sled.all:
       if is_instance_valid(s) and s.holds(_cat):
           return "towels" if s.has_meta("warm") else "box"
   ```

5. **Annoying — [game/src/sim/wishes.gd:146](<D:/CLAUDE PROJECTS/housecat/game/src/sim/wishes.gd:146>) — Riding keeps wishes in the previous room.**

   Ride a basket into the bathroom and meow without getting out. The bathroom singing wish receives the previous room’s name. Room visits and room-specific mischief wishes also use that stale room.

   `last_room` updates only in `GROUND`; the new rides can cross rooms indefinitely in `RIDE`. Meows, drops, and room conditions all consume `last_room`.

   Remove the mode restriction:

   ```gdscript
   if room != last_room:
       last_room = room
       hear("room:%s" % room)
   ```

6. **Annoying (needs a test) — [game/src/goat/toys/toy_body.gd:293](<D:/CLAUDE PROJECTS/housecat/game/src/goat/toys/toy_body.gd:293>) — Turning furniture leaves Robin’s map stale.**

   Swat the chair lightly so its seat rotates without moving the base eight centimetres, then let it stop. Robin retains the old backrest outline; walking through the changed outline needs a navigation test.

   `_rested()` requests a new map only when the root position changes. `HumanMap` includes the chair’s seat and backrest shapes, whose rotation changes independently of that position.

   Replace the distance-only guard with a rebuild request whenever the toy settles:

   ```gdscript
   _learned = global_position
   if World.is_booted and World.human and World.human.has_method(&"learn_house"):
       World.human.call(&"learn_house")
   ```

7. **Annoying — [game/src/goat/toys/toaster.gd:118](<D:/CLAUDE PROJECTS/housecat/game/src/goat/toys/toaster.gd:118>) — Flip controls also accelerate toaster flights.**

   Get launched by the toaster, then hold stalk and a direction to flip. The same input pushes the flight sideways instead of only turning the cat.

   `CatLeap._fall()` deliberately disables steering while `spin.steers()` is true. The toaster bypasses that guard and adds directly to `_v` every physics tick.

   Inside the existing qualifying condition, replace the acceleration with:

   ```gdscript
   if not cat.stunt.spin.steers():
       cat.leap._v += cat.wish * 14.0 * dt
   ```

8. **Annoying (needs a test) — [game/src/ui/run_strip.gd:99](<D:/CLAUDE PROJECTS/housecat/game/src/ui/run_strip.gd:99>) — Long runs accumulate permanent per-frame HUD work.**

   Hold jump to keep bouncing on the bed. After the increasing bounce awards stop merging, each bounce creates another `Ink` node.

   Old words are hidden, never removed. `_slide()`, `_fit()`, and the opacity loop continue visiting them, so memory and frame work grow throughout the run. Crossing 50 ms requires measurement.

   Add an offset field, subtract it when finding a growing word, and replace the hiding operation with removal:

   ```gdscript
   var _first := 0
   # In grow():
   var k := run.items.find(item) - _first
   # In _word():
   if _words.size() > 14:
       _words.pop_front().queue_free(); _first += 1
   ```

9. **Small — [game/src/goat/tricks/dares.gd:109](<D:/CLAUDE PROJECTS/housecat/game/src/goat/tricks/dares.gd:109>) — Crimes pass the five-tricks dare.**

   Chain two trick types with four different, separately scored crimes. “Five different tricks in one run” completes despite only two trick types.

   Each crime type becomes a separate `crime:…` entry in `_kinds`. The dare subtracts just one from the combined count: `6 - 1 >= 5`.

   Count actual trick IDs:

   ```gdscript
   "kinds5":
       return what == &"run" and more.ids.filter(func(k): return not String(k).begins_with("crime:")).size() >= 5
   ```

10. **Small — [game/src/cat/cat_motion_flop.gd:81](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat_motion_flop.gd:81>) — Limp limbs ignore slow motion.**

    Trigger slow motion while limp. The trunk uses scaled physics time, but the simulated legs, head, and tail continue advancing with a normal-sized timestep.

    `shape()` always passes `1.0 / 60.0` into `_step()`. Initial limb velocity also assumes that fixed duration, so the two simulations disagree when `Engine.time_scale` changes.

    Use the current physics timestep in both places:

    ```gdscript
    # In begin():
    _old[i] = _p[i] - v * cat.get_physics_process_delta_time()
    # In shape():
    for i in steps:
        _step(space_of(cat.stunt.limp.global_transform), cat.get_physics_process_delta_time())
    ```