class_name Eyelids
extends ColorRect
## The eyes of the cat close and open over the whole picture: when a life begins, and when the cat sleeps. await shut(seconds), await open(seconds). half(share) lets them hang.

var _mat := ShaderMaterial.new()
var _tween: Tween
var amount := 0.0: set = half


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load("res://shaders/ui/eyelids.gdshader")
	material = _mat
	visible = false


func half(share: float) -> void:
	amount = share
	visible = share > 0.002
	_mat.set_shader_parameter(&"shut", share)


func shut(seconds: float, to := 1.0) -> void:
	await _go(to, seconds)


func open(seconds: float) -> void:
	await _go(0.0, seconds)


func _go(to: float, seconds: float) -> void:
	if _tween: _tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, ^"amount", to, seconds)
	await get_tree().create_timer(seconds + 0.02).timeout
