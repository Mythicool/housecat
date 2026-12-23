class_name TypingCat
extends Node3D
## Robin's keyboard. Every paw on it types, and a paw that stays lets the letter run on, as keyboards do. The words appear on the desk screen in the middle of Robin's letter.
## A cat that types long enough finds the key that sends it.
##   TypingCat.now   typed (letters of the cat)   sent (letters that went out)   clear() Robin tidies it up    Bus.mischief: typing 5 for every 25 letters, letter_sent 30

const WIDE := 44
const HIGH := 15
const LETTERS := " abcdefghijklmnopqrstuvwxyz.,-?!';]="
const ROWS := ["qwertyuiop]", "asdfghjkl;'", "zxcvbnm,.-?"]
const DRAFT := ["dear all,", "", "thank you for the good year. here is the plan", "for january. please read it before monday and", "tell me what you think.", "", "the most important point is this, "]

static var now: TypingCat

var typed := 0
var sent := 0
var _page: Image
var _tex: ImageTexture
var _x := 0
var _y := 0
var _mat := ShaderMaterial.new()
var _down := ["", "", "", ""]
var _wait := [0.0, 0.0, 0.0, 0.0]
var _fresh := 0                  ## letters since the last letter went out
var _show := 0.0
var _keys: Node3D


static func place(keyboard: Node3D, screen: MeshInstance3D) -> TypingCat:
	var t := TypingCat.new()
	t.name = "TypingCat"
	t._keys = keyboard
	keyboard.add_child(t)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.545, 0.301)
	m.mesh = q
	m.material_override = t._mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.add_child(m)
	m.position.z = 0.0024
	return t


func _ready() -> void:
	now = self
	_mat.shader = load("res://shaders/props/set_screen.gdshader")
	_page = Image.create(WIDE, HIGH, false, Image.FORMAT_R8)
	_tex = ImageTexture.create_from_image(_page)
	_mat.set_shader_parameter("page", _tex)
	_mat.set_shader_parameter("cells", Vector2(WIDE, HIGH))
	clear()
	PawPlaces.add(_keys, AABB(Vector3(-0.175, 0.0, -0.068), Vector3(0.35, 0.06, 0.136)), _press, func(i: int) -> void: _down[i] = "")


func _exit_tree() -> void:
	if now == self: now = null


func clear() -> void:
	_page.fill(Color(0, 0, 0))
	_x = 0
	_y = 0
	_fresh = 0
	for i in DRAFT.size():
		_x = 0
		_y = i
		for c: String in DRAFT[i]: _put(c)
	_send()


func _put(c: String) -> void:
	if _x >= WIDE:
		_x = 0
		_y += 1
	if _y >= HIGH:                                  # the page moves up
		var rest := _page.get_region(Rect2i(0, 1, WIDE, HIGH - 1))
		_page.fill(Color(0, 0, 0))
		_page.blit_rect(rest, Rect2i(0, 0, WIDE, HIGH - 1), Vector2i.ZERO)
		_y = HIGH - 1
	_page.set_pixel(_x, _y, Color8(maxi(LETTERS.find(c), 0), 0, 0))
	_x += 1


func _send() -> void:
	_tex.update(_page)
	_mat.set_shader_parameter("cursor", Vector2(_x, _y))


func _letter(at: Vector3) -> String:
	var p := _keys.global_transform.affine_inverse() * at
	if p.z > 0.045: return " "
	var row: String = ROWS[clampi(int((p.z + 0.058) / 0.036), 0, 2)]
	return row[clampi(int((p.x + 0.16) / 0.32 * row.length()), 0, row.length() - 1)]


func _press(i: int, at: Vector3) -> void:
	for k in randi_range(1, 3): _type(_letter(at + _keys.global_basis.x * randf_range(-0.022, 0.022)), at)
	_down[i] = _letter(at)
	_wait[i] = 0.5
	_send()


func _type(c: String, at: Vector3) -> void:
	_put(c)
	typed += 1
	_fresh += 1
	Sfx.play(&"key", at)
	if typed % 25 == 0: Bus.mischief.emit(&"typing", self, 5, at)
	if _fresh < 90 or randf() > 0.12: return
	sent += 1
	_fresh = 0
	_show = 3.2
	Sfx.play(&"robot_chime", at, -10.0, 1.6)
	Bus.mischief.emit(&"letter_sent", self, 30, at)
	Bus.cat_did.emit(&"letter_sent", self)


func _physics_process(dt: float) -> void:
	if _show > 0.0:
		_show -= dt
		_mat.set_shader_parameter("sent", smoothstep(0.0, 0.5, _show) * smoothstep(3.2, 2.7, _show))
		if _show <= 0.0: clear()
		return
	var more := false
	for i in 4:
		if _down[i] == "": continue
		_wait[i] -= dt
		if _wait[i] > 0.0: continue
		_wait[i] = 0.075
		_type(_down[i], _keys.global_position)
		more = true
	if more: _send()
