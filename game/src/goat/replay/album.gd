class_name Album
extends Node
## The snapshots of a life (keeper "album"): in the evening the best picture of the pet cameras is stuck into the diary, with white edges and tape, and all of them hang on a page of their own behind the notes.
## The pictures lie as small files in user://album/, at most 60, the oldest one goes first. The saved life only knows their names and words.
##   Album.me.of_the_day(page.day)     the picture of this day, {} when the cameras saw nothing        Album.me.add(image, "A dry line", day)     for others: one more picture
##   Album.me.pin(page, day, seconds)  sticks it on the diary (Pages.diary)        Album.me.leaf(pages, 0)     opens the page with all of them (Pages.notes)

const MOST := 60
const ROWS := 3
const COLUMNS := 4
const LINES := {                 ## what is written below it, by the kind of the film
	&"moment": ["I do not remember this.", "This is a different gray cat.", "Taken from my bad side.", "It looked better from the inside."],
	&"run": ["I meant to do all of that.", "In that order. On purpose.", "Nobody clapped.", "I would do it again. I will."],
	&"crime": ["I was never there.", "Somebody should look into this.", "It was like that when I came.", "This proves nothing."],
	&"slip": ["Robin is resting.", "The floor has caught them again.", "I did not laugh. The camera did not either.", "They have only two legs. It shows."],
	&"nose": ["My best side.", "A portrait.", "The camera likes me."],
	&"fall": ["The last thing it ever saw.", "It wanted to go."],
	&"wall": ["A quiet day.", "Nothing happened. Here is the proof."],
}

static var me: Album

var shots: Array = []            ## {file, words, day}, the oldest first
var _next := 1
var _dir := ""
var _test: PetCams.TestMedia


static func steps() -> Array:
	return [{"at": 766, "name": "Looking for the glue", "run": func() -> void:
			if World.sim == null or PetCams.me == null: return
			World.stage.add_child(Album.new())}]


func _init() -> void:
	name = "Album"
	me = self


func _ready() -> void:
	if World.is_test:
		_test = PetCams.TestMedia.for_run(World.main, "album")
		_dir = _test.path
	else:
		_dir = "user://album/"
		DirAccess.make_dir_recursive_absolute(_dir)
	(World.sim as Sim).keepers["album"] = self


func _exit_tree() -> void:
	if me == self: me = null


# --- the pictures ---

func of_the_day(day: int) -> Dictionary:
	for s: Dictionary in shots: if int(s.day) == day and s.get("diary", false): return s
	if PetCams.me == null: return {}
	var best: Film
	for f in PetCams.me.films: if f.day == day and f.tex and (best == null or f.weight >= best.weight): best = f
	if best == null: return {}
	var lines: Array = LINES.get(best.kind, LINES.moment)
	var s := add(best.tex.get_image().get_region(Film.cell(best.best)), lines[(best.id + day) % lines.size()], day)
	if not s.is_empty(): s["diary"] = true
	return s


func add(i: Image, words: String, day := -1) -> Dictionary:
	if i == null or i.is_empty(): return {}
	i.convert(Image.FORMAT_RGB8)
	var s := {"file": "shot_%d.jpg" % _next, "words": words, "day": day if day >= 0 else (World.clock.day if World.clock else 1)}
	if _dir.is_empty() or (_test and not _test.claim(_dir + s.file)): return {}
	if i.save_jpg(_dir + s.file, 0.88) != OK: return {}
	_next += 1
	shots.append(s)
	while shots.size() > MOST:
		var old := _dir + str(shots.pop_front().file)
		if _test: _test.discard(old)
		else: DirAccess.remove_absolute(old)
	return s


func texture_of(s: Dictionary) -> Texture2D:
	var path := _dir + str(s.file)
	if _dir.is_empty() or (_test and not _test.owns(path)): return null
	if not FileAccess.file_exists(path): return null
	var i := Image.load_from_file(path)
	return ImageTexture.create_from_image(i) if i and not i.is_empty() else null


# --- on paper ---

## A snapshot with white edges and a strip of tape. null when its file is gone.
func snapshot(s: Dictionary, wide: float, letters: float, tilt: float) -> Paper:
	var tex := texture_of(s)
	if tex == null: return null
	var edge := wide * 0.045
	var high := (wide - edge * 2.0) * 9.0 / 16.0
	var p := Paper.new(Vector2(wide, high + edge * 2.0 + letters * 1.75), Paper.NOTE, 0, float(hash(s.file) % 90))
	p.tint = Color(0.985, 0.98, 0.965)
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.position = Vector2(edge, edge)
	r.size = Vector2(wide - edge * 2.0, high)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	var small := minf(letters, letters * (wide - edge * 2.0) / maxf(Pen.measure(s.words, letters), 1.0))
	var i := Ink.new(s.words, small, Ink.BLUE, Ink.PEN)
	i.position = Vector2(edge + (wide - edge * 2.0 - Pen.measure(s.words, small)) * 0.5, high + edge * 1.5 + (letters - small) * 0.5)
	p.add_child(i)
	p.tape(Vector2(wide * 0.5 + tilt * 6.0, 0.0), -tilt * 1.6 - 2.0, wide * 0.24)
	p.rotation_degrees = tilt
	return p


## Sticks the picture of this day on the right edge of the diary, after the last line is written. Returns how far left the page has to begin, so that both have room.
func pin(p: Page, day: int, after: float, wide: float) -> float:
	var s := of_the_day(day)
	var middle := wide * 0.5 - 450.0
	if s.is_empty(): return middle
	var shot := snapshot(s, 430.0, 31.0, 3.6)
	if shot == null: return middle
	shot.position = Vector2(842.0, 92.0)
	p.add_child(shot)
	shot.modulate.a = 0.0
	var t := shot.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_interval(after)
	t.tween_callback(func() -> void:
		shot.scale = Vector2.ONE * 1.35
		Sfx.ui(&"ui_sticker"))
	t.tween_property(shot, ^"modulate:a", 1.0, 0.05)
	t.parallel().tween_property(shot, ^"scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if World.sim: (World.sim as Sim).keep.call_deferred()
	return minf(middle, wide - 1290.0)


## The page where all of them hang, twelve on a leaf, the newest first.
func leaf(pages: Pages, nr := 0) -> void:
	var p := Page.new(Vector2(1560, 930), "")
	p.back = pages.menu.close
	p.by_tab = true
	p.sheet.tape(Vector2(390, 4), 3.0, 130.0)
	p.sheet.tape(Vector2(1170, 4), -3.0, 130.0)
	var each := ROWS * COLUMNS
	var leaves := ceili(shots.size() / float(each))
	for k in each:
		var n := shots.size() - 1 - nr * each - k
		if n < 0: break
		var tilt := (float(hash(shots[n].file) % 100) / 100.0 - 0.5) * 5.0
		var shot := snapshot(shots[n], 342.0, 25.0, tilt)
		if shot == null: continue
		shot.position = Vector2(58.0 + k % COLUMNS * 368.0, 44.0 + k / COLUMNS * 268.0)
		p.sheet.add_child(shot)
		var d := Ink.new("Day %d" % int(shots[n].day), 24.0, Ink.CHALK, Ink.PEN).outlined()
		d.position = Vector2(26, 158)
		shot.add_child(d)
	p.button("Back", Vector2(70, 848), pages.menu.close)
	var turn := func(to: int) -> void:
		pages.menu.close()
		leaf(pages, to)
	if nr + 1 < leaves: p.button("Older ones", Vector2(1290, 848), turn.bind(nr + 1))
	if nr > 0: p.button("Newer ones", Vector2(1040, 848), turn.bind(nr - 1))
	pages.menu.open(p, Vector2(pages.ui.wide * 0.5 - 780.0, 70), 0.6)


# --- the saved life ---

func pack() -> Dictionary: return {"shots": shots.duplicate(true), "next": _next}


func unpack(d: Dictionary) -> void:
	shots.clear()
	_next = maxi(int(d.get("next", 1)), 1)
	if _dir.is_empty(): return
	var list: Variant = d.get("shots")
	for x: Variant in (list if list is Array else []):
		if not x is Dictionary or not x.has("file"): continue
		var file := str(x.file).get_file()
		if _test and not _test.owns(_dir + file): continue
		if FileAccess.file_exists(_dir + file):          # a picture that is gone is no fault
			shots.append({"file": file, "words": str(x.get("words", "")), "day": int(x.get("day", 1)), "diary": bool(x.get("diary", false))})
	if d.is_empty():
		if _test: _test.clear()
		else:
			for f in DirAccess.get_files_at(_dir): DirAccess.remove_absolute(_dir + f)
