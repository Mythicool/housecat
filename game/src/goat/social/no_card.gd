class_name NoCard
extends RefCounted
## A folded card on the counter with one word in fat black pen. A Prop like any other, so a paw, teeth and the edge do with it what they do.

const SIZES := [Vector3(0.115, 0.085, 0.070), Vector3(0.190, 0.140, 0.095), Vector3(0.320, 0.235, 0.140), Vector3(0.120, 0.060, 0.055)]
## strokes in a field of 1 x 1, x to the right, y up: [x1, y1, x2, y2]
const LETTERS := {
	"N": [[0.1, 0.0, 0.1, 1.0], [0.1, 1.0, 0.8, 0.0], [0.8, 0.0, 0.8, 1.0]], "O": [[0.25, 0.0, 0.7, 0.0], [0.7, 0.0, 0.88, 0.28], [0.88, 0.28, 0.88, 0.72], [0.88, 0.72, 0.7, 1.0], [0.7, 1.0, 0.25, 1.0], [0.25, 1.0, 0.07, 0.72], [0.07, 0.72, 0.07, 0.28], [0.07, 0.28, 0.25, 0.0]],
	"p": [[0.15, -0.4, 0.15, 0.6], [0.15, 0.6, 0.6, 0.6], [0.6, 0.6, 0.75, 0.3], [0.75, 0.3, 0.6, 0.0], [0.6, 0.0, 0.15, 0.0]], "l": [[0.4, 0.0, 0.4, 1.0]], "e": [[0.1, 0.32, 0.75, 0.32], [0.75, 0.32, 0.6, 0.6], [0.6, 0.6, 0.25, 0.6], [0.25, 0.6, 0.1, 0.3], [0.1, 0.3, 0.25, 0.0], [0.25, 0.0, 0.7, 0.05]],
	"a": [[0.7, 0.6, 0.7, 0.0], [0.7, 0.45, 0.4, 0.62], [0.4, 0.62, 0.12, 0.3], [0.12, 0.3, 0.4, 0.0], [0.4, 0.0, 0.7, 0.15]], "s": [[0.7, 0.55, 0.3, 0.62], [0.3, 0.62, 0.15, 0.45], [0.15, 0.45, 0.65, 0.2], [0.65, 0.2, 0.5, 0.0], [0.5, 0.0, 0.1, 0.05]],
}


## Puts it up near a point on a top, a little before the edge that is nearest. null when there is no room.
static func stand(near: Vector3, level: int) -> Prop:
	var s: Vector3 = SIZES[clampi(level, 1, 4) - 1]
	var at: Variant = HouseMemory.free_top(near, s.x * 0.5 + 0.01, 0.34)
	if at == null: return null
	# it looks to the room: where the top ends soonest
	var way := Vector3.BACK
	var least := 9.0
	for k in 8:
		var d := Vector3.BACK.rotated(Vector3.UP, TAU * k / 8.0)
		for i in range(2, 24):
			var q: Vector3 = at + d * i * 0.03
			if not World.ray(at + Vector3.UP * 0.05, q + Vector3.UP * 0.05, World.SOLID).is_empty(): break
			if World.ray(q + Vector3.UP * 0.05, q + Vector3.DOWN * 0.3, World.SOLID).is_empty():
				if i < least:
					least = i
					way = d
				break
	var p := Props.make(&"box", Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), at), {"size": s, "title": "sign that says no" if level < 4 else "sign that says please", "worth": 6})
	p.mass = 0.03 + s.x * 0.3
	for c in p.get_children(): if c is MeshInstance3D: (c as MeshInstance3D).mesh = null
	var k := Kit.new()
	_draw(k, s, "NO" if level < 4 else "please", 0.0 if level > 3 else 0.02 * level)
	k.build(p, "Card")
	return p


## Two leaves that lean on each other. -z is the side with the word, and so is the back: a cat may sit on either side.
static func _draw(k: Kit, s: Vector3, word: String, wild: float) -> void:
	var paper := Mats.of("paper", Color(0.96, 0.95, 0.90))
	var ink := Mats.of("paper", Color(0.05, 0.05, 0.07))
	var lean := atan2(s.z * 0.5, s.y)
	var high := Vector2(s.z * 0.5, s.y).length()
	for side: float in [1.0, -1.0]:
		var f := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0, 0, -s.z * 0.5))
		# in here: x to the left of the reader, y up along the leaf, -z towards the reader
		k.box(Vector3(s.x, high, 0.0011), f * Transform3D(Basis.IDENTITY, Vector3(0, high * 0.5, 0.0006)), paper, 0.0)
		var n := word.length()
		var tall := high * (0.62 if n == 2 else 0.40)
		var wide := minf(s.x * 0.84 / n, tall * 0.95)
		var fat := tall * (0.17 if n == 2 else 0.11)
		for i in n:
			for l: Array in LETTERS[word[i]]:
				var x := (n * 0.5 - i) * wide
				var a := Vector2(x - l[0] * wide * 0.92, high * (0.5 if n == 2 else 0.42) + (l[1] - 0.5) * tall + wild * high * sin(i * 3.0 + 1.0))
				var b := Vector2(x - l[2] * wide * 0.92, high * (0.5 if n == 2 else 0.42) + (l[3] - 0.5) * tall + wild * high * sin(i * 3.0 + 1.0))
				var d := b - a
				k.box(Vector3(fat, d.length() + fat * 0.8, 0.0006), f * Transform3D(Basis(Vector3.BACK, atan2(-d.x, d.y)), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, -0.0006)), ink, 0.0)
		if n == 2: k.box(Vector3(s.x * 0.7, fat * 0.35, 0.0006), f * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0, high * 0.10, -0.0006)), ink, 0.0)             # underlined
