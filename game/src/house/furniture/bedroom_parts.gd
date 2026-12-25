class_name BedroomParts
extends RefCounted
## Shared dimensions keep contact heights and the loose-object list in agreement.

const BED := Vector3(4.65, 0, 0.145)
const LEFT := Vector3(3.40, 0, -0.52)
const RIGHT := Vector3(5.99, 0, -0.49)
const LEFT_TOP := 0.56
const RIGHT_TOP := 0.515
const DRESSER := Vector3(3.13, 0, 4.66)
const DRESSER_TOP := 0.94
const SHELF_TOP := 1.30
const CREAM := Color(0.94, 0.90, 0.80)
const BLUE := Color(0.37, 0.49, 0.54)
const WOOL := Color(0.57, 0.31, 0.23)
const PAINT := Color(0.76, 0.78, 0.69)


static func m(k: Kit, name: StringName, tint := Color.WHITE) -> Material:
	return KitchenParts.m(k, name, tint)


static func block(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat: StringName, tint := Color.WHITE, bevel := 0.003) -> StaticBody3D:
	k.box(size, at, m(k, mat, tint), bevel)
	return Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func leg(root: Node3D, k: Kit, x: float, z: float, height: float, mat := &"oak") -> void:
	k.tube([Vector3(x, height, z), Vector3(x, 0.006, z)], [0.024, 0.016], Kit.HERE, m(k, mat), false, 1, 8)
	Kit.solid(root, Vector3(0.044, height, 0.044), k.frame * Kit.put(x, height * 0.5, z), &"wood", Mats.color(mat))


static func pull(k: Kit, at: Vector3) -> void:
	KitchenParts.bar(k, at + Vector3(-0.055, 0, 0), at + Vector3(0.055, 0, 0), 0.025, 0.004, m(k, &"brass"))


## A broad, safe landing is more useful than a single enormous box filling the space beneath it.
static func shelf(root: Node3D, k: Kit, size: Vector3, at: Transform3D, mat := &"oak", tint := Color.WHITE) -> void:
	k.slab(size, 0.012, at, m(k, mat, tint))
	Kit.solid(root, size, k.frame * at, Mats.surf(mat), Mats.color(mat, tint))


static func lamp(root: Node3D, at: Transform3D, id: StringName, ceramic: bool) -> void:
	var node := Node3D.new()
	node.name = "BedLampLeft" if ceramic else "BedLampRight"
	node.transform = at
	root.add_child(node)
	var k := Kit.new()
	if ceramic:
		_stoneware(k)
	else:
		_reading_stand(k)
	var brass := m(k, &"brass")
	k.cylinder(0.009, 0.036, Vector3(0, 0.170, 0), brass, 0.001)
	LivingTables._socket(k, brass, 0.213, 0.016, 0.243)
	# A wider bell on the pot and a straighter shade on the tall stem.
	var upper := 0.074 if ceramic else 0.089
	# Keep the weave visible close up when the reading lights come on.
	var linen := Fixtures.shade_mat(Color("ead9b7") if ceramic else Color("cad2b8")) as ShaderMaterial
	linen.set_shader_parameter("strength", 0.16)
	LivingTables._shade(k, [[0.116, 0.190], [upper, 0.370]], brass, 0.213, 0.016, linen)
	k.sphere(Vector3(0.023, 0.032, 0.023), Vector3(0, 0.272, 0), Fixtures.glow_mat(Color(1.0, 0.90, 0.78)), 18)
	k.build(node, "Lamp")
	Kit.solid(node, Vector3(0.13, 0.19, 0.13), Kit.put(0, 0.095, 0), &"ceramic" if ceramic else &"metal", Mats.color(&"glazed_ceramic", BLUE) if ceramic else Mats.color(&"brass"))
	if World.light != null:
		World.light.add_lamp(id, node, Color(1.0, 0.84, 0.64), 0.34 if ceramic else 0.29, 3.8, Vector3(0, 0.272, 0))
		LivingShade.soften(id, 37.0 if ceramic else 42.0, 125.0, Color(0.112, 0.084, 0.056), 0.55, 0.36)
		var bulb := World.light.lamps[id].light as OmniLight3D
		bulb.shadow_caster_mask &= ~LivingShade.LAYER
	_cord(root, at, ceramic)


static func _belly(y: float) -> float:
	return 0.073 - 3.8 * (y - 0.075) * (y - 0.075)


static func _stoneware(k: Kit) -> void:
	var glaze := m(k, &"glazed_ceramic", Color("537b83"))
	var profile := [[0, 0], [0.045, 0], [0.048, 0.002], [0.048, 0.007], [0.052, 0.009], [0.060, 0.017]]
	for i in 15:
		var y := 0.026 + i * 0.008
		profile.append([_belly(y), y])
	profile.append_array([[0.049, 0.150], [0.036, 0.159], [0.026, 0.164], [0.023, 0.168],
		[0.022, 0.173], [0.023, 0.175], [0.023, 0.178], [0, 0.178]])
	k.lathe(profile, Kit.HERE, glaze, 0.0, 48)
	k.lathe([[0.021, 0.177], [0.024, 0.178], [0.024, 0.181], [0.013, 0.185],
		[0.012, 0.189], [0, 0.189]], Kit.HERE, m(k, &"brass"), 0.0, 24)
	# Thin painted rings follow the turning, sharing the glaze material.
	for y: float in [0.027, 0.032, 0.131, 0.135]:
		k.tint = CREAM if y in [0.032, 0.131] else Color("29444e")
		k.lathe([[_belly(y) + 0.0002, y], [_belly(y + 0.0016) + 0.0002, y + 0.0016]], Kit.HERE, glaze, 0, 48)
	# Alternating ivory and celadon sprigs curve with the body. The narrow
	# sheets sit less than half a millimetre above the faceted clay.
	for i in 8:
		var azimuth := i * TAU / 8.0
		var turn := 1 if i % 2 == 0 else -1
		var stem := func(y: float) -> float: return azimuth + turn * 0.073 * sin((y - 0.058) * 44.0)
		k.tint = Color("e8d9b1") if turn > 0 else Color("b3cabc")
		k.sheet(1, 12, func(u: float, v: float) -> Vector3:
			var y := 0.119 - 0.080 * v
			return _slip(stem.call(y) + (u - 0.5) * 0.019, y), Kit.HERE, glaze, Vector2(0.002, 0.080))
		for j in 6:
			var h := 0.043 + j * 0.012
			var start: float = stem.call(h)
			var spread := turn * (1.0 if j % 2 == 0 else -1.0) * (0.255 - 0.015 * j)
			k.sheet(2, 6, func(u: float, v: float) -> Vector3:
				var t := 1.0 - v
				var angle := start + spread * pow(t, 0.73) + (u - 0.5) * (0.124 * sin(t * PI) + 0.002)
				return _slip(angle, h + t * 0.019), Kit.HERE, glaze, Vector2(0.009, 0.022))
		k.tint = Color("e6aa5d")
		k.sphere(0.0034, _slip(stem.call(0.120), 0.120), glaze, 8)


static func _slip(angle: float, y: float) -> Vector3:
	var r := _belly(y) + 0.00034
	return Vector3(r * sin(angle), y, r * cos(angle))


static func _reading_stand(k: Kit) -> void:
	var brass := m(k, &"brass", Color("eee2d5"))
	k.lathe([[0, 0], [0.067, 0], [0.070, 0.002], [0.070, 0.007], [0.068, 0.009],
		[0.065, 0.010], [0.065, 0.012], [0.060, 0.014], [0.048, 0.016], [0.026, 0.022],
		[0.019, 0.026], [0.017, 0.032], [0.016, 0.035], [0.014, 0.036], [0.014, 0.039],
		[0.010, 0.041], [0.010, 0.145], [0.014, 0.146], [0.014, 0.149], [0.015, 0.152],
		[0.019, 0.158], [0.020, 0.165], [0.018, 0.169], [0.013, 0.172], [0, 0.172]], Kit.HERE, brass, 0, 36)
	k.lathe([[0.012, 0.039], [0.014, 0.044], [0.015, 0.051], [0.014, 0.061],
		[0.011, 0.080], [0.0105, 0.104], [0.012, 0.132], [0.013, 0.141], [0.012, 0.147]],
		Kit.HERE, m(k, &"walnut", Color("af8c76")), 0, 24)
	k.tint = Color("bfa280")
	for y: float in [0.035, 0.144, 0.152]:
		k.cylinder(0.0155, 0.002, Vector3(0, y, 0), brass, 0.0006)
	var knob := Kit.put(0.012, 0.209, 0.006, 0, 0, -90)
	k.cylinder(0.0032, 0.019, knob, brass, 0)
	k.lathe([[0.004, 0.016], [0.006, 0.017], [0.006, 0.025], [0.004, 0.026], [0, 0.026]], knob, m(k, &"black_metal"), 0.0, 12)


static func _cord(root: Node3D, at: Transform3D, left: bool) -> void:
	# Both lamps reach the existing outlet. The long lead rests in the
	# narrow space between the headboard posts and the rear feet.
	var wire := Kit.new()
	var rubber := m(wire, &"rubber", Color("a69884"))
	var plug := Vector3(3.60, 0.3095 if left else 0.2705, -0.932)
	var back := -0.110 if left else -0.115
	var line := [at * Vector3(0, 0.007, -0.035), at * Vector3(0, 0.003, -0.077),
		at * Vector3(0, 0.003, back + 0.009), at * Vector3(0.001, -0.001, back - 0.005),
		at * Vector3(0.003, -0.019, back - 0.011), at * Vector3(0.005, -0.068, back - 0.023)]
	if left:
		line.append_array([Vector3(3.37, 0.396, -0.778), Vector3(3.398, 0.282, -0.812),
			Vector3(3.453, 0.229, -0.844), Vector3(3.533, 0.226, -0.861), Vector3(3.572, 0.276, -0.870)])
	else:
		line.append_array([Vector3(6.061, 0.313, -0.771), Vector3(6.07, 0.165, -0.803), Vector3(6.033, 0.046, -0.85),
			Vector3(5.98, 0.009, -0.865), Vector3(5.90, 0.003, -0.869), Vector3(5.77, 0.003, -0.869),
			Vector3(5.48, 0.003, -0.869), Vector3(4.97, 0.003, -0.869), Vector3(4.34, 0.003, -0.869),
			Vector3(4.02, 0.003, -0.869), Vector3(3.85, 0.003, -0.869), Vector3(3.765, 0.004, -0.869),
			Vector3(3.714, 0.014, -0.877), Vector3(3.65, 0.071, -0.892), Vector3(3.631, 0.19, -0.894), Vector3(3.611, 0.235, -0.882)])
	line.append(plug + Vector3(-0.008 if left else 0.003, -0.009, 0.047))
	line.append(plug + Vector3(0, 0, 0.026))
	wire.tube(line, 0.0027, Kit.HERE, rubber, true, 0, 7)
	wire.lathe([[0.011, 0], [0.013, 0.002], [0.013, 0.013], [0.010, 0.019], [0.005, 0.021],
		[0.004, 0.032], [0, 0.032]], Kit.put(plug.x, plug.y, plug.z, 0, 90), rubber, 0.0, 16)
	for i in 3:
		wire.cylinder(0.005, 0.0015, Kit.put(plug.x, plug.y, plug.z + 0.022 + i * 0.003, 0, 90), rubber, 0.0)
	wire.build(root, "LampCord")
