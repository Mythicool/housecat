class_name Ghosts
extends Node3D
## Nobody will believe it. What only a cat can know:
##   Ghosts.me.walls   fifteen of something in the walls (WallHunt)
##   Ghosts.me.lives   nine of them, and a spare cat that lies there (NineLives)
##   Ghosts.me.mirror  the cat in the mirror of the bathroom, once in a whole life (MirrorCat)
## In the saved life: the best hunt, the lives that are used, whether the mirror has had its turn, and which words the player has read.

const TEASE := Vector2(200.0, 420.0)          ## seconds between two noises in a wall that nobody has asked for
const STILL := 3.5               ## seconds that the cat has to be still for it

static var me: Ghosts

var walls := WallHunt.new()
var lives := NineLives.new()
var mirror := MirrorCat.new()
var best := 0
var known := {}                  ## words that need not be said again
var _tease := 100.0
var _still := 0.0


func _init() -> void:
	name = "Ghosts"
	me = self


func _ready() -> void:
	add_child(walls)
	add_child(lives)
	add_child(mirror)
	if World.sim: (World.sim as Sim).keepers["ghosts"] = self
	Bus.spells_end.connect(func(why: StringName) -> void: if why != &"paused": stop())
	Bus.state_changed.connect(func(s: StringName) -> void: if s == &"title": stop())


func _exit_tree() -> void:
	if me == self: me = null


func stop() -> void:
	walls.stop()
	lives.stop()
	mirror.stop()


# --- the saved life ---

func pack() -> Dictionary: return {"best": best, "lives": lives.used, "mirror": mirror.over, "known": known}


func unpack(d: Dictionary) -> void:
	stop()
	walls.rest = 0.0
	best = int(d.get("best", 0))
	lives.used = maxi(int(d.get("lives", 0)), 0)
	lives.rest = 0.0
	mirror.over = bool(d.get("mirror", false))
	known = d.get("known", {})


func hunted(count: int) -> void: best = maxi(best, count)


# --- words ---

## words: what is said the first time, and what later. The last one stays for ever, but not more than three times.
func think(what: String, words: Array) -> void:
	var n := int(known.get(what, 0))
	known[what] = n + 1
	if n < 3: Bus.thought.emit(words[mini(n, words.size() - 1)], 4.5)


# --- something is in there ---

func _process(dt: float) -> void:
	var c := World.cat as Cat
	if c == null or World.state != &"playing" or walls.on: return
	_tease -= dt
	_still = _still + dt if c.mode == Cat.Mode.GROUND and absf(c.speed) < 0.1 and not c.is_busy() and c.acts.rest != &"sleep" else 0.0
	if _tease > 0.0 or _still < STILL: return
	var w := walls.bare_wall()
	if w.is_empty(): return
	tease(w[0], w[1])


## A patter inside of the wall beside the cat, from here to there. The ears and the eyes follow it.
func tease(ring: WallRing, p: Vector2) -> void:
	_tease = randf_range(TEASE.x, TEASE.y)
	var side := 1.0 if randf() < 0.5 else -1.0
	for i in 4:
		var q := Vector2(p.x + side * (i - 1.5) * 0.35, 0.3)
		walls.signs.later(0.3 * i, func() -> void:
			if walls.on or World.state != &"playing": return
			Toys.sound(&"wall_patter", &"claw_wood", ring.place(q), -2.0, 0.9)
			walls._look_at(ring.place(q))
			walls.signs.puff(ring.place(Vector2(q.x, 0.13)), ring.out(q.x) * 0.1, 0.025))
	walls.signs.later(2.2, func() -> void: if not walls.on: walls._look_away())
	if int(known.get("walls", 0)) < 2: think("tease", ["Something is in this wall. Hold %s to listen, and meow at it (%s)." % [KeyCap.word("sense"), KeyCap.word("meow")]])


## Everything new is drawn once behind the loading screen, and the pictures get their nails.
func warm_up() -> void:
	walls.signs.prepare()
	if World.cam == null: return
	var spare := SecondCat.make(World.stage, &"smokey", NineLives.LAYER)          # it waits in the pool then, and the first life that is lost costs 2 ms instead of 5
	spare.put(World.cam.global_transform * Vector3(0.0, -0.1, -1.1), 0.0)
	var glasses: LooseGlasses = null
	if is_instance_valid(World.human):
		glasses = LooseGlasses.new(World.human as Human)
		glasses.process_mode = Node.PROCESS_MODE_DISABLED
		World.stage.add_child(glasses)
		glasses.global_transform = World.cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.15, 0.0, -0.8))
	var glass := MirrorView.new(World.SEE_CAT)
	glass.there = 1.0
	add_child(glass)
	glass.global_transform = World.cam.global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.0, -1.0))
	for i in 3:
		walls.signs.show_all(World.cam.global_transform * Vector3(0.0, 0.0, -0.9))
		await get_tree().process_frame
	spare.release()
	if glasses: glasses.queue_free()
	glass.queue_free()
	walls.signs.clear()
