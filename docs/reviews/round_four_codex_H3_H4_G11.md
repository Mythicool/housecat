# Codex (GPT-6-Astra) on small things and Robin (H3, H4, G11), 2026-12-24 18:41

Check each finding against the code before you repair it, and prove the repair with a check that was red before.

Read-only review; no game or tests started. Findings were checked twice against the current files. **The two reported messages do not, by themselves, prove permanent state leaks.**

1. **Small — bag cleanup is checked too early.** [game/tests/t_chaos.gd:246](<F:/CLAUDE PROJECTS/housecat/game/tests/t_chaos.gd:246>)

   Start another effect while wearing the bag, then release the controls. `_calm()` accepts `GROUND` even while the bag drives; the later 1.5-second retry is shorter than the bag’s roughly 6.8-second lifetime. The chicken test also calls `_run_off()` without actually putting chicken in the mouth. Bag→vet/bath already strips through `Spells`; the reverse order can legitimately leave a recently equipped bag running.

   Smallest repair: before `_calm()` in `_calm_pair()`, wait for the bag’s bounded lifetime without forcibly cleaning it:
   ```gdscript
   var deadline := now + 8.0
   while PaperBag.now.on and now < deadline:
       await bot.ticks()
   ```
   A bag still active afterward must fail.

2. **Small — “still on the way to a can” also means normal camera hiding.** [game/tests/t_chaos.gd:322](<F:/CLAUDE PROJECTS/housecat/game/tests/t_chaos.gd:322>)

   Move against furniture until the camera approaches the cat. `CatCamera._show_cat()` deliberately hides its body (`cat_camera.gd:297`), but this assertion reports an unfinished warp even when `going == -1` and physics runs normally. Subsequent states inherit the same camera position, explaining repeated messages.

   Repair the warp assertion; check camera visibility separately:
   ```gdscript
   if Hours.me.can.going >= 0.0 or not cat.is_physics_processing():
       l.append("still on the way to a can")
   ```

3. **Annoying — warp uses an outdated landing place (needs a test).** [game/src/goat/hours/open_can.gd:181](<F:/CLAUDE PROJECTS/housecat/game/src/goat/hours/open_can.gd:181>)

   Meow toward a moving can, or while a door is closing beside its landing place. `go()` checks space once, then `_arrive()` teleports to that cached position 0.2 seconds later without checking again. The cat can arrive away from the can or inside newly occupied space.

   Before releasing the ride or teleporting:
   ```gdscript
   var fresh: Variant = place_by(what)
   if fresh == null:
       stop()
       return
   _to = fresh
   ```
   Test: close a door across the selected destination during `GONE`; fail if arrival overlaps the door.

4. **Annoying — removed house protections return after loading.** [game/src/goat/social/house_memory.gd:289](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/house_memory.gd:289>)

   Remove putty, exhaust the scarf, or bite off drawer tape; save and reload that day. Their removal never updates `stands`. `unpack()` queues those entries again, restoring protection and allowing its removal reward again.

   Filter completed protections from the saved copy:
   ```gdscript
   var saved := stands.duplicate(true)
   var names := {"mug": "Putty", "vase": "Scarf", "drawer": "Tape"}
   for k in names:
       if things.has(k) and (not is_instance_valid(things[k]) or not things[k].has_node(names[k])):
           saved.erase(k)
   return {"today": today, "stands": saved, "level": level, "pushed": pushed, "told": told}
   ```

5. **Annoying — unchanged robot cargo earns blame repeatedly.** [game/src/goat/social/blame.gd:108](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/blame.gd:108>)

   Leave an unwitnessed stolen object on the robot and remain nearby. Each successful reprimand awards 40 points, but only starts a 45-second cooldown. The object remains eligible; neither `_rode` nor a completed-crime record prevents another reprimand.

   Mark successfully blamed cargo and skip it in the cargo loop:
   ```gdscript
   # In the cargo loop:
   if p.get_meta(&"blame_done", false): continue
   # Immediately before awarding the successful reprimand:
   if is_instance_valid(thing): thing.set_meta(&"blame_done", true)
   ```
   Clear that marker only when a new player action creates a new offence.

6. **Annoying — Robin forgets witnessing a swat.** [game/src/goat/social/blame.gd:63](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/blame.gd:63>)

   Swat an object while Robin watches; let it reach the robot after more than a second. Witness recording accepts only mouth drops. The cargo scanner’s one-second check has expired, so Robin can blame the robot despite seeing the cat start it.

   Connect paw actions to the existing witness recorder in `_ready()`:
   ```gdscript
   var paw := World.cat.get_node(^"Paw") as CatPaw
   paw.swatted.connect(func(p: Node, _at: Vector3) -> void: _on_cat_did(&"drop", p))
   paw.pushing.connect(func(p: Node, _t: float) -> void: _on_cat_did(&"drop", p))
   ```

7. **Annoying — saving during the countdown loses today’s photograph.** [game/src/goat/social/photograph.gd:177](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/photograph.gd:177>)

   Save during the ten-second countdown, then reload—or lose power after an autosave. `set_up()` already records today as photographed, but `unpack()` discards the countdown and phone. There is no picture, and `_look_for_light()` refuses another attempt that day.

   Delete `day = _today()` from `set_up()` and place it immediately after the successful `photos.append()`:
   ```gdscript
   day = _today()
   ```

8. **Annoying — moving the remembered mug creates another mug.** [game/src/goat/social/house_memory.gd:161](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/house_memory.gd:161>)

   Knock down a mug, then carry it into another room before morning. Replacement removes matching mugs only when resting, unseen, and in the living room; creation happens regardless. The original survives beside a new copy. Repeating this grows the prop count.

   Replace the removal loop with a search that waits for the original:
   ```gdscript
   var old: Prop = null
   for p in Props.all:
       if is_instance_valid(p) and p.kind == &"mug" and p.title == d.title: old = p
   if old:
       if not old.rests() or not _hidden(old.global_position): return null
       Secrets.away(old)
   ```
   Keep the existing creation afterward.

9. **Annoying — pretend night can restart during vet or bath day.** [game/src/goat/hours/three.gd:97](<F:/CLAUDE PROJECTS/housecat/game/src/goat/hours/three.gd:97>)

   During the vet hunt, hit an alarm clock three times. Event-start signals stop an existing pretend night, but `start()` never checks an event already running. Blue light, forced zoomies and Robin’s pyjamas therefore restart during the special scene.

   Add before `on = true`:
   ```gdscript
   for id in ENDS:
       if World.sim and World.sim.director.is_on(id): return
   ```

10. **Small — a crowded counter permanently cancels today’s NO card.** [game/src/goat/social/house_memory.gd:191](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/house_memory.gd:191>)

    Leave objects covering the intended card position, then clear them later. `NoCard.stand()` returns `null` for temporary lack of space. `_put()` converts that to `self`, which `_try_put()` treats as completed and removes from its retry list.

    Return the failure unchanged:
    ```gdscript
    return c
    ```