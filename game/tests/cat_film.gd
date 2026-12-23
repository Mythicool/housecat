class_name CatFilm
extends RefCounted
## Pictures of fast motion. The game stands still for every picture, so a slow computer changes nothing.
## series: one sheet with many moments. ghosts: one picture in which copies of the cat stand along the way.

var t: Bench
var _ghosts: Array[Node3D] = []


func _init(bench: Bench) -> void:
	t = bench


## Takes a picture every few ticks. view: [from, to, fov] for a fixed eye, or empty for the camera of the game.
func series(file: String, count := 8, every := 5, view := [], columns := 4, width := 480) -> void:
	var list: Array[Image] = []
	if view.is_empty(): t.game_view()
	else: t.look(view[0], view[1], view[2])
	for i in count:
		if i > 0:
			for k in every: await t.get_tree().physics_frame
		await t.wait(2)                             # the signal comes before the nodes move, so the eye needs a second picture
		t.get_tree().paused = true
		await t.wait(1)
		list.append(await t.picture(width))
		t.get_tree().paused = false
	t.paste(file, list, columns)
	t.game_view()


## Leaves copies of the body behind for some time. Then snap and call clear().
func ghosts(count := 8, every := 5) -> void:
	var cat: Cat = World.cat
	var body: Node3D = cat.get_meta("body")
	for i in count:
		if i > 0:
			for k in every: await t.get_tree().physics_frame
		await t.get_tree().process_frame
		var g: Node3D = Node3D.new()
		for m in body.get_children():
			if m is MeshInstance3D: g.add_child((m as MeshInstance3D).duplicate(0))
		World.stage.add_child(g)
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		g.global_transform = body.global_transform
		_ghosts.append(g)


func clear() -> void:
	for g in _ghosts: g.queue_free()
	_ghosts.clear()
