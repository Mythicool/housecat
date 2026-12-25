extends Node
## The loading screen in the browser: the page draws it (web/page.js), because it is there before the game is. main.gd calls tell and finish like those of loading.gd.

const FILE := "user://boot_times.json"
var _start := Time.get_ticks_msec()
var _known := 0.0


func _ready() -> void:
	if FileAccess.file_exists(FILE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary: for t: Variant in d.values(): _known += float(t)


func tell(share: float, words: String) -> void:
	var gone := (Time.get_ticks_msec() - _start) / 1000.0
	var all := _known
	if share > 0.12: all = lerpf(_known, gone / share, clampf(share * 1.4, 0.0, 1.0)) if _known > 0.0 else gone / share
	WebPage.tell(share, words, all * (1.0 - share) if all > 0.0 else -1.0)


## The first pictures are slow, nobody has to see them.
func finish() -> void:
	for i in 4: await World.drawn()
	WebPage.run("housecat.ready()")
	queue_free()
