class_name RoofFall
extends Node3D
## The snow above the porch only waits for a reason: a thunder meow, a ball of snow at the wall, a cat that is thrown against it. Some crumbs first, a long sigh, and then all of it at once.
## It pours over the gutter like a curtain (the vertices beyond the edge fall), lies in one ridge along the wall, and whoever stood there looks out of it with two ears.
##   Porch.now.roof   hangs, drop(why)

const EDGE := 5.95               ## where the gutter is
const LONG := 6.4                ## metres of snow that slide over it
const X0 := -6.95
const X1 := -2.10
const RIDGE := 0.40
const WARNS := 0.75              ## seconds of crumbs before it goes
const POURS := 1.5

var hangs := true
var falls := 0                   ## for the tests
var buried := 0
var _t := -1.0
var _slab: MeshInstance3D
var _mat: ShaderMaterial
var _ice := {}                   ## [multimesh, number] -> where it hung
var _puff := 0.0
var _hit := false


func _ready() -> void:
	name = "RoofFall"
	_slab = World.house.garden.roof_snow
	if _slab == null: return
	var m := _slab.mesh.surface_get_material(0) if _slab.material_override == null else _slab.material_override
	if m is ShaderMaterial:
		_mat = m.duplicate() as ShaderMaterial
		var s := Shader.new()
		s.code = _mat.shader.code.replace("void fragment() {", """void fragment() {
	// what falls is torn into flakes and lumps, the lower the more
	if (fallen > 0.0 && noise(vec2(wp.x * 11.0, wp.y * 4.0 + slide * 2.5)) * 0.62 + noise(vec2(wp.x * 37.0, wp.y * 17.0 + slide * 7.0)) * 0.38 > 0.92 - 0.30 * min(fallen, 1.7)) discard;
""").replace("void vertex() {", """uniform float slide = 0.0;
varying float fallen;
void vertex() {
	fallen = 0.0;
	if (slide > 0.0) {
		float over = VERTEX.z + slide * 0.92 - 5.95;
		VERTEX.z += slide * 0.92;
		VERTEX.y -= slide * 0.387;
		if (over > 0.0) {
			fallen = over;
			float rag = 0.5 + 0.5 * sin(VERTEX.x * 9.0 + slide * 3.0) * sin(VERTEX.x * 23.0 + 1.0);
			VERTEX.z = 5.95 + (0.30 + 0.16 * rag) * (1.0 - exp(-over * 1.7)) + 0.05 * sin(VERTEX.x * 17.0 + over * 9.0);
			VERTEX.y = max(mix(VERTEX.y, 2.62 - over * (1.35 + 0.35 * rag), smoothstep(0.0, 0.22, over)), -0.12);
		}
	}""")
		_mat.shader = s
		_slab.material_override = _mat
	Bus.noise.connect(_heard)
	set_physics_process(false)


func _heard(p: Vector3, loud: float, kind: StringName, source: Node) -> void:
	if not hangs or _t >= 0.0 or loud < 0.8 and not (source is SnowBall and loud > 0.5) or absf(p.x + 4.5) > 3.4 or p.z < 3.2 or p.z > 9.5: return
	if kind in [&"door", &"voice"]: return
	drop(kind)


func drop(_why := &"") -> void:
	if not hangs or _slab == null or _mat == null: return
	hangs = false
	falls += 1
	_t = 0.0
	_hit = false
	set_physics_process(true)
	Sfx.play(&"snow_slide", Vector3(-4.5, 2.6, EDGE), 6.0)


func _physics_process(dt: float) -> void:
	_t += dt
	var at := Vector3(randf_range(X0, X1), 2.55, EDGE + 0.12)
	if _t < WARNS:
		if randf() < dt * 40.0 * _t: SnowCat.puff(at, 3, 0.3, Vector3.DOWN * 0.5)
		return
	var u := clampf((_t - WARNS) / POURS, 0.0, 1.0)
	_mat.set_shader_parameter("slide", maxf(LONG * u * u, 0.001))
	_puff -= dt
	if _puff <= 0.0 and u < 0.97:
		_puff = 0.05
		SnowCat.puff(at, 14, 0.9, Vector3(0.0, -1.6, 0.6))
		SnowCat.puff(Vector3(at.x, 0.15, at.z + 0.1), 10, 1.5, Vector3(0.0, 1.0, 1.1))
	if u > 0.25: Porch.now.field.pile(X0 + 0.45, X1 - 0.45, EDGE + 0.28, 0.42, RIDGE * dt / (POURS * 0.75))
	if u > 0.22 and not _hit:
		_hit = true
		_icicles_go()
		_bury()
	if u >= 1.0:
		_slab.visible = false
		_slab.set_meta(&"gone", true)                    # VisibleRooms shows the roof and hides it
		_mat.set_shader_parameter("slide", 0.0)
		_t = -1.0
		set_physics_process(false)
		World.noise(Vector3(-4.5, 0.0, EDGE), 0.75, &"thud", self)


## Who stood below it?
func _bury() -> void:
	var cat := World.cat as Cat
	if cat == null: return
	if cat.camera: cat.camera.kick(0.35)
	var ball := Porch.now.ball
	var p := cat.global_position
	if p.x < X0 or p.x > X1 or absf(p.z - EDGE - 0.25) > 0.62 or p.y > 1.4: return
	buried += 1
	if ball.on: ball._grow(0.12)
	elif cat.mode == Cat.Mode.GROUND: cat.flop()
	Porch.now.cat_in.coat = 1.0
	Bus.trick.emit(&"avalanche", "Buried", 50, p)
	Bus.moment.emit(0.8, p)
	get_tree().create_timer(1.6, true, true).timeout.connect(func() -> void:
		Bus.thought.emit("The sky fell. On purpose.", 3.0)
		if cat.mode == Cat.Mode.FLOP: cat.stunt.rise()
		Porch.now.cat_in.shake())


func _icicles_go() -> void:
	for i in 3:
		var n := World.house.garden.find_child("Icicles%d" % i, true, false) as MultiMeshInstance3D
		if n == null: continue
		for k in n.multimesh.instance_count:
			var x := n.multimesh.get_instance_transform(k)
			if x.origin.z < 5.0 or x.origin.x < X0 or x.origin.x > X1: continue
			_ice[[n.multimesh, k]] = x
			n.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), x.origin))
	for i in 5: get_tree().create_timer(0.12 + 0.13 * i, true, true).timeout.connect(func() -> void: Sfx.play(&"ice_break" if randf() < 0.6 else &"ice_ring", Vector3(randf_range(X0, X1), 0.2, EDGE + 0.2), 2.0))


## New snow over night.
func back() -> void:
	hangs = true
	_t = -1.0
	set_physics_process(false)
	if _slab:
		_slab.visible = true
		_slab.set_meta(&"gone", null)
	if _mat: _mat.set_shader_parameter("slide", 0.0)
	for key: Array in _ice: (key[0] as MultiMesh).set_instance_transform(key[1], _ice[key])
	_ice.clear()
