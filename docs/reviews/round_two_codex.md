# Codex (GPT-6-Astra) on round two, 2026-12-24

Two reviews of `e28577c..1adef22`. Check each finding against the code before you repair it, and prove the repair with a check that was red before.
Owners: B1 B2 B3 B6 B7 B8 = P3. B4 B5 = P5. A1 A2 A5 A7 = P2. A3 A4 A6 = P3 (the findings A stand below B).

## B: charms, secrets, saving

B1. **Breaks the game — catnip can leave the cat floating indefinitely.** [catnip.gd:254](game/src/goat/secrets/catnip.gd:254)

   Use catnip where no eligible loose objects can be lifted, then wait 25 seconds. Floating, enlarged pupils and the hum remain. `_physics_process()` subtracts the last time before calling `stop(false)`; `stop()` then returns because `left <= 0` and `things` is empty. Subsequent cleanup calls return too.

   Replace the guard with:
   ```gdscript
   if _cat == null and things.is_empty() and _wait.is_empty(): return
   ```

B2. **Annoying — the fallback delivery can take Robin’s parcel mid-scene (needs a test).** [shop.gd:225](game/src/goat/secrets/shop.gd:225)

   Distract Robin through three delivery attempts, then delay their fourth trip for over 12 seconds. The fallback delivers the order while Robin is still fetching it. When Robin reaches line 320, `arrive()` can return `null`, and line 321 dereferences it, aborting the scene before its door cleanup.

   The active-scene check is inside `_tries < 4`, so it disappears precisely on the fourth attempt. Move it before that condition:
   ```gdscript
   if r and r.mind and r.mind.scene:
       if r.mind.scene.id == &"order_parcel": return
   ```

B3. **Annoying — morning cleanup can make Robin read freed goods (needs a test).** [goods.gd:413](game/src/goat/secrets/goods.gd:413)

   Let Robin gather delivered goods across morning, and look away so automatic cleanup removes them. `on_floor()` can then fail while reading `p.kind`, interrupting Robin’s scene.

   `_put_away()` queues objects for deletion immediately after the shared `things` list was filtered. That list is not filtered again for 0.4 seconds, while Robin’s waiting scene can resume sooner.

   At the start of `on_floor()`:
   ```gdscript
   things = things.filter(func(p: Variant) -> bool:
       return is_instance_valid(p) and not p.is_queued_for_deletion())
   ```

B4. **Annoying — jumping out while heavy leaves an empty sled too heavy.** [heavy.gd:118](game/src/goat/charms/heavy.gd:118)

   Ride a box, activate Heavy, then jump out before Heavy expires. The empty sled ends up weighing 5.6 kg instead of its empty weight.

   Heavy remembers the occupied mass. `Sled._part()` correctly restores `light` when the cat leaves, but Heavy’s next tick overwrites that with the remembered occupied mass.

   Replace `_give_sled_back()` with:
   ```gdscript
   func _give_sled_back() -> void:
       if is_instance_valid(_sled):
           if _sled is Sled and _sled.rider == null:
               _sled.mass = _sled.light
           else: _sled.mass = _sled_mass
       _sled = null
   ```

B5. **Annoying — toast does not recover while another charm is worn.** [charms.gd:218](game/src/goat/charms/charms.gd:218)

   Exhaust Toast, switch to another charm for ten seconds, then switch back and use Toast immediately. Its cooldown has expired, but it has almost no hover time.

   Cooldowns decrease for every charm, whereas `toast.tick()`—the only place butter replenishes—runs only while Toast is worn or active. Removing every charm also stops cooldown processing entirely.

   Keep processing while Toast needs replenishing, and tick it while unequipped:
   ```gdscript
   var refilling: bool = all[&"toast"].butter < all[&"toast"].BUTTER
   if worn.is_empty() and _held < 0.0 and not is_on() and not refilling:
       cost_usec = 0
       return
   # Replace the existing per-charm tick condition:
   if c.on or worn.has(id) or id == &"toast": c.tick(dt)
   ```

B6. **Annoying — power returning overrides a secret’s darkness.** [secrets.gd:70](game/src/goat/secrets/secrets.gd:70)

   Trigger “Good night” or the council shortly before a power cut ends. Lamps switch back on during the secret.

   `Secrets.dark()` handles a secret ending during a power cut, but the reverse order is unhandled: `Sim._power(true)` restores its saved lamps and automatic lighting without checking `_dark`.

   Before restoring lamps in `Sim._power(true)`:
   ```gdscript
   if Secrets.me and not Secrets.me._dark.is_empty():
       for id: StringName in _lamps:
           if not HouseLight.HOURS.has(id):
               Secrets.me._burned[id] = _lamps[id]
       return
   ```

B7. **Small — cleaned packing foam leaves an invisible trigger.** [goods.gd:229](game/src/goat/secrets/goods.gd:229)

   Open a foam parcel shortly before morning. After morning removes the foam, walk through its former position: foam sticks to the cat and awards points again. The trigger also survives `unpack({})`, so it can affect a new life.

   `_foam()` creates an `Area3D` child lasting 150 seconds. Neither `tidy()` nor `unpack()` removes it; their cleanup covers particles and tracked objects.

   Add this to both cleanup functions:
   ```gdscript
   for n in get_children():
       if n is Area3D: n.queue_free()
   ```

B8. **Small — loading a crowned night removes the crown.** [council.gd:370](game/src/goat/secrets/council.gd:370)

   Save after the council, quit, and continue before sunrise. Double points and Robin’s bows survive, but the crown disappears unless the ordinary outfit already includes one.

   `Council.unpack()` dresses the cat in the crown, then `Sim.wake_up()` calls `dress()`, which replaces it with `wear.head`. Changing clothes or unlocking clothing during the crowned night does the same.

   Replace the final clothing call in `Sim.dress()`:
   ```gdscript
   var head := StringName(wear.head)
   if Council.now and Council.now.crowned: head = &"crown"
   Gifts.dress(StringName(wear.collar), head)
   ```
## A: teeth, toys, robot, lamps, sound

Owners: A1 A2 A5 A7 = P2. A3 (`human.gd`) A4 A6 = P3.

A1. **Annoying — soap keeps its temporary friction after being picked up.** [soap.gd:150](game/src/goat/toys/soap.gd:150)

   Shoot the soap while Robin is reaching to put it away. If Robin grabs it during flight, it keeps zero friction and the increased bounce after being released.

   `_fly()` clears `_flying` without restoring `_was_skin`; Robin’s hands do not restore physics materials. Later shots then save the wrong material as their starting value.

   Smallest repair: replace line 151 with:
   ```gdscript
   _land()
   ```

A2. **Annoying — the carpet keeps sliding audibly throughout a pause.** [rug_surf.gd:143](game/src/goat/toys/rug_surf.gd:143)

   Start surfing a carpet, then open the pause menu or diary. The movement freezes, but the sliding loop continues indefinitely.

   The carpet handles morning and title transitions, but not `spells_end`. Its physics callback cannot reach `_part()` while paused, whereas `Sfx` and its loop players process continuously.

   Smallest repair in `begin()`:
   ```gdscript
   Bus.spells_end.connect(func(_why: StringName) -> void:
       if not riding: return
       var c := World.cat as Cat
       if c.stunt.on == _board: c.get_off()
       _part(c))
   ```

A3. **Annoying — the cloth covers Robin’s head without blinding their senses.** [cloth_trick.gd:476](game/src/goat/toys/cloth_trick.gd:476)

   Throw the cloth over Robin, then cause mischief in their view or lead them across a puddle they already noticed. They can still see the cat and retain their protection from slipping on that puddle.

   `to_head()` changes the cloth state and starts the blind animation, but `Human.is_blind()` checks only `rodeo.on`. `_sees_one()` does not check blindness at all, and the cloth is a mesh without a sight-blocking collider.

   Smallest repair in `human.gd`: replace `is_blind()` and add the final line at the start of `_sees_one()`:
   ```gdscript
   func is_blind() -> bool:
       var c := TableCloth.now
       return rodeo.on or (is_instance_valid(c) and c.state == TableCloth.HEAD)

   # At the start of _sees_one():
   if is_blind(): return false
   ```

A4. **Small — musical drum cues ignore the Music volume setting.** [run_sounds.gd:76](game/src/audio/run_sounds.gd:76)

   Set Music volume to zero, then make a long jump or bank a substantial run. The drum rolls and fills remain audible. The crash after a musical pause has the same problem.

   These calls use `Sfx.play()`, whose `_group()` routes their `"music"` entries to Effects. The Music slider controls a different bus.

   Smallest repair after `play_stream()` in `Sfx._start()`:
   ```gdscript
   if p and String(n).begins_with("drum_"):
       p.bus = &"Music"
   ```

A5. **Small — a pending air swat survives going limp or being carried (needs a test).** [cat_paw.gd:238](game/src/cat/cat_paw.gd:238)

   Press paw just before a flying object reaches you, then immediately go limp or let Robin pick you up. For the remaining part of the 0.12-second grace period, the cat can still strike the object and count the hit.

   `_may_bat()` is checked only when the press begins. The pending search calls `_bat()` without checking the new mode, and `_end()` does not clear `_look_air`. The exact input timing needs a runtime test.

   Smallest repair before the pending search:
   ```gdscript
   if not cat.listening() or not _may_bat():
       _look_air = 0.0
       return
   ```

A6. **Small — breaking a room record never plays its record cue.** [run_sounds.gd:60](game/src/audio/run_sounds.gd:60)

   Beat an existing room record and bank the run. The ordinary bank sounds play, but the record sound does not.

   `Tricks._ended()` was connected first and synchronously calls `records.take()`, which queues the record cue. The same `ended` emission then reaches `_bank()`, whose `forget()` immediately clears that queue.

   Smallest repair: defer the existing record callback:
   ```gdscript
   Tricks.me.records.broken.connect(
       func(_r: StringName, _p: int, _b: int) -> void:
           _later(0.62, &"record"),
       CONNECT_DEFERRED)
   ```

A7. **Small — a settled cloth keeps doing physics-frame work while nothing moves.** [cloth_trick.gd:215](game/src/goat/toys/cloth_trick.gd:215)

   Drop the cloth and leave it or the table visible. After settling, it continues scanning 57 cloth points every physics frame. After 30 seconds it also performs visibility checks every frame, indefinitely while it cannot reset.

   `set_process(false)` disables drawing updates, not `_physics_process()`. The settled branch therefore keeps running at full frequency; this is unnecessary idle work, not a proven 50 ms stall.

   Smallest repair after `_t += dt`, reducing settled checks to twice a second at 60 Hz:
   ```gdscript
   if state == FLOOR and _t > 6.0:
       if Engine.get_physics_frames() % 30 != 0:
           return
   ```

