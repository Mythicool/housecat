extends Bench
## Synthetic probe readbacks. Run headless with --auto=t_bounce_cache --mods=none.
func go() -> void:
	var bounce := Bounce.new()
	var p := Vector3(-6.5, 0.1, -4.9)
	var q := Vector3(-1.44, 0.1, -4.9)
	expect(bounce._sample_brightness(p, Vector3.RIGHT) == 0.0, "waiting for the first readback")

	var data := PackedByteArray()
	data.resize(Bounce.CELLS.x * Bounce.CELLS.y * Bounce.CELLS.z * 8)
	data.fill(0)
	# Only one nonzero sample in each room's mean (30 samples in room 0, 12 in room 1).
	# Floor and ceiling probes affect only the local reading.
	var second := Bounce.GRID[1].x
	data.encode_half(Bounce._place(0, 1, 0), 1.0)
	data.encode_half(Bounce._place(second, 1, 0), 6.0)
	data.encode_half(Bounce._place(0, 0, 0), 2.0)
	data.encode_half(Bounce._place(0, 0, 0) + 2, 1.0)
	data.encode_half(Bounce._place(0, 6, 0), 4.0)
	data.encode_half(Bounce._place(second, 0, 0), 2.0)
	bounce._seen = data
	expect(bounce._sample_brightness(p, Vector3.RIGHT) == sqrt((1.0 / 30.0) * 3.0), "first room keeps full precision")
	expect(bounce._sample_brightness(q, Vector3.DOWN) == 1.0, "another room has its own mean")
	expect(bounce._sample_brightness(p, Vector3.LEFT) == sqrt(1.0 / 30.0), "turning changes the local light")
	expect(bounce._sample_brightness(p + Vector3.UP * 2.4, Vector3.LEFT) == sqrt((1.0 / 30.0) * 4.0), "moving changes the local probe")
	expect(bounce._sample_brightness(Vector3.UP * 4.0, Vector3.DOWN) == -1.0, "above the house")

	var next := data.duplicate()
	next.encode_half(Bounce._place(0, 1, 0), 10.0)
	next.encode_half(Bounce._place(second, 1, 0), 24.0)
	bounce._seen = next
	expect(bounce._sample_brightness(p, Vector3.RIGHT) == 1.0, "new readback replaces the first room mean")
	expect(bounce._sample_brightness(q, Vector3.DOWN) == 2.0, "new readback replaces every cached room")
	bounce._seen = PackedByteArray()
	expect(bounce._sample_brightness(q, Vector3.DOWN) == 0.0, "an empty readback has no cached light")
	if bounce._rd != null: bounce.close()
