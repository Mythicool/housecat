extends RefCounted
## The rack against the control room: a stair for a cat. Shelves at 1.2 (all three bays), 2.4 (the two western ones) and 3.6 (the outer ones), so there is always air above the next edge.

const Steel := preload("res://src/depot/steel.gd")
const Carton := preload("res://src/depot/carton.gd")
const X := [-16.0, -12.83, -9.67, -6.5]
const Z := [-16.4, -15.0, -13.6]
const DECKS := [[0, 1.2], [1, 1.2], [2, 1.2], [0, 2.4], [1, 2.4], [0, 3.6], [2, 3.6]]          ## bay, height
const LOADS := [[0, 0.0], [1, 0.0], [2, 0.0], [0, 1.2], [1, 1.2], [2, 1.2], [0, 2.4], [1, 2.4], [0, 3.6]]


func build(shell: Node3D) -> void:
	var paint := Steel.paint(Color.WHITE, 0.7)
	var bare := Steel.bare()
	Carton.Shape.board("carton")
	var boxes := []
	var loads := _loads(boxes)
	await shell.draw("Rack", &"rack", func(k: Kit) -> void: _frame(k, paint, bare))
	await shell.draw("Goods", &"rack", func(k: Kit) -> void: _goods(k, loads, paint))
	var body := []
	for d: Array in DECKS: body.append([Vector3(3.07, 0.06, 2.9), Vector3((X[d[0]] + X[d[0] + 1]) * 0.5, d[1] - 0.03, -15.0)])
	for x: float in X: for z: float in Z: body.append([Vector3(0.10, 4.1, 0.09), Vector3(x, 2.05, z)])
	shell.solid(&"rack", body, &"wood")
	shell.solid(&"rack", boxes, &"paper")
	for i in 3: Steel.sign(shell.depot.call(&"zone", &"rack"), "R%d" % (i + 1), Kit.put(-39.0 + X[i] + 0.24, 1.14, -13.532), Vector2(0.20, 0.09), Color(0.05, 0.05, 0.05), Color(0.86, 0.70, 0.12))


func _frame(k: Kit, paint: Material, bare: Material) -> void:
	for x: float in X:
		k.tint = Steel.BLUE.lightened(0.12)
		for z: float in Z:
			Steel.post(k, Vector3(x, 0, z), 4.1, paint, 0.085)
			# holes for the hooks of the beams
			k.tint = Color(0.02, 0.02, 0.02)
			for i in 26: k.box(Vector3(0.016, 0.05, 0.002), Vector3(x, 0.25 + i * 0.15, z + 0.0428), paint, 0.0)
			k.tint = Steel.BLUE.lightened(0.12)
		for j in 2:
			for i in 4: Steel.rail(k, Vector3(x, 0.25 + i * 0.95, Z[j + i % 2]), Vector3(x, 1.2 + i * 0.95, Z[j + 1 - i % 2]), paint, 0.032)
	for d: Array in DECKS:
		var mid: float = (X[d[0]] + X[d[0] + 1]) * 0.5
		k.tint = Steel.ORANGE
		for z: float in [-16.4, -15.0, -13.6]:
			k.box(Vector3(3.07, 0.11, 0.05), Vector3(mid, d[1] - 0.085, z + 0.02), paint, 0.006)
			for side: float in [-1.0, 1.0]: k.box(Vector3(0.05, 0.20, 0.10), Vector3(mid + side * 1.51, d[1] - 0.09, z + 0.03), paint, 0.004)
		k.tint = Color("a58a62")
		for i in 4: k.box(Vector3(0.755, 0.030, 2.86), Vector3(mid - 1.14 + i * 0.76, d[1] - 0.015, -15.0), paint, 0.003)
	# guards of yellow steel at the feet of the front row
	k.tint = Steel.YELLOW
	for x: float in X: k.box(Vector3(0.20, 0.42, 0.035), Vector3(x, 0.23, -13.46), paint, 0.01)


## What stands where: [place, size, options]. The front metre of every shelf stays free, that is the way of the cat.
func _loads(boxes: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var list := []
	for l: Array in LOADS:
		var x: float = X[l[0]] + 0.28
		var end: float = X[l[0] + 1] - 0.28
		while x < end - 0.3:
			var s: Vector3 = Carton.SIZE[[&"small", &"middle", &"large", &"large", &"tall", &"middle"][rng.randi() % 6]]
			if x + s.x > end: s = Carton.SIZE[&"small"]
			if rng.randf() < 0.20:
				x += rng.randf_range(0.25, 0.7)
				continue
			var room := 1.05 if l[1] > 0.0 else 1.0
			var y: float = l[1]
			var z := -15.75 + rng.randf_range(-0.12, 0.15)
			var layer := 0
			while y + s.y < l[1] + room and layer < 3 and (layer == 0 or rng.randf() < 0.75):
				var yaw := rng.randf_range(-7.0, 7.0)
				list.append([Kit.put(x + s.x * 0.5, y, z + rng.randf_range(-0.04, 0.04), yaw), s, {"seed": rng.randi() % 256}])
				y += s.y
				layer += 1
			if layer > 0: boxes.append([Vector3(s.x, y - l[1], s.z), Vector3(x + s.x * 0.5, (y + l[1]) * 0.5, z)])
			x += s.x + rng.randf_range(0.04, 0.16)
	return list


func _goods(k: Kit, loads: Array, paint: Material) -> void:
	for l: Array in loads: Carton.into(k, l[0], l[1], l[2])
	# pallets lean at the west end, and one lies there
	for i in 3: _pallet(k, Transform3D(Basis(Vector3.BACK, -1.34 - i * 0.02), Vector3(-17.10 + i * 0.17, 0.60, -14.6)), paint)


func _pallet(k: Kit, at: Transform3D, paint: Material) -> void:
	var was := k.frame
	k.frame = was * at
	k.tint = Color("a3865f")
	for i in 7: k.box(Vector3(1.2, 0.022, 0.095), Vector3(0, 0.133, -0.35 + i * 0.1167), paint, 0.003)
	for z: float in [-0.35, 0.0, 0.35]:
		k.box(Vector3(1.2, 0.022, 0.095), Vector3(0, 0.011, z), paint, 0.003)
		for x: float in [-0.53, 0.0, 0.53]: k.box(Vector3(0.14, 0.10, 0.09), Vector3(x, 0.072, z), paint, 0.004)
	k.frame = was
