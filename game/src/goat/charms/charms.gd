class_name Charms
extends Node
## The charms on the collar (Charms.me, null when this part is not loaded). Lost bells set them free, one or two are worn, the key "charm" uses them.
##   found        ids of the bells, see LostBells        unlocked()  ids of the charms that can be worn
##   worn         one id, with nine bells two            wear(ids) puts them on
##   use()        what a tap does: the charm, or the new thing that two of them make together (CharmPairs)
##   end_all(why) everything that works now is over and the house is as it was. Bus.spells_end calls it
## It is kept in the life of the cat as World.sim.keepers["charms"].

const ORDER: Array[StringName] = [&"thunder", &"static", &"toast", &"dot", &"heavy", &"rubber"]
const NEEDS := [1, 2, 3, 5, 7, 9]              ## bells
const HOLD := 0.4                              ## seconds of the key for the next charm
const TASTE := 0.15                            ## seconds of the sound of a charm when it is chosen
const FILES := {&"thunder": "thunder", &"static": "static_fur", &"toast": "toast", &"dot": "red_dot", &"heavy": "heavy", &"rubber": "rubber_bones"}

static var me: Charms

var found: Array[String] = []
var worn: Array[StringName] = []
var all := {}                    ## id -> Charm
var bells: LostBells
var pairs: CharmPairs
var paper: CharmPaper
var hangs: CharmPendants
var cat: Cat
var cost_usec := 0
var _held := -1.0                ## seconds that the key is down, -1 = it is up
var _used := false               ## this press has done its work


func _init() -> void:
	name = "Charms"
	me = self


func _ready() -> void:
	cat = World.cat as Cat
	if cat == null:
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	for id in ORDER:
		var f := "res://src/goat/charms/%s.gd" % FILES[id]
		if not ResourceLoader.exists(f): continue
		var c: Charm = (load(f) as GDScript).new()
		c.id = id
		c.name = String(id).capitalize()
		add_child(c)
		c.setup(cat)
		all[id] = c
	pairs = CharmPairs.new(self)
	hangs = CharmPendants.new()
	add_child(hangs)
	paper = CharmPaper.new()
	add_child(paper)
	bells = World.stage.get_node_or_null(^"LostBells") as LostBells
	if bells: bells.taken.connect(take_bell)
	Bus.spells_end.connect(end_all)
	if World.sim: (World.sim as Sim).keepers["charms"] = self


## The user interface begins after the charms. Below its root everything is counted in a screen that is 1080 high.
func write_on_screen() -> void: if paper and World.ui: paper.reparent((World.ui as Ui).root, false)


## Everything that is new to the graphics card is drawn once behind the loading screen, and all shapes are made.
func warm_up() -> void:
	if cat == null or World.cam == null: return
	var show := MeshInstance3D.new()
	World.stage.add_child(show)
	for id in ORDER: show.mesh = CharmShapes.charm(id)
	show.global_transform = World.cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.05, 0, -0.4))
	ShockRing.warm(World.cam)
	if ZapFlash.now: ZapFlash.now.zap(show.global_position, [show.global_position + Vector3.UP * 0.1], 1.0, 0.3)
	var dot: MeshInstance3D = all[&"dot"]._dot if all.has(&"dot") else null
	if dot:
		dot.global_transform = show.global_transform
		dot.visible = true
	if all.has(&"toast"): all[&"toast"]._tie()
	if all.has(&"thunder"): all[&"thunder"]._look_for()                 # all doors and drawers of the house: 15 ms that the first meow does not have
	for i in ORDER.size():
		show.mesh = CharmShapes.charm(ORDER[i])
		await get_tree().process_frame
	ShockRing.warmed()
	if dot: dot.visible = false
	if all.has(&"toast"): all[&"toast"]._slice.visible = false
	show.queue_free()


func _exit_tree() -> void:
	if me == self: me = null


# --- bells ---

func take_bell(id: String) -> void:
	if found.has(id) or bells == null: return
	var b := bells.by_id(id)
	if b == null: return
	var at := b.place()
	var before := unlocked()
	found.append(id)
	bells.show_lost(found)
	bells.chord(found.size(), at)
	var who := LostBells.title(b.nr)
	Bus.secret_found.emit(StringName("bell_" + id), "the bell of %s" % who, at)
	var fresh := unlocked().filter(func(c: StringName) -> bool: return not before.has(c))
	paper.slip(who, LostBells.LIST[b.nr][2], found.size(), all[fresh[0]] if not fresh.is_empty() else null, unlocked().size() > 1)
	if not fresh.is_empty() and (worn.is_empty() or not all[worn[0]].on):
		wear([fresh[0]] if worn.size() < 2 else [worn[0], fresh[0]])


func unlocked() -> Array[StringName]:
	var l: Array[StringName] = []
	for i in ORDER.size(): if found.size() >= NEEDS[i] and all.has(ORDER[i]): l.append(ORDER[i])
	return l


func slots() -> int: return 2 if found.size() >= 9 else 1


## For the second leaf of the notes: [found, all].
func count() -> Array: return [found.size(), LostBells.LIST.size()]


# --- wearing ---

## Unknown ones, doubles and those that are not free are left out. [] takes everything off.
func wear(ids: Array) -> void:
	var may := unlocked()
	var list: Array[StringName] = []
	for i: Variant in ids:
		var id := StringName(str(i))
		if may.has(id) and not list.has(id) and list.size() < slots(): list.append(id)
	if list == worn: return
	end_all(&"changed")
	for id in worn: if not list.has(id): Bus.charm_changed.emit(id, false)
	worn = list
	hangs.show_them(worn)


## The key was held: the next one. With two on the collar the second one goes on first, then the first.
func next() -> void:
	var may := unlocked()
	if may.is_empty(): return
	if slots() == 1 or may.size() < 2:
		wear([may[(may.find(worn[0]) + 1) % may.size()] if not worn.is_empty() else may[0]])
	else:
		var rows := CharmPairs.all_pairs(may)
		var k := -1
		for i in rows.size(): if worn.size() == 2 and rows[i].has(worn[0]) and rows[i].has(worn[1]): k = i
		wear(rows[(k + 1) % rows.size()])
	tell()


## The label, and a short sound of each: so one can change without looking.
func tell() -> void:
	paper.label(title(), worn)
	for i in worn.size():
		var n: Array = all[worn[i]].note
		get_tree().create_timer(0.17 * i + 0.01, false).timeout.connect(func() -> void: _taste(n))


## The first moment of a sound. The hand changes on quickly, and whole meows would lie on top of each other.
func _taste(n: Array) -> void:
	var s := Sfx.find(n[0])
	if s == &"" or not Sfx.ready_: return
	var take := Sfx._take(s)
	var p := Sfx.play_stream(take[0], take[1], Sfx.bank.rows[s][4] + n[2], cat.global_position + Vector3.UP * 0.2, n[1], &"Effects", TASTE + 0.10)
	if p == null: return
	var t := create_tween()
	t.tween_interval(TASTE)
	t.tween_property(p, ^"volume_db", -50.0, 0.06)
	t.tween_callback(p.stop)


func title() -> String:
	if worn.is_empty(): return ""
	return all[worn[0]].title if worn.size() == 1 else pairs.title(worn)


# --- using ---

func may_use() -> bool: return cat.listening() and not worn.is_empty()


func use() -> bool:
	if not may_use(): return false
	paper.away()
	cat.acts.stir()
	if worn.size() == 2:
		if pairs.use(worn): return true
		if pairs.rest > 0.0: (all[worn[0]] as Charm).tired()
		return false
	var c: Charm = all[worn[0]]
	if c.use(): return true
	if c.rest > 0.0: c.tired()
	return false


func end_all(why: StringName) -> void:
	_held = -1.0
	if pairs: pairs.end(why)
	for id: StringName in all: (all[id] as Charm).end(why)


func is_on() -> bool:
	for id: StringName in all: if (all[id] as Charm).on: return true
	return false


## Something still gets its strength back, also when nothing is worn.
func _rests() -> bool:
	for id: StringName in all: if (all[id] as Charm).rest > 0.0: return true
	return pairs.rest > 0.0 or all.has(&"toast") and all[&"toast"].butter < all[&"toast"].BUTTER


func _unhandled_input(e: InputEvent) -> void:
	if not cat.listening():
		_held = -1.0
		return
	if e.is_action_pressed(&"charm") and not e.is_echo():
		_held = 0.0
		_used = false
		if unlocked().size() < 2:                 # nothing to change, so there is nothing to wait for
			_used = true
			use()
	elif e.is_action_released(&"charm") and _held >= 0.0:
		_held = -1.0
		if not _used: use()


func _physics_process(dt: float) -> void:
	if worn.is_empty() and _held < 0.0 and not is_on() and not _rests():
		cost_usec = 0
		return
	var t0 := Time.get_ticks_usec()
	if _held >= 0.0:
		_held += dt / maxf(Engine.time_scale, 0.05)
		if _held > HOLD and not _used:
			_used = true
			next()
	for id: StringName in all:
		var c: Charm = all[id]
		c.rest = maxf(c.rest - dt, 0.0)
		if c.on or worn.has(id): c.tick(dt)
		elif id == &"toast": c.call(&"spread", dt)             # new butter comes also while another one hangs there
	if worn.size() == 2: pairs.tick(dt)
	else: pairs.rest = maxf(pairs.rest - dt, 0.0)
	cost_usec = Time.get_ticks_usec() - t0


# --- for the save ---

func pack() -> Dictionary: return {"bells": found.duplicate(), "worn": worn.map(func(w: StringName) -> String: return String(w))}


func unpack(d: Dictionary) -> void:
	end_all(&"new_life")
	for id: StringName in all: (all[id] as Charm).rest = 0.0
	if all.has(&"toast"): all[&"toast"].butter = all[&"toast"].BUTTER
	pairs.rest = 0.0
	found.clear()
	for b: Variant in d.get("bells", []): if LostBells.LIST.any(func(l: Array) -> bool: return l[0] == str(b)) and not found.has(str(b)): found.append(str(b))
	if bells: bells.show_lost(found)
	worn = []
	hangs.show_them(worn)
	wear(d.get("worn", []))
