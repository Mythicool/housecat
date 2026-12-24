class_name Charm
extends Node
## One charm: one saying about cats that is true as long as it works. Charms makes all six and calls:
##   use(o)       the key. o: numbers that a pair of charms changes. False: not now (it still rests)
##   end(why)     over at once, whatever goes on. It may come twice, and it gives back everything
##   tired()      the key while it still rests
##   tick(dt)     in every physics tick while it is worn or works
## Nothing is done in _process or _physics_process of a charm that nobody wears.

var id: StringName
var title := ""
var words := ""                  ## one line for the page of clothes
var note := [&"tap_metal", 1.0, 0.0]                ## what one hears when it is chosen: sound, pitch, dB
var on := false                  ## it works right now
var rest := 0.0                  ## seconds until it can be used again
var cat: Cat


func setup(of: Cat) -> void:
	cat = of


func use(_o := {}) -> bool: return false
func end(_why: StringName) -> void: pass
## The key came too early. Something small and silly says so, or the player thinks that the key is broken.
func tired() -> void: pass
func tick(_dt: float) -> void: pass


func body() -> CatBody: return cat.get_meta("body") as CatBody if cat.has_meta("body") else null


func motion() -> CatMotion: return cat.get_node_or_null(^"Motion") as CatMotion


## The middle of the cat, however it lies or flies.
func middle() -> Vector3: return cat.global_position + (Vector3.UP * CatFlop.THICK if cat.mode == Cat.Mode.FLOP else cat.global_basis.y * 0.17)


func trick(what: String, points: int) -> void: Bus.trick.emit(&"charm", what, points, cat.global_position)


## Robin has to do this now, whatever they do. Only the days on which they take the cat along are more important, and a cat on their head.
func call_robin(what: StringName, about: Variant, seconds: float) -> void:
	var h := World.human as Human
	if h == null or h.mind == null: return
	var firm := h.rodeo.on or h.hands.cat_on_arm or h.mind.scene != null and h.mind.scene.id in MindEvents.ALL
	h.mind.want(what, HumanMind.STERN if firm else HumanMind.STARE, about, seconds)


## Switches the state, and tells it.
func now_on(yes: bool) -> void:
	if on == yes: return
	on = yes
	Bus.charm_changed.emit(id, yes)
