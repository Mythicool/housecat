extends RefCounted
## Gold letters, stamped into covers and tins: round capitals of one stroke, the same alphabet that the labels of the house are printed with (package_ink.gdshaderinc), here as thin bars that stand out a little.
## Each number is a half unit (x, y) pair in hex, 80 more lifts the pen, 7f ends the letter.

const PATHS: Array[String] = [
	"0a20406a9656", "0a004061644505c566694a0a", "61502001092a5a69", "0a003051626859 3a0a", "60000a6a8555", "60000a8555", "61502001092a5a696636", "000a8565e06a", "1050b03a9a5a", "206068594a2a0908", "000ae006a46a",
	"000a6a", "0a0036606a", "0a006a60", "20406 1694a2a090120", "0a004061644505", "204061694a2a090120c76a", "0a004061644505b56a", "6140200103145667694a2a09", "0060b03a", "0008192a4a596860", "003a60", "001a355a60", "006ae00a", "003560b53a", "00600a6a",
	"204061694a2a090120", "02303a8a6a", "02112040516264 0a6a", "01205061643566695a2a09", "4a400767", "600005345465694a2a09", "60301103092a4a6966551506", "00602a", "14012040615406093a696614", "0a4a6961402001041545 64", "393a"]
const ABC := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789."
const WIDE := 0.92               ## from letter to letter, in heights

static var _strokes := {}


## place: Vector2 (x to the right, y up, from the middle of the line) -> Vector3 on the surface.
static func write(k: Kit, words: String, high: float, mat: Material, place: Callable, thick := 0.075) -> void:
	var unit := high / 5.0
	for i in words.length():
		var x := (i - (words.length() - 1) * 0.5) * WIDE * high
		for s: Array in _of(words[i]):
			var p := []
			for q: Vector2 in s: p.append(place.call(Vector2(x + (q.x - 1.5) * unit, (2.5 - q.y) * unit)))
			k.tube(p, thick * high, Kit.HERE, mat, false, 1, 6)


## Print on a plane. A bent tube can fold over itself at the sharp turn
## of an N or a 4. A short overlap keeps the ink continuous at each corner.
static func stamp(k: Kit, words: String, high: float, mat: Material, at: Transform3D, weight := 0.14) -> void:
	var save := k.frame
	k.frame = save * at
	for i in words.length():
		var x := (i - (words.length() - 1) * 0.5) * WIDE * high
		for stroke: Array in _of(words[i]):
			var last := Vector3.ZERO
			for j in stroke.size():
				var q: Vector2 = stroke[j]
				var p := Vector3(x + (q.x - 1.5) * high * 0.2, (2.5 - q.y) * high * 0.2, 0)
				if j > 0:
					var along := (p - last).normalized() * high * weight * 0.5
					var n := Vector3(-along.y, along.x, 0)
					var a := last - along * 0.72
					var b := p + along * 0.72
					k.quad(a + n, b + n, b - n, a - n, mat)
				last = p
	k.frame = save


## The largest letters that fit into this width.
static func fit(words: String, wide: float, high: float) -> float: return minf(high, wide / maxf(words.length() * WIDE, 0.1))


static func _of(c: String) -> Array:
	if _strokes.has(c): return _strokes[c]
	var all := []
	var n := ABC.find(c)
	if n >= 0:
		var path := PATHS[n].replace(" ", "")
		var now := []
		for i in range(0, path.length(), 2):
			var code := path.substr(i, 2).hex_to_int()
			if code >= 128:
				if now.size() > 1: all.append(now)
				now = []
			now.append(Vector2((code >> 4) & 7, code & 15) * 0.5)
		if now.size() > 1: all.append(now)
	_strokes[c] = all
	return all
