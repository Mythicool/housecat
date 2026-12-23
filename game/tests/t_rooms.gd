extends Bench
## The five smaller rooms: four pictures of each room, at the height of a cat, one sheet per room and hour.
## TAG=rooms bash tools/gd.sh 100 --resolution 1280x720 -- --auto=t_rooms --mods=core,gen,house --rooms=bedroom,office,bath,hall,utility     --look=bedroom,bath   --hours=13,19
##   --only=speed measures every room at 13 and 19 o'clock, use --resolution 2560x1440. --only=places checks that nothing stands in a doorway.
## From the live bench: await load("res://tests/t_rooms.gd").room_sheet(t, "bedroom", 13.0)

const VIEWS := {
	"living": [[Vector3(-5.4, 0.35, 4.0), Vector3(-1.0, 0.6, 0.6), 64.0], [Vector3(-0.4, 0.35, -0.2), Vector3(-5.6, 0.6, 3.6), 64.0],
		[Vector3(-3.3, 0.35, -0.4), Vector3(-2.2, 0.5, 4.4), 64.0], [Vector3(-2.6, 0.40, 3.6), Vector3(-6.0, 0.8, 1.0), 64.0]],
	"kitchen": [[Vector3(-2.5, 0.35, -1.5), Vector3(-5.4, 0.7, -4.6), 64.0], [Vector3(-6.0, 0.35, -4.2), Vector3(-2.6, 0.7, -1.6), 64.0],
		[Vector3(-4.6, 1.25, -2.6), Vector3(-4.0, 0.95, -4.8), 60.0], [Vector3(-3.0, 0.35, -3.8), Vector3(-5.8, 0.4, -1.4), 64.0]],
	"bedroom": [[Vector3(2.75, 0.35, 0.75), Vector3(5.2, 0.5, 0.2), 64.0], [Vector3(6.2, 0.40, 4.4), Vector3(3.6, 0.6, 0.0), 64.0],
		[Vector3(4.6, 0.35, 4.5), Vector3(4.6, 0.6, -0.8), 64.0], [Vector3(4.9, 0.95, 0.9), Vector3(3.0, 0.75, 3.6), 64.0]],
	"office": [[Vector3(3.15, 0.35, -1.7), Vector3(5.2, 0.6, -4.6), 64.0], [Vector3(6.2, 0.40, -4.2), Vector3(3.6, 0.6, -1.6), 64.0],
		[Vector3(5.75, 1.02, -4.1), Vector3(4.6, 0.82, -4.75), 60.0], [Vector3(6.2, 0.35, -2.4), Vector3(3.4, 0.7, -4.6), 64.0]],
	"bath": [[Vector3(1.7, 0.35, -2.6), Vector3(1.2, 0.6, -4.9), 66.0], [Vector3(2.7, 0.40, -2.6), Vector3(0.7, 0.6, -4.4), 66.0],
		[Vector3(1.35, 0.35, -4.8), Vector3(2.6, 0.5, -2.8), 66.0], [Vector3(1.45, 0.98, -4.1), Vector3(2.85, 1.0, -4.45), 60.0]],
	"hall": [[Vector3(1.3, 0.35, 4.6), Vector3(1.4, 0.7, -2.3), 64.0], [Vector3(1.4, 0.35, -0.8), Vector3(1.5, 0.8, 5.0), 64.0],
		[Vector3(-1.3, 0.35, -1.7), Vector3(2.9, 0.6, -1.8), 64.0], [Vector3(2.1, 0.35, 1.5), Vector3(0.6, 0.6, 4.2), 64.0]],
	"utility": [[Vector3(-1.2, 0.35, -2.6), Vector3(-0.4, 0.6, -4.9), 66.0], [Vector3(0.2, 0.35, -2.7), Vector3(-1.4, 0.6, -4.8), 66.0],
		[Vector3(-1.3, 0.40, -4.6), Vector3(0.2, 0.6, -2.8), 66.0], [Vector3(-0.7, 1.15, -3.1), Vector3(-0.3, 0.9, -4.9), 60.0]],
}


func go() -> void:
	var only := World.arg("only", "look,places,speed").split(",")
	var rooms := World.arg("look", "bedroom,office,bath,hall,utility").split(",")
	if only.has("places"):
		BathParts.check_places()
		BathParts.check_geometry(World.house.get_node("Bath"))
		UtilityParts.audit()
		expect(true, "nothing stands in a doorway")
	if only.has("speed"): await secs(10.0)          # after the start threads still cut shards and make sounds, the first room would get their cost
	for h in World.arg("hours", "13,19").split(","):
		for r in rooms:
			if only.has("look"): await room_sheet(self, r, float(h))
			if only.has("speed"): await _speed(r, float(h))
	if only.has("look"): expect(true, "sheets are in " + dir)


func _speed(room: String, hour: float) -> void:
	World.clock.set_time(hour)
	await World.light.settle()
	var v: Array = VIEWS[room][1]
	look(v[0], v[1], v[2])
	bring(v[0], v[1])
	await secs(1.0)
	var r := await perf("%s at %s" % [room, hour], 1.5)
	expect(r.get("fps", 0.0) >= 60.0 and r.get("draws", 0) < 2500, "%s at %s: %s" % [room, hour, r])


## In the game the cat is always before the camera and Robin is often near: the lamps around them draw their shadows in every picture.
static func bring(from: Vector3, to: Vector3) -> void:
	var ahead := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	if World.cat: World.cat.teleport(Vector3(from.x, 0.03, from.z) + ahead * 0.9, atan2(-ahead.x, -ahead.z))
	if World.human: World.human.teleport(Vector3(from.x, 0.0, from.z) + ahead * 1.9, 0.0)


static func room_sheet(t: Bench, room: String, hour: float, name := "room", width := 720) -> void:
	World.clock.set_time(hour)
	if World.light and World.light.has_method("settle"): await World.light.settle()
	await t.sheet("%s_%s_%s" % [name, room, str(hour).replace(".", "_")], VIEWS[room], 2, width, 40)
