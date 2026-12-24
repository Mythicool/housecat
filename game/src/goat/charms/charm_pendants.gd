class_name CharmPendants
extends Node
## The charms that are worn: each hangs on the ring of the collar beside the bell, swings with the cat, and lies against its chest.

const APART := 0.013             ## metres beside the bell
const LONG := 0.014              ## from the ring to the middle of a charm

var _hung: Array[MeshInstance3D] = []
var _bob := PackedVector3Array()
var _speed := PackedVector3Array()
var _body: CatBody


func _init() -> void:
	name = "Pendants"
	process_priority = 1           # after the body


func _ready() -> void: set_process(false)


func show_them(ids: Array) -> void:
	for m in _hung: m.queue_free()
	_hung.clear()
	_bob.clear()
	_speed.clear()
	_body = World.cat.get_meta("body") as CatBody if World.cat and World.cat.has_meta("body") else null
	set_process(_body != null and not ids.is_empty())
	if _body == null: return
	for id: StringName in ids:
		var m := MeshInstance3D.new()
		m.mesh = CharmShapes.charm(id)
		m.top_level = true
		m.layers = _body.bell.layers
		_body.add_child(m)
		_hung.append(m)
		_bob.append(Vector3.INF)
		_speed.append(Vector3.ZERO)


func _process(dt: float) -> void:
	if not is_instance_valid(_body) or _body.skel == null: return
	var h: Dictionary = _body._hang
	var pivot := Vector3.ZERO
	var out := Vector3.ZERO
	var side := Vector3.ZERO
	for i in 4:
		var m: Transform3D = _body.skel.get_bone_global_pose(h.bones[i]) * h.from[i]
		pivot += m * (h.pivot as Vector3) * h.weights[i]
		out += m.basis * (h.out as Vector3) * h.weights[i]
		side += m.basis.x * h.weights[i]
	pivot = _body.global_transform * pivot
	out = (_body.global_basis * out).normalized()
	side = (_body.global_basis * side).normalized()
	for i in _hung.size():
		var s := (1.0 if i == 0 else -1.0)
		var from := pivot + side * s * APART + out * 0.002
		var away := (out + side * s * 0.35).normalized()
		if not _bob[i].is_finite() or _bob[i].distance_to(from) > 0.2 or dt <= 0.0:
			_bob[i] = from + (Vector3.DOWN + away * 0.4).normalized() * LONG
			_speed[i] = Vector3.ZERO
		else:
			var step := minf(dt, 0.05) / 2.0
			for k in 2:
				_speed[i] = (_speed[i] + Vector3.DOWN * 9.8 * step) * exp(-2.2 * step)
				var was := _bob[i]
				var way := (_bob[i] + _speed[i] * step - from).normalized()
				var into := way.dot(away)
				if into < 0.30: way = (way + away * (0.30 - into)).normalized()
				_bob[i] = from + way * LONG
				_speed[i] = (_bob[i] - was) / step
		var up := (from - _bob[i]).normalized()
		var front := (away - up * away.dot(up)).normalized()
		_hung[i].global_transform = Transform3D(Basis(up.cross(front), up, front), from)
