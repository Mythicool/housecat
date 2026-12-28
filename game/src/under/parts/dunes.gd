extends Node3D
## The quiet end of the hall: hills of giant wool, seven copper pipes, warm air that carries, and a place in the sun.
## Others use it like this:   var d := Under.now.part(&"dunes")
##   d.is_loafing()      the cat has rested on the cushion in the sun for more than 3.5 s (T7: come and sit down)
##   d.sun_place()       the middle of that cushion, world
##   d.land.at(x, z)     the height of the wool

const ORDER := 40
const Giant := preload("res://src/under/giant.gd")
const Work := preload("res://src/under/shell_work.gd")
const Wool := preload("res://src/under/dunes/wool.gd")
const Land := preload("res://src/under/dunes/land.gd")
const Wear := preload("res://src/under/dunes/wear.gd")
const Organ := preload("res://src/under/dunes/organ.gd")
const Rest := preload("res://src/under/dunes/rest.gd")
const Letters := preload("res://src/under/spire/letters.gd")
const BALLS := [[Vector2(27.6, -9.6), 15.0, Color(0.55, 0.16, 0.10)], [Vector2(31.6, -8.3), 11.0, Color(0.72, 0.60, 0.34)]]

var wool := Wool.new()
var land := Land.new()
var wear: Wear
var organ: Organ
var rest: Rest
var cost_usec := 0
var _last_y := 0.0
var _before := 0.0
var _falls := 0.0                             ## metres per second, downwards


func build(under: Node3D) -> void:
	set_physics_process(false)
	var zone: Node3D = under.call(&"zone", &"dunes")
	await wool.prepare(self, under)
	await _hills(zone, under)
	await _toys(zone, under)
	organ = Organ.new()
	zone.add_child(organ)
	await organ.build(under, land)
	rest = Rest.new()
	zone.add_child(rest)
	await rest.build(under, land, wool.mat)
	Bus.cat_meowed.connect(func(kind: StringName, at: Vector3) -> void: if is_visible_in_tree(): organ.heard(kind, at))
	set_physics_process(true)


## Hills and clothes are drawn on another core: two meshes and the bobble, all with the same material.
func _hills(zone: Node3D, under: Node3D) -> void:
	wear = Wear.new(land)
	var made: Array[ArrayMesh] = []
	await under.call(&"aside", func() -> void:
		land.work()
		_shade_knitting()
		made.append(land.buf.mesh(wool.mat)))
	await under.call(&"aside", func() -> void:
		wear.work()
		for i in BALLS.size(): _loops(i)
		Rest.finish(wear)
		made.append(wear.buf.mesh(wool.mat))
		made.append(wear.bobble.mesh(wool.mat)))
	for i in 3:
		Work.show(zone, ["Hills", "Clothes", "Bobble"][i], made[i])
		await under.call(&"breath")
	Work.show(zone, "TasselShade", wear.contact(), false)
	await under.call(&"breath")
	Wool.body(zone, "HillsBody", land.shape, 0.60)
	await under.call(&"breath")
	Wool.body(zone, "ClothesBody", wear.shape, 0.60)
	await under.call(&"breath")
	Wool.body(zone, "HatBody", wear.hat, 0.85)
	var b := StaticBody3D.new()
	b.name = "BobbleBody"
	b.collision_layer = World.L_FURNITURE
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = SphereShape3D.new()
	(c.shape as SphereShape3D).radius = Wear.BOBBLE * 0.96
	b.add_child(c)
	b.position = wear.top
	Kit.mark(b, &"fabric")
	b.set_meta(&"bounce", 1.0)
	b.add_to_group(&"climbable")
	zone.add_child(b)
	land.buf = null
	wear.buf = null
	wear.bobble = null


## The cushion in the sun, a corduroy pillow as the step to it, and somebody's knitting.
func _toys(zone: Node3D, under: Node3D) -> void:
	var cord := Giant.old("corduroy", Color(0.62, 0.42, 0.16), 5.0, {"dust": 0.35, "worn": 0.5, "grime": 0.5})
	await under.call(&"breath")
	var edge := Giant.old("corduroy", Color(0.40, 0.25, 0.10), 5.0, {"dust": 0.35, "worn": 0.5, "grime": 0.5})
	await under.call(&"breath")
	var linen := Giant.old("linen", Color.WHITE, 1.4, {"dust": 0.22, "worn": 0.28, "grime": 0.28})
	await under.call(&"breath")
	var wood := Giant.old("birch", Color.WHITE, 2.0, {"dust": 0.3, "worn": 0.8, "grime": 0.6})
	await under.call(&"breath")
	var brass := Giant.old("brass", Color.WHITE, 2.0, {"dust": 0.32, "worn": 0.6, "grime": 0.65})
	await under.call(&"breath")
	var pillow := _pillow()
	Work.show(zone, "Pillow", await Work.mesh(under, func(k: Kit) -> void:
		k.pillow(Vector3(2.3, 0.85, 1.7), pillow, cord, 0.045, 0.0, 1.0, edge)
		_sew_label(k, pillow, linen)
		for n: Array in Wear.NEEDLES: _turned_needle(k, _needle(n), wood, brass)))
	Giant.block(zone, Vector3(2.0, 0.62, 1.4), pillow, &"fabric").set_meta(&"bounce", 0.9)
	var curl := PackedVector2Array()
	for row: Array in BALLS:
		var o := {"color": row[2], "dust": 0.4}
		await Giant.prepare(under, &"yarn_ball", row[1], o)
		var p: Vector2 = row[0]
		var at := Kit.put(p.x, land.at(p.x, p.y) - 0.06, p.y, 40)
		var ball := Giant.stand(zone, &"yarn_ball", row[1], at, o)
		var looks := ball.get_node(^"Looks") as MeshInstance3D
		var original := looks.mesh as ArrayMesh
		var draped: Array[ArrayMesh] = []
		await under.call(&"aside", func() -> void: draped.append(_trail(original, at, row[1], curl)))
		looks.mesh = draped[0]
		await under.call(&"breath")
	_trail_shade(curl)


## A doubled length of tape caught under the piping. Both ends follow
## the curved front of Kit.pillow. The far end folds back underneath.
static func _label(u: float, v: float) -> Vector3:
	var hang := sin(v * PI)
	var x := 0.44 + (u - 0.5) * 0.31
	var rim := 0.85 * (0.945 + 0.055 * pow(x / 1.15, 2.0))
	var curl := 0.016 * cos(v * PI) + 0.012 * sin(6.0 * u + 0.6) * hang
	return Vector3(x - 0.016 * hang, curl - 0.062 * hang * hang, rim + 0.268 * hang)


## Short satin stitches across each pad. All five follow the tape.
static func _pad(k: Kit, pillow: Transform3D, linen: Material, centre: Vector2, radii: Vector2, tilt: float, count: int) -> void:
	for i in count:
		var t := (2.0 * i + 1.0) / count - 1.0
		var span := radii.x * sqrt(1.0 - t * t)
		var line := []
		for j in 5:
			var along := (j - 2) * 0.5
			var q := centre + Vector2(along * span, t * radii.y).rotated(tilt)
			var p := _label(q.x, asin(q.y) / PI)
			line.append(p + Vector3.UP * (0.004 - 0.008 * pow(along, 6)))
		k.tube(line, [0.002, 0.0038, 0.004, 0.0038, 0.002], pillow, linen, false, 0, 5)


static func _sew_label(k: Kit, pillow: Transform3D, linen: Material) -> void:
	var tint := k.tint
	k.tint = Color("f2dfb6")
	k.sheet(12, 32, _label, pillow, linen, Vector2(0.31, 0.56), 0.004)
	for u: float in [0.055, 0.095, 0.905, 0.945]:
		var fine := u > 0.07 and u < 0.93
		k.tint = Color("b66a2c") if fine else Color("215256")
		var line := []
		for j in 33: line.append(_label(u, j / 32.0))
		k.tube(line, 0.003 if fine else 0.0055, pillow, linen, false, 0, 6)
	k.tint = Color("224b4d")
	_pad(k, pillow, linen, Vector2(0.50, 0.696), Vector2(0.149, 0.129), 0.0, 10)
	for s: float in [-1.0, 1.0]:
		_pad(k, pillow, linen, Vector2(0.50 + s * 0.188, 0.535), Vector2(0.052, 0.077), s * 0.48, 6)
		_pad(k, pillow, linen, Vector2(0.50 + s * 0.069, 0.438), Vector2(0.055, 0.087), s * 0.16, 7)
	k.tint = tint


## The stock ball is wound about y = 38 mm. Its trailing yarn and split
## ends lie on a tabletop. Ease only the exposed part onto the blanket.
func _rise(p: Vector3, at: Transform3D, scale_: float) -> float:
	var r := p.distance_to(Vector3.UP * (0.038 * scale_)) / scale_
	var q := at * p
	var rest_y := wear.surface(Vector2(q.x, q.z)) - 0.00010 * scale_
	return smoothstep(0.040, 0.056, r) * (rest_y - at.origin.y)


## The red and ochre ends share the same curl at different scales. Trace
## the centre of the stock tube from its underside before fitting it.
func _trail(original: ArrayMesh, at: Transform3D, scale_: float, curl: PackedVector2Array) -> ArrayMesh:
	var fitted := ArrayMesh.new()
	var e := 0.015
	for i in original.get_surface_count():
		var data := original.surface_get_arrays(i)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
		var line := PackedVector2Array()
		for j in points.size():
			var p := points[j]
			if p.x < 0.022 * scale_ or p.y > 0.015 * scale_: continue
			if curl.is_empty() and p.x > 0.039 * scale_ and normals[j].y < -0.60:
				var mid := at.basis * (p / scale_ - normals[j] * 0.00148)
				var q := Vector2(mid.x, mid.z)
				if line.is_empty() or line[-1].distance_to(q) > 0.0005: line.append(q)
			var lift := _rise(p, at, scale_)
			if is_zero_approx(lift): continue
			points[j].y += lift
			var dx := (_rise(p + Vector3.RIGHT * e, at, scale_) - _rise(p - Vector3.RIGHT * e, at, scale_)) / (2.0 * e)
			var dz := (_rise(p + Vector3.BACK * e, at, scale_) - _rise(p - Vector3.BACK * e, at, scale_)) / (2.0 * e)
			var slope := Vector3(dx, 0, dz)
			normals[j] = (normals[j] - slope * normals[j].y).normalized()
			var t := Vector3(tangents[4 * j], tangents[4 * j + 1], tangents[4 * j + 2])
			t = (t + Vector3.UP * t.dot(slope)).normalized()
			for axis in 3: tangents[4 * j + axis] = t[axis]
		if line.size() > 10: curl.append_array(line)  # ignore the short split fibres
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_TANGENT] = tangents
		fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		fitted.surface_set_material(i, original.surface_get_material(i))
	return fitted


## Stamp one small contact map. The knit shader takes care of the slope
## and lifts the shadow when a heavy landing shakes the cloth loose.
func _trail_shade(curl: PackedVector2Array) -> void:
	if curl.is_empty(): return
	var box := Rect2(curl[0], Vector2.ZERO)
	for p in curl: box = box.expand(p)
	var width := maxf(box.size.x, box.size.y) + 0.016
	var start := box.get_center() - Vector2.ONE * (width * 0.5)
	var ink := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var brush := Image.create(21, 21, false, Image.FORMAT_RGBA8)
	for y in 21:
		for x in 21:
			var r2 := Vector2(x - 10, y - 10).length_squared()
			var shade := 0.13 * exp(-0.090 * r2) + 0.033 * exp(-0.025 * r2)
			brush.set_pixel(x, y, Color(0, 0, 0, shade))
	var last := Vector2.ZERO
	for j in curl.size():
		var p := (curl[j] - start) * (128.0 / width)
		if j > 0:
			var steps := maxi(1, roundi(last.distance_to(p)))
			for i in steps:
				var pos := last.lerp(p, i / float(steps))
				ink.blend_rect(brush, Rect2i(0, 0, 21, 21), Vector2i(pos.floor()) - Vector2i(10, 10))
		last = p
	ink.generate_mipmaps()
	var seats := PackedVector3Array()
	for row: Array in BALLS:
		var corner: Vector2 = row[0] + start * float(row[1])
		seats.append(Vector3(corner.x, corner.y, 1.0 / (width * float(row[1]))))
	wool.mat.set_shader_parameter("yarn_seats", seats)
	wool.mat.set_shader_parameter("yarn_shade", ImageTexture.create_from_image(ink))


func _needle(n: Array) -> Array[Vector3]:
	var a: Vector2 = n[0]
	var b: Vector2 = n[1]
	return [Vector3(a.x, n[2], a.y), Vector3(b.x, land.at(b.x, b.y) - 0.02, b.y)]


func _pillow() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.16), Vector3(32.9, land.at(32.9, -9.8) + 0.26, -9.8))


func _ball(i: int) -> Vector3:
	var p: Vector2 = BALLS[i][0]
	return Vector3(p.x, land.at(p.x, p.y) - 0.06 + 0.038 * BALLS[i][1], p.y)


## Shade only the existing stitches by the smaller toys. The distance to
## the surface of the winding matters more than the distance on a map.
func _shade_knitting() -> void:
	var b := land.buf
	var pillow := _pillow().affine_inverse()
	var seats := [_ball(0), _ball(1)]
	var sun := Vector2(Land.SUN.x, Land.SUN.z)
	var base := land.at(sun.x, sun.y) - 0.27
	var points := [_needle(Wear.NEEDLES[0])[1], _needle(Wear.NEEDLES[1])[1]]
	for j in b.v.size():
		var p := b.v[j]
		if p.x < 26.2 or p.x > 34.7 or p.z < -12.1 or p.z > -7.1: continue
		var shade := 1.0
		var rim := Vector2(p.x, p.z).distance_to(sun) - 0.76
		var below := base + 0.58 * maxf(rim + 0.31, 0.0) - p.y
		shade *= lerpf(0.28, 1.0, smoothstep(-0.03, 0.34, maxf(rim, below)))
		for i in BALLS.size():
			var gap := p.distance_to(seats[i]) - 0.038 * float(BALLS[i][1])
			shade *= lerpf(0.34, 1.0, smoothstep(-0.01, 0.30, gap))
			shade *= lerpf(0.53, 1.0, smoothstep(0.02, 0.17, p.distance_to(points[i])))
		var q := (pillow * p).abs()
		var edge := maxf(q.x - 1.085, q.z - 0.79)
		if edge < 0.32:
			var a := 1.0 - pow(minf(q.x / 1.10, 1.0), 2.6)
			var c := 1.0 - pow(minf(q.z / 0.81, 1.0), 2.6)
			var gap := maxf(edge, q.y - 0.425 * sqrt(a * c))
			shade *= lerpf(0.37, 1.0, smoothstep(-0.04, 0.34, gap))
		b.c[j] *= Color(shade, shade, shade, 1.0)


## Two and a half turns slip around each needle. Both ends tuck into
## the ball. They join the loose threads after the clothes collider is made.
func _loops(i: int) -> void:
	var ends := _needle(Wear.NEEDLES[i])
	var axis := (ends[0] - ends[1]).normalized()
	var right := Vector3.UP.cross(axis).normalized()
	var centre := _ball(i)
	var r := 0.038 * float(BALLS[i][1])
	var strand := 0.00148 * float(BALLS[i][1])
	var from := (ends[0] - centre).dot(axis)
	var off := ends[0] - axis * from - centre
	var emerge := from - sqrt(maxf(0.0, r * r - off.length_squared()))
	var line: Array[Vector3] = []
	for j in 51:
		var u := j / 50.0
		var way := right.rotated(axis, PI * (u * 5.0 + 0.14))
		var along := emerge - 0.094 - strand * 5.55 * u
		line.append(ends[0] - axis * along + way * (0.055 + strand * 0.97))
	for side: int in [0, -1]:
		var p: Vector3 = line[side]
		var out := (p - ends[0]).slide(axis).normalized()
		var tangent := (p - line[1 if side == 0 else -2]).normalized()
		var lift := p + out * 0.088 + tangent * 0.081 - axis * 0.052
		var foot := centre + (lift - centre).normalized() * (r - 0.067)
		for j in range(1, 11):
			var q := p.bezier_interpolate(p + tangent * 0.071, lift, foot, j * 0.1)
			if side == 0: line.push_front(q)
			else: line.append(q)
	# The knit shader takes the dye as a linear vertex colour.
	var dye: Color = BALLS[i][2]
	wear.thread(line, [strand], dye.srgb_to_linear(), 9, null, axis)


## The two ends of a matching pair. The tip is tucked into the blanket.
## Turn everything about the original shaft, from the point to the inlay.
static func _turned_needle(k: Kit, ends: Array[Vector3], wood: Material, brass: Material) -> void:
	var save := k.frame
	var up := (ends[0] - ends[1]).normalized()
	var right := Vector3.UP.cross(up).normalized()
	k.frame = save * Transform3D(Basis(right, up, right.cross(up)), ends[0])
	var tip := -ends[0].distance_to(ends[1])
	k.tint = Color(0.95, 0.80, 0.58)
	k.lathe([[0, tip], [0.009, tip + 0.005], [0.018, tip + 0.035],
		[0.050, tip + 0.182], [0.055, tip + 0.228], [0.055, -0.086]], Kit.HERE, wood, 0.0, 24)
	k.tint = Color.WHITE
	k.lathe([[0.054, -0.146], [0.058, -0.143], [0.058, -0.132], [0.054, -0.129]],
		Kit.HERE, brass, 0.0, 24)
	k.lathe([[0.054, -0.107], [0.064, -0.103], [0.068, -0.080], [0.065, -0.068]],
		Kit.HERE, brass, 0.0, 24)
	k.tint = Color("612416")
	k.lathe([[0.061, -0.078], [0.085, -0.067], [0.108, -0.046], [0.119, -0.021],
		[0.12, 0.009], [0.118, 0.037], [0.108, 0.062], [0.097, 0.072],
		[0.086, 0.074], [0.079, 0.065], [0, 0.065]], Kit.HERE, wood, 0.0, 36)
	k.tint = Color.WHITE
	for y: float in [-0.014, 0.008]:
		k.lathe([[0.118, y], [0.121, y + 0.002], [0.121, y + 0.010], [0.118, y + 0.012]],
			Kit.HERE, brass, 0.0, 36)
	k.lathe([[0.088, 0.067], [0.087, 0.076], [0.080, 0.078], [0.076, 0.075],
		[0.076, 0.065]], Kit.HERE, brass, 0.0, 36)
	k.tint = Color("fff0c2")
	k.lathe([[0.077, 0.065], [0.077, 0.073], [0, 0.073]], Kit.HERE, wood, 0.0, 36)
	k.tint = Color("401b12")
	Letters.stamp(k, "5", 0.064, wood, Kit.put(0, 0.074, -0.016, 0, -90), 0.17)
	Letters.stamp(k, "MM", 0.021, wood, Kit.put(0, 0.074, 0.042, 0, -90), 0.15)
	k.tint = Color.WHITE
	k.frame = save


func wake() -> void:
	wool.smooth()
	organ.wake()
	var paw := World.cat.get_node_or_null(^"Paw")
	if paw and not paw.is_connected(&"swatted", _swatted): paw.connect(&"swatted", _swatted)


func sleep() -> void:
	wool.smooth()
	organ.sleep(World.cat)
	rest.sleep(World.cat)


func _swatted(_what: Variant, _at: Vector3) -> void:
	if is_visible_in_tree(): organ.swatted(World.cat)


# --- what others ask ---

func is_loafing() -> bool: return rest != null and rest.is_loafing()


func sun_place() -> Vector3: return rest.place if rest else Land.SUN


## A fall that ends on the wool, with the paws, without bones or with a bounce: only the way of the cat tells all three.
func _feel_fall(p: Vector3, dt: float) -> void:
	var v := (_last_y - p.y) / dt
	_last_y = p.y
	if absf(v) > 30.0: v = 0.0          # it was put somewhere else
	var hard := maxf(_falls, _before)          # the last tick of a fall is only half a way
	if hard > 1.5 and v < 0.3 and (absf(p.y - land.at(p.x, p.z)) < 0.7 or p.distance_to(wear.top) < Wear.BOBBLE + 0.4):
		wool.fell(p, hard)
		_falls = 0.0
	_before = _falls
	_falls = v


func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cat := World.cat as Cat
	var on: Node = cat.floor_body if is_instance_valid(cat.floor_body) else null
	var on_wool := cat.mode == Cat.Mode.GROUND and on != null and on.has_meta(&"bounce") and get_parent().is_ancestor_of(on)
	_feel_fall(cat.global_position, dt)
	wool.tick(cat, on_wool, dt)
	rest.tick(cat, dt)
	organ.tick(cat, rest.calm, dt)
	cost_usec = Time.get_ticks_usec() - t0
