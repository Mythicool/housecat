class_name PropShapesGadgets
extends RefCounted
## Looks of the small things that make big trouble (src/goat/gadgets): the paper bag as it stands, as it is worn and what is left of it, the baguette, the label, a sticky note.

const BAG := Vector3(0.28, 0.40, 0.17)
const LONG := 0.92               ## of the baguette. The doors are 0.85 wide: that is the joke
const KRAFT := Color(0.86, 0.90, 1.02)
const LABEL := Vector2(0.115, 0.052)
## The letters of FRAGILE as strokes in a field of 2 x 4: [x1, y1, x2, y2], y down
const LETTERS := {
	"F": [[0, 0, 0, 4], [0, 0, 2, 0], [0, 2, 1.5, 2]], "R": [[0, 0, 0, 4], [0, 0, 2, 0], [2, 0, 2, 2], [0, 2, 2, 2], [0.8, 2, 2, 4]], "A": [[0, 4, 1, 0], [1, 0, 2, 4], [0.4, 2.6, 1.6, 2.6]],
	"G": [[0, 0, 2, 0], [0, 0, 0, 4], [0, 4, 2, 4], [2, 4, 2, 2], [2, 2, 1.1, 2]], "I": [[1, 0, 1, 4]], "L": [[0, 0, 0, 4], [0, 4, 2, 4]], "E": [[0, 0, 0, 4], [0, 0, 2, 0], [0, 2, 1.6, 2], [0, 4, 2, 4]],
}


static func build(k: Kit, kind: StringName, _o: Dictionary) -> bool:
	match kind:
		&"paper_bag": bag(k, 0.0)
		&"baguette": _baguette(k)
		_: return false
	return true


static func _wob(a: float, b: float, seed_ := 0.0) -> float:
	return sin(a * 7.3 + b * 5.1 + seed_) * 0.5 + sin(a * 17.9 - b * 13.7 + seed_ * 2.0) * 0.3 + sin(a * 31.0 + b * 37.0 + seed_) * 0.2


## A point on the wall of the bag. u: once round, 0 and 1 = middle of the front (-z). v: 0 at the bottom .. 1 at the rim. worn: 0 as from the shop .. 1 creased by a cat.
static func wall(u: float, v: float, worn: float) -> Vector3:
	var h := Vector2(BAG.x, BAG.z) * 0.5
	var round_ := 2.0 * (h.x + h.y) * 2.0
	var s := fposmod(u, 1.0) * round_
	var p: Vector2
	var n: Vector2
	if s < h.x: p = Vector2(s, -h.y); n = Vector2(0, -1)
	elif s < h.x + 2.0 * h.y: p = Vector2(h.x, s - h.x - h.y); n = Vector2(1, 0)
	elif s < 3.0 * h.x + 2.0 * h.y: p = Vector2(2.0 * h.x + 2.0 * h.y - s, h.y); n = Vector2(0, 1)
	elif s < 3.0 * h.x + 4.0 * h.y: p = Vector2(-h.x, 3.0 * h.x + 3.0 * h.y - s); n = Vector2(-1, 0)
	else: p = Vector2(s - round_, -h.y); n = Vector2(0, -1)
	if absf(n.x) > 0.5:                              # the folded side goes in along its middle
		p -= n * 0.030 * (1.0 - absf(p.y) / h.y) * smoothstep(0.05, 0.9, v) * (1.0 - 0.6 * worn)
	else: p += n * 0.012 * sin(v * PI) * (1.0 - absf(p.x) / h.x)
	var crease := _wob(u * 6.0, v * 3.0) * (0.0035 + 0.010 * worn) * smoothstep(0.0, 0.15, v)
	p += n * crease
	if worn > 0.0:                                   # rounder, a head and shoulders push from inside
		var r := p.length()
		p = p.lerp(p / maxf(r, 0.001) * 0.116, 0.38 * worn)
	var y := v * BAG.y
	if v > 0.99: y -= 0.004 * float(int(u * 72.0) % 2) + 0.010 * worn * absf(_wob(u * 9.0, 1.0, 2.0))
	return Vector3(p.x, y, p.y)


## slant: how much shorter the lower side (+x) is than the upper one, as a cat wears it: metres.
static func bag(k: Kit, slant := 0.0) -> void:
	var paper := Mats.of("cardboard", KRAFT)
	var worn := 1.0 if slant > 0.0 else 0.0
	k.sheet(72, 16, func(u: float, v: float) -> Vector3:
		var up := 1.0 - v
		var p := wall(u, up, worn)
		if slant > 0.0: p.y -= slant * smoothstep(-BAG.x * 0.5, BAG.x * 0.5, p.x) * up
		return p, Kit.HERE, paper, Vector2(0.90, BAG.y), 0.0012)
	k.box(Vector3(BAG.x - 0.006, 0.003, BAG.z - 0.006), Vector3(0, 0.0025, 0), paper, 0.0005)
	# a green leaf and three lines: the shop has a name that nobody can read
	var ink := Mats.of("paper", Color(0.16, 0.36, 0.20))
	for i in 3: k.box(Vector3([0.11, 0.085, 0.10][i], 0.006, 0.0004), Vector3(0, 0.155 - i * 0.014, -BAG.z * 0.5 - 0.0135 - 0.001 * worn), ink, 0.0)
	for s: float in [-1.0, 1.0]: k.sphere(Vector3(0.018, 0.034, 0.0006), Kit.put(s * 0.015, 0.215, -BAG.z * 0.5 - 0.0138, 0, 0, -s * 28.0), ink, 14)


## What stays on the neck: a ruff of torn paper round the axis z, the rim to the back.
static func ruff(k: Kit) -> void:
	k.sheet(64, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var tear := 0.5 + 0.5 * _wob(sin(a) * 1.7, cos(a) * 1.7, 4.0) + 0.16 * float(int(u * 64.0) % 2)
		var r := lerpf(0.056, 0.092 + 0.030 * tear, v) + 0.004 * _wob(sin(a) * 4.0, v * 3.0, 1.0)
		return Vector3(cos(a) * r, sin(a) * r * 1.04, -0.012 + v * (0.030 + 0.020 * tear)), Kit.HERE, Mats.of("cardboard", KRAFT), Vector2(0.45, 0.08), 0.0010)


static func _baguette(k: Kit) -> void:
	var crust := Mats.of("terracotta", Color(0.93, 1.08, 0.92))
	var flour := Mats.of("terracotta", Color(1.20, 1.75, 1.90))
	var path := []
	var thick := []
	for i in 25:
		var t := i / 24.0
		var x := (t - 0.5) * LONG
		var end := 1.0 - pow(absf(t * 2.0 - 1.0), 9.0)
		path.append(Vector3(x, 0.030 + 0.003 * sin(t * 9.0), 0.006 * sin(t * 5.0)))
		thick.append(maxf(0.031 * sqrt(maxf(end, 0.0)) + 0.0016 * sin(t * 52.0), 0.006))
	k.tube(path, thick, Kit.HERE, crust, true, 1, 18)
	for i in 6:                                      # the cuts of the baker
		var x := (i - 2.5) * 0.135
		var cut := []
		for j in 9:
			var t := j / 8.0
			var side := lerpf(-0.017, 0.017, t)
			cut.append(Vector3(x + lerpf(-0.052, 0.052, t), 0.030 + sqrt(0.0315 * 0.0315 - side * side) - 0.0015, side))
		k.tube(cut, [0.003, 0.006, 0.0075, 0.0085, 0.009, 0.0085, 0.0075, 0.006, 0.003], Kit.HERE, flour, true, 1, 8)


## The label in the plane x y, seen from -z. A white field, a red border, FRAGILE in it. curl: metres that one end stands off.
static func label(k: Kit, curl := 0.010, big := 1.0) -> void:
	var w := LABEL.x * big
	var h := LABEL.y * big
	var bend := func(x: float, y: float, out: float) -> Vector3:
		var t := clampf(x / w + 0.5, 0.0, 1.0)
		return Vector3(-x, y, -out - curl * t * t * t)
	var white := Mats.of("paper", Color(1.0, 0.99, 0.96))
	var red := Mats.plain(Color(0.80, 0.055, 0.040), 0.5)
	k.sheet(12, 1, func(u: float, v: float) -> Vector3: return bend.call((u - 0.5) * w, (0.5 - v) * h, 0.0010), Kit.HERE, white, Vector2(w, h), 0.0006)
	var bar := func(x1: float, y1: float, x2: float, y2: float, thick: float) -> void:
		var a := Vector2(x1, y1)
		var b := Vector2(x2, y2)
		var d := (b - a).normalized() * thick * 0.5
		var n := Vector2(-d.y, d.x)
		k.sheet(4, 1, func(u: float, v: float) -> Vector3:
			var p := (a - d).lerp(b + d, u) + n * (1.0 - 2.0 * v)
			return bend.call(p.x, p.y, 0.00135), Kit.HERE, red, Vector2(0.02, 0.004), 0.0002)
	var e := 0.0022 * big
	for s: float in [-1.0, 1.0]:
		bar.call(-w * 0.5 + e, s * (h * 0.5 - e), w * 0.5 - e, s * (h * 0.5 - e), 0.0026 * big)
		bar.call(s * (w * 0.5 - e), -h * 0.5 + e, s * (w * 0.5 - e), h * 0.5 - e, 0.0026 * big)
	var word := "FRAGILE"
	var step := (w - 0.013 * big) / word.length()
	var fw := step * 0.62
	var fh := h * 0.52
	for i in word.length():
		var x0 := -w * 0.5 + 0.0065 * big + step * (i + 0.19)
		for q: Array in LETTERS[word[i]]:
			var a := Vector2(x0 + q[0] * 0.5 * fw, fh * (0.5 - q[1] * 0.25))
			var b := Vector2(x0 + q[2] * 0.5 * fw, fh * (0.5 - q[3] * 0.25))
			bar.call(a.x, a.y, b.x, b.y, 0.0022 * big)


## A yellow note with one curled edge, in the plane x y, seen from -z.
static func note(k: Kit) -> void:
	k.sheet(8, 8, func(u: float, v: float) -> Vector3:
		return Vector3((0.5 - u) * 0.055, (0.5 - v) * 0.055, -0.001 - 0.012 * v * v), Kit.HERE, Mats.of("paper", Color(0.98, 0.84, 0.28)), Vector2(0.055, 0.055), 0.0005)


## A strip of clear tape, crumpled round itself.
static func tape(k: Kit) -> void:
	k.sheet(16, 1, func(u: float, v: float) -> Vector3:
		return Vector3((0.5 - u) * 0.062, (0.5 - v) * 0.019, -0.001 - 0.014 * u * u - 0.003 * sin(u * 9.0)), Kit.HERE, Mats.of("gloss", Color(0.93, 0.88, 0.70)), Vector2(0.06, 0.02), 0.0005)
