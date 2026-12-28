class_name DeedMarks
extends Node3D
## What the key "sense" shows of the deed: a warm line where the cheek has been, and a paw with the name of the thing. A nose that owns one of the five great pieces also knows which are missing.
## Scents clears its own marks every second, so these are kept here. They are made when somebody looks for the first time, and cost nothing while nobody does.

const HIGH := 0.24               ## of the band in which the scent rises
const GOLD := Color(1.0, 0.76, 0.30)
const PALE := Color(0.86, 0.90, 0.95, 0.62)
const FAR := 9.0
const MOST := 12                 ## names at the same time, the nearest ones
const FLASH := 1.7               ## seconds that a new line can be seen without the key

static var _mat: ShaderMaterial

var deed: Deed
var amount := 0.0
var _lines := {}                 ## id -> [MeshInstance3D, what it hangs on]
var _anchors := {}               ## marks without a line still remember their moving thing
var _names := {}                 ## id -> Control
var _hot := {}                   ## id -> seconds that it still glows by itself
var _flat: Control
var _sum: Ink
var _shown := false


func _init(of: Deed) -> void:
	deed = of
	name = "DeedMarks"
	top_level = true


func _ready() -> void: set_process(false)


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"sense"): set_process(true)


func clear() -> void:
	for id: StringName in _lines.keys(): _drop(id)
	for id: StringName in _names.keys(): _names[id].queue_free()
	_names.clear()
	_hot.clear()
	_anchors.clear()


func _exit_tree() -> void: if is_instance_valid(_flat): _flat.queue_free()


## The line has become another one.
func forget(id: StringName) -> void:
	_drop(id)
	_anchors.erase(id)
	if _names.has(id):
		(_names[id] as Node).queue_free()
		_names.erase(id)


func _drop(id: StringName) -> void:
	if not _lines.has(id): return
	(_lines[id][0] as Node).queue_free()
	_lines.erase(id)


func flash(id: StringName) -> void:
	_hot[id] = FLASH
	set_process(true)


static func _hud() -> Control: return World.ui.get("hud") as Control if World.ui else null


func _process(dt: float) -> void:
	var hud := _hud()
	amount = hud.scents.amount if hud and hud.visible else (move_toward(amount, 1.0 if Input.is_action_pressed(&"sense") and World.state == &"playing" else 0.0, dt * 5.0))
	if amount <= 0.0 and _hot.is_empty():
		if _shown: _hide()
		if not Input.is_action_pressed(&"sense") or World.state != &"playing": set_process(false)
		return
	_shown = true
	for id: StringName in _hot.keys():
		_hot[id] -= dt
		if _hot[id] <= 0.0 or not deed.mine.has(id): _hot.erase(id)
	for id: StringName in deed.mine: _draw_line(id)
	if hud and hud.visible: _draw_names(hud)


func _hide() -> void:
	_shown = false
	for l: Array in _lines.values(): (l[0] as Node3D).visible = false
	if is_instance_valid(_flat): _flat.visible = false


# =====================================================================  the line on the thing

func _draw_line(id: StringName) -> void:
	var glow := maxf(amount, smoothstep(0.0, 0.8, float(_hot.get(id, 0.0))) * 1.3)
	if glow <= 0.0:
		if _lines.has(id): (_lines[id][0] as Node3D).visible = false
		return
	if not _lines.has(id):
		var path: PackedVector3Array = deed.mine[id]
		if path.size() < 2: return
		var m := MeshInstance3D.new()
		m.mesh = _band(path)
		m.material_override = _paint()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_lines[id] = [m, Belongings.anchor(id) if Belongings.moves(id) else null]
	var line := _lines[id][0] as MeshInstance3D
	var on: Variant = _lines[id][1]
	if is_instance_valid(on): line.global_transform = (on as Node3D).get_global_transform_interpolated()
	line.visible = not Belongings.moves(id) or is_instance_valid(on)
	line.set_instance_shader_parameter(&"glow", glow)


static func _paint() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/goat/deed_mark.gdshader")
	return _mat


## An upright band along the way of the cheek.
static func _band(path: PackedVector3Array) -> ArrayMesh:
	var line := PackedVector3Array()
	for k in path.size():                        # the cheek nods, the line does not
		var sum := Vector3.ZERO
		var n := 0
		for i in range(maxi(k - 2, 0), mini(k + 2, path.size() - 1) + 1):
			sum += path[i]
			n += 1
		line.append(Vector3(path[k].x, sum.y / n, path[k].z))
	var long := 0.0
	for k in range(1, line.size()): long += line[k].distance_to(line[k - 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var gone := 0.0
	for k in line.size():
		if k > 0: gone += line[k].distance_to(line[k - 1])
		var way := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).slide(Vector3.UP).normalized()
		for v: float in [0.0, 1.0]:
			st.set_normal(Vector3(-way.z, 0.0, way.x))
			st.set_uv(Vector2(gone, v))
			st.set_uv2(Vector2(long, 0.0))
			st.add_vertex(line[k] + Vector3.UP * (v - 0.20) * HIGH)
	return st.commit()


# =====================================================================  the names

func _draw_names(hud: Control) -> void:
	if not is_instance_valid(_flat):
		_flat = Control.new()
		_flat.name = "DeedNames"
		_flat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(_flat)
	_flat.visible = amount > 0.0
	_flat.modulate.a = amount
	if amount <= 0.0: return
	var cam := get_viewport().get_camera_3d()
	var list := []
	for id: StringName in deed.mine: list.append([id, true])
	var big := deed.big()
	if big > 0 and big < Belongings.BIG.size(): for id: StringName in Belongings.BIG: if not deed.mine.has(id): list.append([id, false])
	var close := []
	for row: Array in list:
		var at := _place_of(row[0])
		if at == Vector3.INF: continue
		var far := at.distance_to(cam.global_position)
		if far < (FAR if row[1] else 30.0): close.append([far, row[0], row[1], at])
	close.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var seen := {}
	for row: Array in close.slice(0, MOST):
		var c := _name_of(row[1], row[2])
		c.visible = _put(c, row[3], cam)
		seen[c] = true
	for c: Control in _names.values(): if not seen.has(c): c.visible = false
	_tell_sum(big)


func _place_of(id: StringName) -> Vector3:
	var path: PackedVector3Array = deed.mine.get(id, PackedVector3Array())
	if not Belongings.moves(id): return Belongings.middle(id) if path.is_empty() else path[path.size() / 2]
	# Reuse the line's anchor instead of searching the whole house each picture.
	var on: Node3D = null
	if _lines.has(id) and is_instance_valid(_lines[id][1]): on = _lines[id][1]
	elif is_instance_valid(_anchors.get(id)): on = _anchors[id]
	else:
		on = Belongings.anchor(id)
		_anchors[id] = on
	if path.is_empty(): return on.global_position + Vector3.UP * 0.3 if is_instance_valid(on) else Vector3.INF
	var p := path[path.size() / 2]
	return on.get_global_transform_interpolated() * p if is_instance_valid(on) else Vector3.INF


func _name_of(id: StringName, owned: bool) -> Control:
	var key: StringName = id if owned else StringName("?" + id)
	if _names.has(key): return _names[key]
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint := GOLD if owned else PALE
	var d := Ink.drawing(&"paw", 40.0 if id in Belongings.BIG else 30.0, tint, Ink.CRAYON, 1.5).outlined()
	d.position = d.size * -0.5
	c.add_child(d)
	var i := Ink.new(Belongings.title(id) if owned else "not yet: " + Belongings.title(id), 27.0, Ink.CHALK if owned else PALE, Ink.PEN, {"weight": 1.15}).outlined()
	i.position = Vector2(i.size.x * -0.5, 22.0)
	c.add_child(i)
	_flat.add_child(c)
	_names[key] = c
	return c


func _put(c: Control, at: Vector3, cam: Camera3D) -> bool:
	if cam.is_position_behind(at): return false
	var wide := get_viewport().get_visible_rect().size
	var p := cam.unproject_position(at) * (1080.0 / wide.y)
	c.position = p
	c.scale = Vector2.ONE * clampf(1.2 - at.distance_to(cam.global_position) * 0.055, 0.62, 1.05)
	return p.x > 40.0 and p.y > 90.0 and p.x < 1080.0 * wide.x / wide.y - 40.0 and p.y < 1010.0


## "3 of 5": how much is missing until the whole house is signed over.
func _tell_sum(big: int) -> void:
	var words := "" if big == 0 else ("%d of 5. Then the house is MINE." % big if big < 5 else "The house is MINE.")
	if words == "":
		if is_instance_valid(_sum): _sum.visible = false
		return
	if not is_instance_valid(_sum):
		_sum = Ink.new(words, 34.0, GOLD, Ink.PEN, {"weight": 1.25}).outlined()
		_flat.add_child(_sum)
	_sum.put(words)
	_sum.visible = true
	_sum.position = Vector2((_flat.get_parent() as Control).size.x * 0.5 - _sum.size.x * 0.5, 74.0)
