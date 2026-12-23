extends Node
## Autoload "Sfx". Every sound of the game is asked for here by name. This is a stand-in: the audio task replaces the insides, the public functions stay.
## Names that do not exist yet are collected in user://missing_sounds.txt, so the audio task knows what to build.

var _missing := {}


## A sound at a place.
func play(sound: StringName, _pos := Vector3.ZERO, _db := 0.0, _pitch := 1.0) -> void:
	_miss(sound)


## A sound that follows a node until stop(). Returns a handle.
func loop(sound: StringName, _on: Node3D = null, _db := 0.0, _pitch := 1.0) -> int:
	_miss(sound)
	return 0


func tune(_handle: int, _db: float, _pitch := 1.0) -> void: pass
func stop(_handle: int, _fade := 0.2) -> void: pass


## Two things hit each other. a, b: surface names (see World.surface). size: 0 tiny .. 1 big furniture.
func impact(a: StringName, b: StringName, _speed: float, _pos: Vector3, _size := 0.3) -> void:
	_miss(StringName("impact_%s_%s" % [a, b]))


## A sound without a place, for menus.
func ui(sound: StringName, _db := 0.0) -> void:
	_miss(sound)


func _miss(n: StringName) -> void:
	if _missing.has(n): return
	_missing[n] = true
	var f := FileAccess.open("user://missing_sounds.txt", FileAccess.WRITE)
	if f: f.store_string("\n".join(_missing.keys()))
