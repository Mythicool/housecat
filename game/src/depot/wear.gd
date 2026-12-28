extends Node3D
## A travelling carton has no physics body. The paws stay in charge and the hand
## holes face the nose. A ride can take the passenger and its carton together.
const Depot := preload("res://src/depot/depot.gd")
const Carton := preload("res://src/depot/carton.gd")
const COVER := Vector3(0.59, 0.33, 0.345)
static var now: Node3D

var kind: StringName
var size: Vector3
var box: Node3D
var _offset: Vector3
var _limit := 1.8
var _as_parcel := true
var _carried := false


static func put(what: StringName = &"box", dimensions := COVER, o := {}) -> Node3D:
	if not Depot.now or not Depot.now.inside: return null
	off(false)
	var piece := new()
	now = piece
	piece.kind = what
	piece.size = dimensions
	piece._limit = o.get("limit", 1.8)
	piece._as_parcel = o.get("disguise", true)
	piece._offset = o.get("offset", Vector3(0, 0.064, -0.025))
	Depot.now.place.add_child(piece)
	var opts := {"seed": 7, "tape": false, "hole": true, "label": &"white"}
	opts.merge(o, true)
	piece.box = Carton.open(piece, Kit.put(0, 0, 0, 90), dimensions, opts)
	piece.box.body.collision_layer = 0
	piece.box.flaps(o.get("flaps", 0.0))
	if piece._as_parcel: Depot.now.disguise = &"box"
	piece._follow(World.cat)
	piece.reset_physics_interpolation()
	return piece


static func off(burst := true) -> void:
	if not is_instance_valid(now): return
	var old: Node3D = now
	now = null
	if World.cat: (World.cat as Cat).pace_by(&"depot_wear", 1.0)
	if Depot.now and Depot.now.disguise == &"box" and old._as_parcel: Depot.now.disguise = &""
	old.set_physics_process(false)
	if not burst or not Depot.now or not Depot.now.inside:
		old.queue_free()
		return
	old.box.flaps(1.0)
	Sfx.play(&"depot_lid_burst", old.global_position)
	var fly := old.create_tween()
	fly.set_parallel()
	fly.tween_property(old, "position", old.position + Vector3.UP * 0.72 + old.basis.z * 0.38, 0.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(old, "rotation:x", -1.7, 0.32)
	fly.tween_property(old, "scale", Vector3.ONE * 0.01, 0.19).set_delay(0.18)
	fly.chain().tween_callback(old.queue_free)


func _physics_process(dt: float) -> void:
	var cat := World.cat as Cat
	if not Depot.now.inside or Depot.now.is_travelling:
		off(false)
		return
	if cat.wants_jump() or cat.mode == Cat.Mode.LEAP or cat.mode == Cat.Mode.CLIMB:
		off()
		return
	if _as_parcel and not _carried and cat.mode == Cat.Mode.RIDE and is_instance_valid(cat.stunt.on):
		if cat.stunt.on.is_in_group(&"depot_mover") or cat.stunt.on.get_parent().is_in_group(&"depot_mover"):
			_carried = true
			Bus.trick.emit(&"depot_box", "Nobody here", 30, cat.global_position)
	_follow(cat)


func _follow(cat: Cat) -> void:
	var fastest := CatGround.ZOOM if cat.zooming else (CatGround.RUN if cat.running else CatGround.TROT)
	cat.pace_by(&"depot_wear", minf(1.0, _limit / fastest))
	var sway := sin(cat.stride * TAU) * minf(absf(cat.speed), 1.8)
	var base := Basis(Vector3.UP, cat.yaw)
	global_transform = Transform3D(base * Basis(Vector3.BACK, sway * 0.016), cat.global_position + base * _offset + Vector3.UP * (cat.lift + absf(sway) * 0.004))
