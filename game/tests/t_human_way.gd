extends CatBench
## Robin finds the way through the house, opens things, holds things and carries the cat. Pictures land in shots/robin.
##   TAG=hw bash tools/gd.sh 120 --audio-driver Dummy --resolution 320x180 -- --mods=core,gen,house,props,cat,human --auto=t_human_way --only=map
## Parts: map trip leaves mug cat sees stations cost.     --film=door,mug,cat,fridge makes sheets at 640x480

const PARTS := ["map", "trip", "leaves", "mug", "cat", "sees", "stations", "cost"]

var robin: Human


func go() -> void:
	dir = dir.path_join("robin")
	DirAccess.make_dir_recursive_absolute(dir)
	robin = World.human as Human
	var only := World.arg("only").split(",", false)
	if only.is_empty() and World.arg("film") == "": only = PackedStringArray(PARTS)
	for n in only: await call("_part_" + n)
	for n in World.arg("film").split(",", false): await call("_film_" + n)


func _part_map() -> void:
	var map := HumanMap.new(World.stage, robin.global_position)
	print("  map %.0f ms, %d shapes, %d free cells of %d" % [map.cost_ms, map.shapes, map.free_cells, map._w * map._h])
	expect(map.cost_ms < 500.0, "the map takes less than 0.5 s")
	map.picture().save_png(dir.path_join("map.png"))
	var names: Array = Plan.stations.keys()
	var most := 0.0
	var all := 0.0
	var n := 0
	var lost := []
	for a: StringName in names:
		for b: StringName in names:
			if a == b: continue
			var t0 := Time.get_ticks_usec()
			var r := map.way(_floor_at(a), _floor_at(b))
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			if r == null: lost.append("%s-%s" % [a, b])
			most = maxf(most, ms)
			all += ms
			n += 1
	print("  %d ways: %.2f ms on average, %.2f ms at most, without a way: %d %s" % [n, all / n, most, lost.size(), str(lost).left(200)])
	expect(lost.is_empty(), "there is a way between all stations")
	expect(all / n < 5.0, "a way takes less than 5 ms")
	var far := {}
	for a: StringName in names:
		var p := _floor_at(a)
		var q := map.near(p)
		far[a] = snappedf(Vector2(p.x - q.x, p.z - q.z).length(), 0.01)
	print("  metres from a station to the free floor: ", far)


## The place on the floor where Robin stands for a station.
func _floor_at(name_: StringName) -> Vector3:
	var s: Dictionary = Plan.stations[{&"bed": &"bed_edge", &"sofa_nap": &"sofa"}.get(name_, name_)]
	var p: Vector3 = s.at.origin
	if s.pose == &"sit": p += -s.at.basis.z * Human.seat_way(p.y)
	return Vector3(p.x, 0.0, p.z)
