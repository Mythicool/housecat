extends Bench
## Keep the real field initialization and _ready(), skipping only meshes and props.
class BareSnowman extends Snowman:
	func _make_body() -> void: pass
	func back() -> void: pass


func go() -> void:
	var previous: Callable = World.scenes.get(&"gerald", Callable())
	World.scenes.erase(&"gerald")
	var attached := 0
	var survivors := 0
	for i in 3:
		var snow := BareSnowman.new()
		var first := snow._solid
		expect(first == null, "snowman %d waits until ready to create its body" % i)
		add_child(snow)
		var used := snow._solid
		if used is Snowman.Body and used.get_parent() == snow:
			attached += 1
		World.scenes.erase(&"gerald")
		snow.free()
		for body in [first, used]:
			if is_instance_valid(body):
				survivors += 1
				body.free() # Clean up even when the leak returns.
	if previous.is_valid():
		World.scenes[&"gerald"] = previous
	expect(attached == 3, "all three snowmen attached their collision body")
	expect(survivors == 0, "no physics body survives its snowman (found %d)" % survivors)
