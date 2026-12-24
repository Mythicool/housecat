extends Bench
## The base of the nonsense: throwing, riding, keys, and the place in the saved life. The parts have tests of their own (t_stunt, t_slapstick, t_run, t_toys ...).
##   TAG=goat bash tools/gd.sh 60 --resolution 320x180 -- --auto=t_goat --mods=core,gen,house,props,cat,sim,goat

## A tray that goes round in a circle.
class Tray extends Node3D:
	var steered := Vector2.ZERO
	var t := 0.0
	func _physics_process(dt: float) -> void:
		t += dt
		position = Vector3(-2.2 + cos(t) * 0.6, 0.4, 1.6 + sin(t) * 0.6)
	func steer(_cat: Cat, stick: Vector2, _dt: float) -> void: steered = stick
	func get_off(_cat: Cat) -> Vector3: return Vector3(1.0, 0.0, 0.0)

class Keeper:
	var got := {"never": true}
	func pack() -> Dictionary: return {"bells": 3}
	func unpack(d: Dictionary) -> void: got = d

var thrown: Array = []


func go() -> void:
	var cat := World.cat as Cat
	World.set_state(&"playing")
	Bus.cat_launched.connect(func(by: StringName, _v: Vector3) -> void: thrown.append(by))
	await secs(0.5)
	cat.teleport(Vector3(-2.2, 0.02, 1.6))
	await secs(0.3)
	cat.launch(Vector3(0.5, 6.0, 0.0), &"test")
	var top := 0.0
	var end := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		top = maxf(top, cat.global_position.y)
	expect(top > 0.9 and top < 1.6 and cat.mode == Cat.Mode.GROUND, "thrown with 6 m/s it rises %.2f m and lands on its paws" % top)
	expect(thrown == [&"test"], "the others hear who threw it: %s" % [thrown])
	var tray := Tray.new()
	World.stage.add_child(tray)
	await secs(0.1)
	expect(cat.ride(tray, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), &"loaf") and cat.mode == Cat.Mode.RIDE, "it rides")
	hold("forward")
	await secs(0.8)
	release("forward")
	expect(cat.global_position.distance_to(tray.global_position) < 0.12 and cat.pose == &"loaf" and tray.steered.y > 0.5, "it stays on the tray, as a loaf, and can steer it: %s" % tray.steered)
	await press("jump")
	await secs(0.15)
	expect(cat.mode == Cat.Mode.FALL and cat.velocity.x > 0.5, "the jump key takes it off, with the speed of the tray")
	tray.queue_free()
	await secs(1.5)
	expect(cat.mode == Cat.Mode.GROUND and cat.rescues == 0, "and it lands")
	if World.sim:
		var s := World.sim as Sim
		var k := Keeper.new()
		s.keepers["test"] = k
		var life: Dictionary = JSON.parse_string(JSON.stringify(s._pack()))
		expect(int(life.more.test.bells) == 3, "a part of its own goes into the saved life")
		s._unpack(life)
		expect(int(k.got.get("bells", 0)) == 3, "and comes back")
		s.begin_life()
		expect(k.got.is_empty(), "a new life begins without it")
	expect(InputMap.has_action(&"flop") and InputMap.has_action(&"charm"), "the new keys are there")
