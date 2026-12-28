class_name SnowField
extends MeshInstance3D
## Deep snow that remembers. One number for every 2.5 cm says how high it lies on the porch now. Whoever goes through it presses it down, and it stays like that until new snow falls.
## The cat walks on the ground below (Porch.floor_at), the snow is only seen and never holds anybody. So nothing gets stuck in it.
##   field.top_at(p)              height of the snow at a place of the world
##   field.deep_at(p)             how deep it is there now, 0 = trampled down
##   field.press(p, r, y)         presses a round place down to the height y, the edge rises. Returns how much snow was moved, litres
##   field.mound(p, r, high)      a round heap more
##   field.fill(share)            new snow, 1 = as if nobody had ever been here

const CELL := 0.025
const ROUGH := 0.10              ## the two functions of the porch are only asked every 10 cm
const RIM := 0.055               ## width of the edge that rises
const HIGHEST := 0.030           ## so much more than untouched snow
const STEEP := 3.0               ## how steep the wall of a trench is, metres up for each metre out

var from := Vector2.ZERO         ## the corner with the smallest x and z
var nx := 0
var nz := 0
var low := PackedFloat32Array()  ## the ground below
var full := PackedFloat32Array() ## untouched
var now := PackedFloat32Array()
var presses := 0                 ## for the tests
var cost_usec := 0
var _tex: ImageTexture
var _dirty := false
var _mat := ShaderMaterial.new()
var _lumps := PackedFloat32Array()         ## of a ridge, see pile()
var _odd := 0
var _row := 0                    ## the next row that new snow falls on
var _more := 0.0                 ## what still has to fall, share of the whole


## area: x, z, width and depth. ground and top: func(x, z) -> height.
static func make(area: Rect2, ground: Callable, top: Callable) -> SnowField:
	var f := SnowField.new()
	f.name = "SnowField"
	f.from = area.position
	f.nx = roundi(area.size.x / CELL) + 1
	f.nz = roundi(area.size.y / CELL) + 1
	f.low = f._ask(area, ground)
	f.full = f._ask(area, top)
	for i in f.full.size(): if f.full[i] < f.low[i]: f.full[i] = f.low[i]
	f.now = f.full.duplicate()
	f._build(area)
	return f


## The function on a wide grid, and soft curves in between.
func _ask(area: Rect2, what: Callable) -> PackedFloat32Array:
	var w := roundi(area.size.x / ROUGH) + 1
	var h := roundi(area.size.y / ROUGH) + 1
	var v := PackedFloat32Array()
	v.resize(w * h)
	for z in h: for x in w: v[z * w + x] = what.call(area.position.x + area.size.x * x / (w - 1), area.position.y + area.size.y * z / (h - 1))
	var out := PackedFloat32Array()
	out.resize(nx * nz)
	for z in nz:                                         # not Image.resize: that one puts the borders half a cell off
		var q := z * (h - 1) / float(nz - 1)
		var zi := mini(int(q), h - 2)
		var zf := smoothstep(0.0, 1.0, q - zi) * 0.5 + (q - zi) * 0.5
		for x in nx:
			var p := x * (w - 1) / float(nx - 1)
			var xi := mini(int(p), w - 2)
			var xf := p - xi
			var i := zi * w + xi
			out[z * nx + x] = lerpf(lerpf(v[i], v[i + 1], xf), lerpf(v[i + w], v[i + w + 1], xf), q - zi)
	return out


## At a distance sample the same height map every other vertex. Keep the
## diagonal and the outer edge, including a partial last cell on odd spans.
func _grid(stride: int) -> PackedInt32Array:
	var t := PackedInt32Array()
	t.resize(ceili((nx - 1.0) / stride) * ceili((nz - 1.0) / stride) * 6)
	var k := 0
	for z in range(0, nz - 1, stride):
		var down := mini(stride, nz - 1 - z) * nx
		for x in range(0, nx - 1, stride):
			var right := mini(stride, nx - 1 - x)
			var i := z * nx + x
			for j: int in [i, i + right, i + down, i + right, i + right + down, i + down]:
				t[k] = j
				k += 1
	return t


func _build(area: Rect2) -> void:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	v.resize(nx * nz)
	u.resize(nx * nz)
	for z in nz: for x in nx:
		v[z * nx + x] = Vector3(x * CELL, 0.0, z * CELL)
		u[z * nx + x] = Vector2((x + 0.5) / nx, (z + 0.5) / nz)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	if area == Porch.AREA and World.house and World.house.garden:
		# Store the lawn in the otherwise unused mesh height. Only the
		# outer apron needs its slope. Leave low, full and now untouched.
		var lawn := _ask(area, World.house.garden.snow_level)
		var normals := PackedVector3Array()
		normals.resize(v.size())
		normals.fill(Vector3.UP)
		var margin := ceili(0.36 / CELL)
		for z in nz:
			for x in nx:
				if mini(mini(x, nx - 1 - x), nz - 1 - z) > margin: continue
				var i := z * nx + x
				v[i].y = lawn[i]
				var dx := lawn[i - mini(x, 1)] - lawn[i + mini(nx - 1 - x, 1)]
				var dz := lawn[i - mini(z, 1) * nx] - lawn[i + mini(nz - 1 - z, 1) * nx]
				normals[i] = Vector3(dx, 2.0 * CELL, dz).normalized()
		a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = _grid(1)
	var m := ArrayMesh.new()
	var lods := {0.0032: _grid(2)} if area == Porch.AREA else {}
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
	mesh = m
	position = Vector3(from.x, 0.0, from.y)
	custom_aabb = AABB(Vector3(0, -0.8, 0), Vector3(area.size.x, 2.4, area.size.y))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tex = ImageTexture.create_from_image(_picture(now))
	_mat.shader = load("res://shaders/goat/snow_field.gdshader")
	_mat.set_shader_parameter("join_lawn", a[Mesh.ARRAY_NORMAL] != null)
	_mat.set_shader_parameter("high", _tex)
	_mat.set_shader_parameter("untouched", ImageTexture.create_from_image(_picture(full)))
	_mat.set_shader_parameter("cells", Vector2(nx, nz))
	_mat.set_shader_parameter("cell", CELL)
	material_override = _mat
	set_process(false)


func _picture(v: PackedFloat32Array) -> Image: return Image.create_from_data(nx, nz, false, Image.FORMAT_RF, v.to_byte_array())


## Once the pot and railing are in place, bake the light they cut off at
## the snow line. One byte per height sample, with the same half-texel UVs.
func deck_shade(root: Node3D) -> void:
	var shade := PackedByteArray()
	shade.resize(nx * nz)
	shade.fill(0)
	var pot := root.get_node(^"PotSolid") as StaticBody3D
	var collision := pot.get_child(0) as CollisionShape3D
	var size := (collision.shape as BoxShape3D).size
	var foot := pot.position.y - size.y * 0.5
	# PotSolid spans 2.1 pot radii. The clay flares out from a narrow foot.
	_shade_foot(shade, pot.position, size.x / 2.1, foot, foot + size.y, 0.125, 0.46, true)
	# Follow the same spans as PorchMake.rail. Only the posts reach
	# through the boards. A baluster can end well above the snow.
	for side: Array in PorchMake.sides():
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var spans := PorchMake.rail_spans(a.distance_to(b))
		for j in spans + 1:
			_shade_foot(shade, a.lerp(b, j / float(spans)), 0.046,
				Porch.DECK - 0.30, Porch.DECK + Porch.RAIL + 0.08, 0.092, 0.43)
	var bars := root.get_node(^"Bars") as MultiMeshInstance3D
	var mm := bars.multimesh
	var bounds := mm.mesh.get_aabb()
	for j in mm.instance_count:
		var bar := (bars.transform * mm.get_instance_transform(j)) * bounds
		_shade_foot(shade, bar.get_center(), bar.size.x * 0.5, bar.position.y, bar.end.y, 0.056, 0.36)
	var mask := Image.create_from_data(nx, nz, false, Image.FORMAT_R8, shade)
	_mat.set_shader_parameter(&"deck_contact", ImageTexture.create_from_image(mask))


func _shade_foot(shade: PackedByteArray, at: Vector3, radius: float, bottom: float,
		top: float, reach: float, strength: float, clay := false) -> void:
	var centre := (Vector2(at.x, at.z) - from) / CELL
	var outer := (radius + reach) / CELL
	var x0 := maxi(0, ceili(centre.x - outer))
	var x1 := mini(nx - 1, floori(centre.x + outer))
	for z in range(maxi(0, ceili(centre.y - outer)), mini(nz, floori(centre.y + outer) + 1)):
		for x in range(x0, x1 + 1):
			var i := z * nx + x
			var h := full[i]
			if h <= bottom - 0.042 or h >= top + 0.035: continue
			var d := (Vector2(x, z) - centre).abs() * CELL
			var gap := (d - Vector2.ONE * radius).max(Vector2.ZERO).length()
			if clay:
				var flare := clampf((h - bottom) / radius, 0.0, 1.0)
				gap = maxf(0.0, d.length() - radius * (0.68 + 0.18 * flare))
			# Keep the narrow contact dark and feather the rest. Adjacent
			# shadows meet without adding a black stripe along the rail.
			var weight := maxf(0.0, 1.0 - gap / reach)
			weight *= weight * smoothstep(bottom - 0.042, bottom + 0.008, h)
			weight *= 1.0 - smoothstep(top - 0.025, top + 0.035, h)
			shade[i] = maxi(shade[i], roundi(255.0 * strength * weight))


# =====================================================================  questions

func _at(l: PackedFloat32Array, x: float, z: float) -> float:
	var p := clampf((x - from.x) / CELL, 0.0, nx - 1.001)
	var q := clampf((z - from.y) / CELL, 0.0, nz - 1.001)
	var i := int(q) * nx + int(p)
	var f := p - int(p)
	return lerpf(lerpf(l[i], l[i + 1], f), lerpf(l[i + nx], l[i + nx + 1], f), q - int(q))


func has(p: Vector3) -> bool: return p.x > from.x and p.z > from.y and p.x < from.x + (nx - 1) * CELL and p.z < from.y + (nz - 1) * CELL
func top_at(p: Vector3) -> float: return _at(now, p.x, p.z)
func deep_at(p: Vector3) -> float: return _at(now, p.x, p.z) - _at(low, p.x, p.z) if has(p) else 0.0


# =====================================================================  the paws

func press(p: Vector3, r: float, y: float, edge := 1.0) -> float:
	if not has(p): return 0.0
	var t0 := Time.get_ticks_usec()
	var cx := (p.x - from.x) / CELL
	var cz := (p.z - from.y) / CELL
	var rc := r / CELL
	# The wall leans outwards. A wall that stands upright follows the cells, and a way across them gets teeth like a saw.
	var wall := clampf((maxf(_at(full, p.x, p.z), maxf(_at(now, p.x + r, p.z), _at(now, p.x, p.z + r))) + HIGHEST - y) / STEEP / CELL, 0.0, 9.0)
	var wide := rc + wall + RIM / CELL
	var x0 := maxi(ceili(cx - wide), 0)
	var x1 := mini(floori(cx + wide), nx - 1)
	var z0 := maxi(ceili(cz - wide), 0)
	var z1 := mini(floori(cz + wide), nz - 1)
	var moved := 0.0
	for z in range(z0, z1 + 1):
		var dz := z - cz
		for x in range(x0, x1 + 1):
			var d := sqrt((x - cx) * (x - cx) + dz * dz)
			if d > rc + wall: continue
			var i := z * nx + x
			var e := minf(d / rc, 1.0)
			var to := maxf(y + 0.030 * e * e * e * e + maxf(d - rc, 0.0) * CELL * STEEP, low[i] + 0.006)
			if now[i] > to:
				moved += now[i] - to
				now[i] = to
	if moved < 0.02: return 0.0
	# a part of what was there lies on the edge now
	var up := minf(moved * 0.09 / maxf(rc, 1.0), 0.016) * edge
	if up > 0.0005:
		for z in range(z0, z1 + 1):
			var dz := z - cz
			for x in range(x0, x1 + 1):
				var d := sqrt((x - cx) * (x - cx) + dz * dz)
				if d <= rc or d > wide: continue
				var i := z * nx + x
				if now[i] < full[i] - 0.03: continue             # not into the trench beside it
				var share := 1.0 - absf(d - rc - wall) / (RIM / CELL)
				if share > 0.0: now[i] = maxf(now[i], minf(now[i] + up * share * (0.6 + 0.8 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0)), full[i] + HIGHEST))
	presses += 1
	_dirty = true
	set_process(true)
	cost_usec += Time.get_ticks_usec() - t0
	return moved * CELL * CELL * 1000.0


## A round heap that is suddenly there: what is left of a snowman. high: metres in its middle.
func mound(p: Vector3, r: float, high: float) -> void:
	if not has(p): return
	var cx := (p.x - from.x) / CELL
	var cz := (p.z - from.y) / CELL
	var rc := r / CELL
	for z in range(maxi(ceili(cz - rc), 0), mini(floori(cz + rc), nz - 1) + 1):
		for x in range(maxi(ceili(cx - rc), 0), mini(floori(cx + rc), nx - 1) + 1):
			var d := Vector2(x - cx, z - cz).length() / rc
			if d >= 1.0: continue
			var i := z * nx + x
			now[i] += high * (1.0 - d * d) * (0.72 + 0.28 * sin(x * 0.9) * sin(z * 1.1 + 1.0) + 0.16 * sin(x * 2.3 + z * 1.7))
	_dirty = true
	set_process(true)


## Snow that falls in one place: a ridge from x0 to x1 along the line z. more: metres in its middle. Every call does one half of the rows, the next one the other half.
func pile(x0: float, x1: float, z: float, half: float, more: float) -> void:
	var i0 := maxi(floori((x0 - from.x) / CELL), 0)
	var i1 := mini(ceili((x1 - from.x) / CELL), nx - 1)
	if _lumps.size() != i1 - i0 + 1:                     # uneven along the wall
		_lumps.resize(i1 - i0 + 1)
		for i in _lumps.size():
			var x := from.x + (i0 + i) * CELL
			_lumps[i] = (0.80 + 0.22 * sin(x * 5.1 + 1.0) + 0.14 * sin(x * 13.7)) * smoothstep(0.0, 0.30, minf(x - x0, x1 - x))
	_odd = 1 - _odd
	var a := maxi(floori((z - half - from.y) / CELL), 0)
	for j in range(a + _odd, mini(ceili((z + half - from.y) / CELL), nz - 1) + 1, 2):
		var side := absf(from.y + j * CELL - z) / half
		if side >= 1.0: continue
		var k := (1.0 - side * side) * more * 2.0
		var o := j * nx + i0
		for i in _lumps.size(): now[o + i] += k * _lumps[i]
	_dirty = true
	set_process(true)


## New snow. A share of what is missing comes back, some rows in every picture.
func fill(share: float) -> void:
	if share >= 1.0:
		now = full.duplicate()
		_more = 0.0
		_dirty = true
	else: _more = minf(_more + share, 1.0)
	set_process(true)


func _process(_dt: float) -> void:
	if _more > 0.0:
		var part := minf(_more, 0.10)
		for z in range(_row, mini(_row + 12, nz)):
			for i in range(z * nx, (z + 1) * nx): if now[i] != full[i]: now[i] += (full[i] - now[i]) * part
		_row += 12
		if _row >= nz:
			_row = 0
			_more -= part
			if _more < 0.001: _more = 0.0
		_dirty = true
	if _dirty and is_visible_in_tree():
		_dirty = false
		_tex.update(_picture(now))
	if _more <= 0.0 and not _dirty: set_process(false)
