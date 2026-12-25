# Porch review: what is proven (skeptic, 25 December)

Code read, nothing run. Line numbers: copy `e8048ba`. All seven findings are real, none was repaired in the real folder yet.

## 1. The porch lamp does not light the cat or Robin
Visible. `src/house/mover_lamps.gd:71-95`. `power` is only counted for an `OmniLight3D`. So line 93 takes the cat and Robin out of the mask of this spot lamp, and line 95 makes no twin.
Repair, after the block `if not light.visible:`:
```gdscript
		if light is SpotLight3D and not light.shadow_enabled:
			light.light_cull_mask |= m.bit
			continue
```
Check, `_night` after "a lamp in the evening": `expect(((l.light as Light3D).light_cull_mask & World.SEE_CAT) != 0, "it lights the cat")`

## 2. The porch lamp comes on in a power cut
Visible. `src/goat/porch/porch.gd:185-188`. `Sim._power` switches it off, `_evening()` switches it on without asking. The cat that comes or goes calls it, and so does every full hour (line 206).
```gdscript
	var cut: bool = World.sim != null and (World.sim as Sim).director.is_on(&"power_cut")
	if World.light: World.light.switch(&"porch", not cut and dark and (h > 15.9 and h < 23.4 or h > 6.4 or _awake))
```
Check, `_night` at 19:00: `(World.sim as Sim).director.running[&"power_cut"] = INF`, switch the lamp off, `porch._evening()`, expect `not l.on`. Erase the key.

## 3. The limbs stay long when the ball melts
Visible. `src/goat/porch/snow_ball.gd:505-512`. A limb is only pushed out. `CatMotionRig.write` renews the places of root, hips and shoulder blades, not of `neck1`, thighs and `tail1`.
Repair, before the loop over `LIMBS`:
```gdscript
	for l: Array in LIMBS:
		var k := s.find_bone(l[0])
		if _rest.has(k) and not (l[0] as String).begins_with("scapula"): s.set_bone_pose_position(k, _rest[k])
```
Check, `_burst` before the jump key: `b._grow(0.3)`, 3 pictures, measure `neck1` from its rest place. `b._grow(-0.2)`, 3 pictures, expect at least 0.05 less.

## 4. A cat wet from the bath looks dry near the porch
Visible. `src/goat/porch/snow_cat.gd:258`. For z > 3 in the living room `_melt` sets `b.wet` to 0 in every tick, when it is 0.75 or less. `MindEvents.tick` writes it only five times a second.
```gdscript
		var h := World.human as Human
		var bath: float = h.mind.events.wet if h and h.mind and h.mind.events else 0.0
		b.wet = maxf(wet * 0.75, bath)
```
Check, end of `_coat`: `stand(Vector3(-3.5, 0.02, 3.8))`, `human.mind.events.wet = 0.6`, wait 0.6 s, expect `c._body().wet > 0.4`. Set it to 0.

## 5. A snow storm works on the snow all the time
Cost, milliseconds not measured. `porch.gd:240`, `snow_field.gd:194-217`. `fill()` comes every 0.25 s, also when the porch sleeps, and one round takes 15 pictures. Each picture uploads 157 KB, also when nothing changed.
Repair: new `var _touched := false`, `var _any := false`. In `press` and `pile` set both true. In `fill` the first branch sets `_touched = false`, `else:` becomes `elif _touched:`, then `else: return`. In `_process` delete line 213, replace line 207:
```gdscript
			for i in range(z * nx, (z + 1) * nx): if now[i] != full[i]:
				now[i] = full[i] if absf(full[i] - now[i]) < 0.001 else lerpf(now[i], full[i], part)
				_dirty = true
				_any = true
```
and inside `if _row >= nz:` add `_touched = _any` and `_any = false`.
Check, `_cost` while the porch sleeps: `field.fill(1.0)`, 0.3 s, `World.house.garden.snowfall = 0.95`, count pictures with `field.is_processing()` for 1 s, expect 0. Set 0.10 again.

## 6. Robin cannot find the wet track
Small, it dries in 95 s. `snow_ball.gd:72-92, 382`. The mesh holds world places, the node stays at (0, 0, 0). `mess_at` and `wipe` use the node. That point is in the living room, so a spill near it can send Robin to the wrong place.
Repair: the node lies at the newest point, beside the heap. Then the finding of the heap stays open until the track is wiped too.
```gdscript
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF          # in Trail._init
		global_position = at                                                      # in add, before "var v"
				v.append((_p[i][0] as Vector3) - at + (_p[i][1] as Vector3) * s)          # line 83
```
Check, `_burst`: `var trail := b._trail` before the jump key, afterwards expect `trail.global_position.distance_to(b.global_position) < 0.6`.

## 7. Reset leaves heap and track
Small. `snow_ball.gd:433, 450, 473-480`. `end()` returns when the ball has burst already. The heap stays and becomes a puddle after 38 s.
```gdscript
var _left: Array = []
func sweep_up() -> void:
	for n: Variant in _left: if is_instance_valid(n): (n as Node).queue_free()
	_left.clear()
```
Append `_trail` after line 382 and `heap` after line 473. Call `ball.sweep_up()` after `ball.end` in `Porch.reset`.
Check, end of `_burst`: `porch.reset()`, 0.2 s, expect `not is_instance_valid(trail)`.

## Refuted
No finding. Parts of the proposed repairs: 4, `dry()` needs no change. 6, a second mischief would count one crime twice. 7, no counter is needed, the timer stops when the heap is gone.

## Causes of the red checks
- **Glass: proven, a fault of the game.** `_asked` stays set after Robin's answer, so `tick` opens the shut door again as `latch`. Repaired in the real folder.
- **Strike: not proven.** Robin's legs have a radius of 0.135 m, `_strike` begins at `r + 0.27`. Below 8 m/s it sees the ball before they touch. So the ball was slower than 0.9 m/s, or `fall.slip()` said no. Print both before you trust the new mask.
- **Groom: proven, the test** holds run and forward. Repaired.
- **Flop: proven, the test** never presses the key again. Repaired.
- Missed door, exit 139: not in the report.
