class_name Film
extends RefCounted
## One film of a pet camera: ten small pictures, four in a second, side by side in one texture (GRID), and what is known about them.

const SIZE := Vector2i(384, 216)
const COUNT := 10
const GRID := Vector2i(5, 2)
const EACH := 0.25               ## seconds between two pictures

var id := 0
var weight := 0.0                ## 0 .. 1.5, how great the moment is
var kind: StringName = &"moment" ## moment, run, crime, slip, nose, fall (the camera itself), wall
var words := ""                  ## what happens in it, for the diary
var day := 1
var hour := 12.0
var nr := 1                      ## of the camera
var best := 5                    ## number of the best picture
var spots := PackedVector2Array()          ## where the hero is in each picture, 0 .. 1
var crimes: Array = []           ## {words, points, seen}
var seen := false                ## Robin has watched it
var tex: Texture2D               ## comes a moment after the last picture
var born := 0.0                  ## Props.now() of its great moment


func pack() -> Dictionary:
	var s := []
	for p in spots: s.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001)])
	return {"id": id, "weight": weight, "kind": String(kind), "words": words, "day": day, "hour": hour, "nr": nr, "best": best, "spots": s, "crimes": crimes, "seen": seen}


static func from(d: Dictionary) -> Film:
	var f := Film.new()
	f.id = int(d.get("id", 0))
	f.weight = float(d.get("weight", 0.6))
	f.kind = StringName(str(d.get("kind", "moment")))
	f.words = str(d.get("words", ""))
	f.day = int(d.get("day", 1))
	f.hour = float(d.get("hour", 12.0))
	f.nr = int(d.get("nr", 1))
	f.best = clampi(int(d.get("best", 5)), 0, COUNT - 1)
	for p: Variant in (d.spots if d.get("spots") is Array else []): if p is Array and p.size() == 2: f.spots.append(Vector2(p[0], p[1]))
	for c: Variant in (d.crimes if d.get("crimes") is Array else []): if c is Dictionary and c.has("points"): f.crimes.append({"words": str(c.get("words", "")), "points": int(c.points), "seen": bool(c.get("seen", false))})
	f.seen = bool(d.get("seen", false))
	return f


func spot(i: int) -> Vector2: return spots[i] if i >= 0 and i < spots.size() else Vector2(0.5, 0.5)


## Nobody has seen this crime until now.
func secret() -> Dictionary:
	for c: Dictionary in crimes: if not c.seen: return c
	return {}


## The place of one picture in the texture.
static func cell(i: int) -> Rect2i: return Rect2i(Vector2i(i % GRID.x, i / GRID.x) * SIZE, SIZE)


## One picture as a texture of its own, for paper.
func still(i := -1) -> Texture2D:
	if tex == null: return null
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(cell(best if i < 0 else i))
	return a
