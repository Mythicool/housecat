class_name RunRecords
extends RefCounted
## The best run of every room, in this life. Said only when an old one is broken.

signal broken(room: StringName, points: int, before: int)

var rooms := {}                  ## "kitchen" -> {points, day}
var best := {}                   ## the best of all: {points, words, room, day}


func take(bill: Dictionary) -> void:
	if not bill.paper: return
	var room := String(bill.room)
	var day: int = World.clock.day if World.clock else 1
	if best.is_empty() or bill.points > int(best.points): best = {"points": bill.points, "words": (bill.words as Array).slice(-6), "room": room, "day": day}
	var before := in_room(room)
	if bill.points <= before: return
	rooms[room] = {"points": bill.points, "day": day}
	if before > 0: broken.emit(StringName(room), bill.points, before)


func in_room(room: String) -> int: return int(rooms[room].points) if rooms.has(room) else 0


func pack() -> Dictionary: return {"rooms": rooms, "best": best}


func unpack(d: Dictionary) -> void:
	rooms = d.get("rooms", {})
	best = d.get("best", {})
