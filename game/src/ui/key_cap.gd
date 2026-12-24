class_name KeyCap
extends RefCounted
## Pictures of keys: KeyCap.make("use") is a small key with the letter E, or the button of the gamepad when the player holds one (Ui.pad).

const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back", JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
	JOY_BUTTON_MISC1: "Share", JOY_BUTTON_TOUCHPAD: "Pad", JOY_BUTTON_GUIDE: "Home"}


## The word on the key. "" when the gamepad has none for it.
static func word(action: String, pad := Ui.pad) -> String:
	var m: Array = Controls.MAP[action]
	if pad:
		if not m[1].is_empty(): return PAD.get(m[1][0], "?")
		if not m[2].is_empty():
			match m[2][0]:
				JOY_AXIS_TRIGGER_RIGHT: return "RT"
				JOY_AXIS_TRIGGER_LEFT: return "LT"
				JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "L"
				JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y: return "R"
	if m[0].is_empty(): return ""
	return {"Escape": "Esc", "mouse1": "mouse", "mouse2": "right mouse", "mouse3": "wheel"}.get(m[0][0], m[0][0])


static func make(action: String, high := 44.0, pad := Ui.pad) -> Paper:
	return with(word(action, pad), high)


static func with(words: String, high := 44.0) -> Paper:
	var i := Ink.new(words, high * 0.68, Color(0.16, 0.15, 0.17), Ink.PEN, {"weight": 1.25, "loose": 0.5})
	var k := Paper.new(Vector2(maxf(i.size.x + high * 0.55, high), high), Paper.KEY, 0, 1.0)
	k.tint = Color(0.95, 0.935, 0.90)
	i.position = Vector2((k.size.x - i.size.x) * 0.5 + high * 0.02, high * 0.10)
	k.add_child(i)
	return k
