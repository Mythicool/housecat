extends "res://tests/under_bench.gd"
## Regression checks for the hall with the full game running. Use --ui --mind.
const Swept := preload("res://src/under/sneeze/swept.gd")
const Bunny := preload("res://src/under/bunnies/bunny.gd")
var banked := []

func go() -> void:
	print("PROFILE ", OS.get_user_data_dir())
	var sim := World.sim as Sim
	if sim:
		sim.begin_life()
		sim.wake_up()
	await load_place()
	await under.build(true)
	var cat := World.cat as Cat
	cat.teleport(Vector3(-0.83, 0.02, 2.60), PI)
	await wait(12)
	if Tricks.me:
		Tricks.me.run.finish()
		Bus.run_banked.connect(func(points: int, _words: Array, room: StringName) -> void: banked.append([points,room]))
		Bus.trick.emit(&"house_probe", "House", 90, cat.global_position)
		print("house run before entry ", Tricks.me.run.room())
	await under.enter(&"sofa")
	if Tricks.me: expect(not banked.is_empty() and banked[0][1] == &"living", "a trick in the house stays there, recorded as %s" % [banked])
	await wait(15)
	print("PARTS ",under._order)
	if World.ui and World.ui.hud:
		_hud(World.ui.hud)
	if sim:
		sim.needs.value[&"play"] = 0.70
		Bus.cat_did.emit(&"pounce", null)
		expect(is_equal_approx(sim.needs.value[&"play"], 0.70), "the house play need stays frozen")
	_audio()
	_drift()
	_blanket()
	await _stalls(cat)
	_sling(cat)
	await wait(12)
	await _rain(cat)

func _hud(h: Node) -> void:
	if h._note:
		print("wish before rotation visible=",h._note.visible, " count=",World.sim.wishes.left().size())
		h._next_wish(46.0)
		expect(not h._note or not h._note.visible, "the next wish also stays hidden")
	hold("sense")
	h.scents.go(0.3)
	var first: int = h.scents.marks.size()
	release("sense")
	h.scents.go(0.3)
	hold("sense")
	h.scents.go(0.3)
	expect(h.scents.marks.is_empty(), "house scent marks on first/second use: %s/%s" % [first, h.scents.marks.size()])
	release("sense")
	h.scents.go(0.3)

func _audio() -> void:
	var i := AudioServer.get_bus_index("Effects")
	if i < 0: return
	var old: float = Cfg.v("audio/effects")
	var rest: Node3D = under.part(&"dunes").rest
	rest._hush(1.0)
	Cfg.put("audio/effects", 0.0)
	var muted := AudioServer.get_bus_volume_db(i)
	rest._hush(0.0)
	var after := AudioServer.get_bus_volume_db(i)
	expect(is_equal_approx(muted,after), "muted effects during and after resting %.2f / %.2f dB" % [muted,after])
	Cfg.put("audio/effects",old)

## What made the picture stand still (docs/under/REVIEW.md, stalls3 to stalls7). The times themselves: t_under_ways --only=smooth.
func _stalls(cat: Cat) -> void:
	var smoothed := []
	for m: Node in under.place.find_children("*", "MultiMeshInstance3D", true, false): if m.is_physics_interpolated(): smoothed.append(String(under.place.get_path_to(m)))
	expect(smoothed.is_empty(), "the engine smooths no field of small things, for that it would read it back from the card: %s" % [smoothed])
	for i in 900:
		if under._jobs.is_empty(): break
		await get_tree().process_frame
	expect(under._jobs.is_empty() and under.Reader._job < 0, "every job on another core comes to its end and is collected")
	var kept: Array = under.Giant._made.values().filter(func(l: Object) -> bool: return not l.points.is_empty())
	expect(not under.Giant._made.is_empty() and kept.is_empty(), "nobody keeps the points of the giant things after the build: %d" % kept.size())
	var late: Array = under.Reader.Close._shaders.keys().map(func(s: Shader) -> String: return s.resource_path).filter(func(path: String) -> bool: return not path in under.Reader.AGED)
	expect(not under.Reader.Close._shaders.is_empty() and late.is_empty(), "every shader that gets old down here is read while the program loads, not beside the game. Missing in Reader.AGED: %s" % [late])
	var lint: RefCounted = under.part(&"sneeze").face.lint
	var body: CatBody = cat.get_meta("body") if cat.has_meta("body") else null
	if body == null: return
	expect(lint._of == body and lint._on.size() == lint.PLACES.size() and not lint._on[0].visible, "the lint hangs in the fur before it is dusty")
	lint.show(body, 0.7)
	expect(lint._on[0].visible, "and it is seen when it is dusty")
	lint.show(body, 0.0)


func _drift() -> void:
	var d: Node3D = under.part(&"sneeze").drifts[0]
	var p := d.position + Vector3.RIGHT*0.25
	var before: float = d.deep_at(p)
	d.blow(d.position + Vector3.UP*10.0, Vector3.RIGHT, 7.0)
	expect(is_equal_approx(before,d.deep_at(p)), "a sneeze 10 m overhead changes dust depth %.3f to %.3f m" % [before,d.deep_at(p)])
	expect(Swept._fan != null, "sneeze mark prepared before first use")

func _blanket() -> void:
	var herd: Node = under.part(&"bunnies").herd
	var seat: RefCounted = herd.blanket
	var b := herd.list[0] as Bunny
	seat.seated[0] = b
	b.seat_no = 0
	b.sit_on(seat.place_of.bind(0))
	seat._throw(World.cat)
	for _i in 35: b.tick(1.0/60.0)
	expect(b.state != Bunny.SEAT or seat.wants(b), "after jumping mid-hop bunny seated=%s listed=%s" % [b.state == Bunny.SEAT,seat.wants(b)])
	b.fly(Vector3.UP*0.3)

func _sling(cat: Cat) -> void:
	var m: Node = under.part(&"metronome")
	m.swing.amp = 0.0
	m.swing.spring = 0.0
	m.swing.phase = 0.0
	var speed: float = m.swing.speed_of_weight().length()
	var v: Vector3 = m.rider._let_go(cat)
	expect(v.length() < 4.0, "stopped metronome speed=%.2f release=%s" % [speed,v])

func _rain(cat: Cat) -> void:
	var f: Node = under.part(&"storm").flock
	var mouth := cat.get_node(^"Mouth") as CatMouth
	var p := Props.make(&"coin", Transform3D(Basis.IDENTITY, cat.global_transform * Vector3(0.0,0.03,-0.22)), {}, false)
	var original: float = p.gravity_scale
	f.catch(p)
	f.fall()
	var temp: float = p.gravity_scale
	mouth._grab(p)
	expect(cat.holding == p, "picked up the rain coin")
	await under.leave(&"bellows")
	await wait(5)
	expect(cat.holding == p and Props.INSIDE.has_point(p.global_position), "coin arrived home in mouth")
	var home_g: float = p.gravity_scale
	mouth.drop()
	expect(is_equal_approx(p.gravity_scale,original), "gravity original/raining/held at home/dropped %.3f / %.3f / %.3f / %.3f" % [original,temp,home_g,p.gravity_scale])


