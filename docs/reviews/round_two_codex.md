# Codex (GPT-6-Astra) on round two, 2026-12-24

Two reviews of `e28577c..1adef22`. Check each finding against the code before you repair it, and prove the repair with a check that was red before.
Owners: B1 B2 B3 B6 B7 B8 = P3. B4 B5 = P5. The findings A (teeth, toys, robot, lamps, sound) stand below as soon as they are there.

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