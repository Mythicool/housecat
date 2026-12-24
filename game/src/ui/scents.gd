class_name Scents
extends Control
## The senses of the cat, as long as the key "sense" is held: the colours of a cat, sounds through the walls (Space.sense), and marks where the wish on the note can come true, where the human is
## and where a need finds help, and the nearest lost bell. Marks shine through walls, what lies outside of the picture waits at its edge. Hud calls go() in every picture.

const NEEDS := {&"hunger": "d:eat", &"thirst": "d:drink", &"litter": "d:litter", &"claws": "m:scratched"}
const EDGE := Vector2(150.0, 130.0)

var hud: Control
var held := 0.0                  ## seconds that the key is held
var amount := 0.0
var marks: Array = []            ## [place, node, is it Robin]
var _again := 0.0
var _eyes := ColorRect.new()
var _mat := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The colours lie under everything else that is flat, in real pixels.
func make_eyes(under: CanvasLayer) -> void:
	_eyes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://shaders/ui/sense.gdshader")
	_eyes.material = _mat
	_eyes.visible = false
	under.add_child(_eyes)
	under.move_child(_eyes, 0)


func show_eyes(share: float) -> void:
	_eyes.visible = share > 0.0
	_mat.set_shader_parameter(&"amount", share)


func go(dt: float) -> void:
	var on := Input.is_action_pressed(&"sense") and World.state == &"playing"
	held = held + dt if on else 0.0
	if not on and amount <= 0.0: return
	amount = move_toward(amount, 1.0 if on else 0.0, dt * 5.0)
	Space.sense = amount
	show_eyes(amount)
	modulate.a = amount
	_again -= dt
	if on and _again <= 0.0:
		_again = 1.5
		_smell()
	if amount <= 0.0:
		_clear()
		_again = 0.0
		return
	for m: Array in marks: _place(m)


func _clear() -> void:
	for m: Array in marks: (m[1] as Node).queue_free()
	marks.clear()


func _smell() -> void:
	_clear()
	var w: Dictionary = hud.call(&"wish_now")
	if not w.is_empty():
		for l: Array in Whereabouts.find(w.event, w.when): _mark(l[0], l[1], &"circle", Color(1.0, 0.36, 0.26))
	var s := World.sim as Sim
	if s:
		for n: StringName in NEEDS:
			if s.needs.value[n] < 0.62: continue
			for l: Array in Whereabouts.find(NEEDS[n]).slice(0, 1): _mark(l[0], "", hud.get("SIGNS")[n], Color(0.62, 0.86, 1.0))
	if Charms.me and Charms.me.bells:            # the nearest bell that is still lost
		var b := Charms.me.bells.nearest()
		if b: _mark(b.place(), "a bell", &"bell", Color(1.0, 0.80, 0.36))
	if World.human: _mark(World.human.global_position + Vector3.UP * 1.5, "the human", &"eye", Color(1.0, 0.86, 0.45), true)


func _mark(at: Vector3, words: String, what: StringName, tint: Color, robin := false) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := Ink.drawing(what, 58.0 if what == &"circle" else 34.0, tint, Ink.CRAYON, 1.5).outlined()
	d.position = d.size * -0.5
	c.add_child(d)
	if words != "" and World.cat: words += " %d m" % maxi(roundi(at.distance_to((World.cat as Node3D).global_position)), 1)
	if words != "":
		var i := Ink.new(words, 31.0, Ink.CHALK, Ink.PEN, {"weight": 1.15}).outlined()
		i.position = Vector2(i.size.x * -0.5, 30.0)
		c.add_child(i)
	add_child(c)
	marks.append([at, c, robin])


func _place(m: Array) -> void:
	var cam := World.cam
	var p: Vector3 = m[0]
	if m[2] and World.human: p = World.human.global_position + Vector3.UP * 1.5
	var size_ := Vector2(hud.size.x, 1080.0)
	var look := cam.global_transform.affine_inverse() * p
	var at := size_ * 0.5
	if look.z < -0.05: at = cam.unproject_position(p) * (1080.0 / get_viewport().get_visible_rect().size.y)
	var low := EDGE
	var high := size_ - EDGE
	if look.z >= -0.05 or at.x < low.x or at.x > high.x or at.y < low.y or at.y > high.y:
		var way := Vector2(look.x, -look.y)                  # outside of the picture: on the edge, in its direction
		if look.z >= 0.0: way.y = absf(way.y) + 0.3
		way = way.normalized() if way.length() > 0.001 else Vector2.DOWN
		var half := (high - low) * 0.5
		at = size_ * 0.5 + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	(m[1] as Control).position = at
	(m[1] as Control).scale = Vector2.ONE * clampf(1.25 - p.distance_to(cam.global_position) * 0.05, 0.75, 1.15)
