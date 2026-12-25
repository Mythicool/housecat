# Porch: the seams between states, checked by a skeptic

Read in commit e8048ba, line numbers from there. Nothing was run. All four findings are real. At 05:49 on 25 December none of the four was repaired in `game/`. All paths are in `game/src/`.

## 1. A ball that melts leaves long limbs behind (report 2)
Visible. `goat/porch/snow_ball.gd:509`

`_process` adds to the position of a bone when the ball is bigger than the limb is long. When the ball shrinks, `if more <= 0.0: continue` leaves the bone where it is. `CatMotionRig.write` sets positions only for the root, the hips and the shoulder blades. So neck, thighs and tail stay out until `_done()`. Carpet takes 3.5 cm of radius for each metre, the fire 5.5 cm each second.

Repair, directly after `var b := s.find_bone(l[0])`:
```gdscript
		if not String(l[0]).begins_with("scapula"): s.set_bone_pose_position(b, s.get_bone_rest(b).origin)      # the motion writes only the shoulder blades anew
```
Check, in `_burst` before the jump key:
```gdscript
	var k := Toys.motion().rig.skel
	var n := k.find_bone("neck1")
	b._grow(1.0)
	for i in 3: await get_tree().process_frame
	var far := k.get_bone_pose_position(n).distance_to(k.get_bone_rest(n).origin)
	b._grow(-0.15)
	for i in 3: await get_tree().process_frame
	expect(k.get_bone_pose_position(n).distance_to(k.get_bone_rest(n).origin) < far - 0.06, "the neck goes back into a smaller ball")
```

## 2. A video call takes the view of the ball away (report 4)
Visible. `goat/porch/snow_ball.gd:198`, `goat/office/video_call.gd:367`

`start()` writes the meta `taste` once. While a call is on, the keyboard ticks `VideoCall`, which removes `taste` in every tick when the cat is not at the keyboard. Robin's meeting begins at 10:00 each day, wherever the cat is.

A smaller repair than a second key: `CatCamera._taste` already asks what the cat rides on (chair, sled). Add there, after the line with `Sled`:
```gdscript
		elif cat.stunt.on is SnowBall.Core:
			steep = 0.30
			far_ = 0.55
```
Then delete both `taste` lines in `snow_ball.gd` (`start` and `_done`).

Check, a new part:
```gdscript
	VideoCall.now.join(false)
	expect(await roll(0.9), "a ball during a call")
	await duration(0.8)
	expect(porch.ball.on and (World.cam as CatCamera)._taste_far > 0.3, "the eye is farther away")
	VideoCall.now.leave(&"off")
```

## 3. The porch dries a cat that comes from the bath (report 3)
Visible. `goat/porch/snow_cat.gd:258`

`MindEvents.tick` writes `b.wet` five times a second. `_melt` runs 60 times a second while the cat is near the porch (z > 3). Without snow it writes 0 over every value up to 0.75. The coat looks dry or flickers while the cat still drips. A bath takes 110 s to dry.

Repair, instead of the line `b.wet = ...`:
```gdscript
		var h := World.human as Human
		var bath := h.mind.events.wet if h and h.mind and h.mind.events else 0.0
		b.wet = maxf(wet * 0.75, bath)
```
`dry()` needs no change: the mind writes its value again after 0.2 s.

Check, first lines of `_coat` (the cat still stands at z 3.4):
```gdscript
	human.mind.events.wet = 0.6
	porch.cat_in._body().wet = 0.6
	await duration(0.4)
	expect(porch.cat_in._body().wet > 0.5, "the porch does not dry a bath")
	human.mind.events.wet = 0.0
```

## 4. The avalanche ends a later flop (report 1)
Small. `goat/porch/roof_fall.gd:114`

The way through the title cannot happen to a player: nothing leads from the game back to the title. This way can: buried, flop key (the cat stands), flop key again within 1.6 s. The timer only asks for `Mode.FLOP`, so it ends the second flop. A generation counter in `back()` alone does not repair this. Count the flops:
```gdscript
var _flops := 0
# _ready, last line:
	Bus.cat_did.connect(func(what: StringName, _on: Node) -> void: if what == &"flop": _flops += 1)
# _bury, before create_timer:
	var mine := _flops
# in the callback, first line, and the changed line:
		if hangs: return                                 # reset, new snow
		if cat.mode == Cat.Mode.FLOP and _flops == mine: cat.stunt.rise()
```
Check, at the end of `_roof`:
```gdscript
	stand(Vector3(-4.6, 0.0, 6.2), 0.0)
	await duration(0.4)
	r.drop()
	await until(func() -> bool: return r.buried == 2, 3.0)
	await tap("flop")
	await tap("flop")
	await duration(1.9)
	expect(cat.mode == Cat.Mode.FLOP, "a new flop is left alone")
```

## Refuted
No whole finding. Refuted parts: the title steps of report 1, and the change of `dry()` in report 3.

## The known red checks
- **Glass after door: true, and worse.** `_asked` stays set after Robin has opened. When their scene ends 7.5 to 40 s after the question, `tick` opens the shut door again, also in the real game. The log fits: `door` took 26.7 s, then "Robin opens (latch)". Repaired in `game/` (`opened` and `shut_now` clear it).
- **Groom: true.** `roll()` holds "forward", so `cat.wish` is 1 and the callback refuses. Test repaired.
- **Flop: true for "the cat stands".** Nobody presses the key again. `_done()` does give a limp cat `L_CAT` back. That would make "can be touched" green, so it does not explain that red line. Both are changed in `game/`.
- **Strike: not proven.** The mask does include Robin. But the leg capsule has radius 0.135, and `_strike` reaches 0.27 beyond the ball. The ball moves at most 0.117 m in a tick, so `_strike` sees it at least once before a straight hit. Two other causes fit: the ball is slower than 0.9, or `fall.slip()` says no and the ball is thrown back (it rested 1.3 m away in one run). Print `flat.length()` and the answer of `slip()` before trusting the new mask.
- **Missed door, crash at the end:** the report names no cause. In the traces the ball drifts to x -3.0, right of the gap. The builder has rewritten that help.
