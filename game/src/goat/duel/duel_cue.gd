class_name DuelCue
extends RefCounted
## A slip at the top of the HUD. The next action is visible in full from the
## first frame, even when a wish or a thought comes up at the same time.

var _note: Paper
var _line := ""
var _pad := false


func clear() -> void:
	if is_instance_valid(_note): _note.queue_free()
	_note = null
	_line = ""


func show(words: String, action := "", score := "") -> void:
	var ui := World.ui as Ui
	if not ui or not ui.hud or (World.is_test and not World.args.has("ui")): return
	var line := words + action + score
	if line == _line and _pad == Ui.pad and is_instance_valid(_note): return
	clear()
	_line = line
	_pad = Ui.pad
	var text := Ink.new(words, 35.0, Ink.BLUE, Ink.PEN, {"weight": 1.14})
	var key: Paper
	if action == "dodge":
		var sides := KeyCap.word("left") if _pad else KeyCap.word("left") + " / " + KeyCap.word("right")
		key = KeyCap.with(sides, 43.0)
	elif action == "paw" and not _pad: key = KeyCap.with(Controls.label("paw"), 43.0)
	elif action != "": key = KeyCap.make(action, 43.0)
	var title := Ink.new(score, 27.0, Ink.RED, Ink.PEN, {"weight": 1.08}) if score != "" else null
	var width := text.size.x + (key.size.x + 12.0 if key else 0.0)
	var w := maxf(width, title.size.x if title else 0.0) + 56.0
	var y := 47.0 if title else 13.0
	_note = Paper.new(Vector2(w, y + 60.0), Paper.NOTE, Paper.LEFT | Paper.RIGHT, 21.0)
	_note.name = "DuelCue"
	_note.rotation = -0.017
	ui.hud.add_child(_note)
	_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note.position = Vector2((ui.wide - w) * 0.5, 34.0)
	if title:
		title.position = Vector2((w - title.size.x) * 0.5, 10.0)
		_note.add_child(title)
	if key:
		key.position = Vector2((w - width) * 0.5, y)
		_note.add_child(key)
	text.position = Vector2((w + width) * 0.5 - text.size.x, y + 3.0)
	_note.add_child(text)
