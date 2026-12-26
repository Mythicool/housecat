extends Node3D
## One tear out of the great eye. It takes two seconds down to the floor, wobbles on its way, and bursts there. As big as a bucket.
##   fall(from)

const Cloud := preload("res://src/under/sneeze/cloud.gd")
const PULL := 7.0
const RADIUS := 0.17

var falls := false
var landed := 0                  ## for the tests

var _drop: MeshInstance3D
var _v := 0.0
var _t := 0.0


func build(_under: Node3D) -> void:
	name = "Tear"
	_drop = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = RADIUS
	s.height = RADIUS * 2.0
	s.radial_segments = 40
	s.rings = 20
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/under/above/tear.gdshader")
	s.material = m
	_drop.mesh = s
	_drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drop)
	visible = false


func fall(from: Vector3) -> void:
	falls = true
	_v = 0.0
	_t = 0.0
	visible = true
	global_position = from + Vector3(0.4, -0.3, 0.0)
	Sfx.play(&"drip", global_position, 24.0, 0.5)


func tick(dt: float) -> void:
	if not falls: return
	_t += dt
	_v += PULL * dt
	var to := global_position + Vector3.DOWN * _v * dt
	var hit := (World.cat as Cat).ray(global_position, to + Vector3.DOWN * RADIUS)
	global_position = to
	var w := 0.16 * sin(_t * 19.0) * exp(-_t * 0.5) + minf(_v * 0.012, 0.16)
	_drop.scale = Vector3(1.0 - w * 0.5, 1.0 + w, 1.0 - w * 0.5)
	if hit.is_empty() and to.y > 0.3: return
	falls = false
	visible = false
	landed += 1
	var at: Vector3 = hit.position if not hit.is_empty() else to
	Sfx.play(&"splash", at, 6.0, 0.7)
	Sfx.play(&"plop", at, 8.0, 0.5)
	Grains.toss(&"splash", at + Vector3.UP * 0.05, Vector3.UP * 2.4, 26, 2.2, Color(0.80, 0.87, 0.90))
	Cloud.puff(self.get_parent(), at, 0.45)
	var cat := World.cat as Cat
	if cat.global_position.distance_to(at) < 1.6:
		cat.launch((cat.global_position - at).normalized() * 1.6 + Vector3.UP * 2.6, &"tear")
		Bus.trick.emit(&"under_tear", "Tears of joy", 30, at)


func stop() -> void:
	falls = false
	visible = false
