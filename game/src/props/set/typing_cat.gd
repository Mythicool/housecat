class_name TypingCat
extends Node3D
## Robin's keyboard. Every paw on it types, and a paw that stays lets the letter run on, as keyboards do. The words appear on the desk screen in the middle of Robin's letter.
## A cat that types long enough finds the key that sends it. From its second visit on it finds a shop first (page, see src/goat/secrets/shop.gd), and after the order the letter goes on. The laptop beside it has a smaller page: a message to a mother. It only types while it is open.
##   TypingCat.now   typed (letters of the cat)   sent (letters that went out)   clear() Robin tidies it up    Bus.mischief: typing 5 for every 25 letters, letter_sent 30

const LETTERS := " abcdefghijklmnopqrstuvwxyz.,-?!';]=0123456789[:*"
const ROWS := ["qwertyuiop]", "asdfghjkl;'", "zxcvbnm,.-?"]
const MESSAGE := ["hi mum,", "", "yes, i eat well. the cat", "is fine. the cat is", "always fine.", "", "see you on "]
const DRAFT := ["dear all,", "", "thank you for the good year. here is the", "plan for january. please read it before", "monday and tell me what you think.", "", "the most important point is this, "]

static var now: TypingCat        ## the one on the desk
static var laptop: TypingCat

var page: OrderShop.Leaflet         ## the shop on this screen, null when nobody has opened one
var call_: Node3D                ## the video call on this screen (src/goat/office/video_call.gd). Whoever is on asks first: call, shop, letter
var typed := 0
var sent := 0
var _wide := 44                  ## letters in a line, and lines on the page
var _high := 15
var _draft := DRAFT
var _half := Vector2(0.175, 0.068)          ## of the field of keys, metres
var _lid: Leaf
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
	now = t
	t._keys = keyboard
	keyboard.add_child(t)
	t._show_on(screen, Vector2(0.545, 0.301), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0024)))
	return t


## lid: the hinge of the laptop, see OfficeTech._laptop. Its inside looks down while it is shut.
static func place_laptop(lid: Leaf) -> TypingCat:
	var t := TypingCat.new()
	laptop = t
	t._wide = 30
	t._high = 10
	t._draft = MESSAGE
	t._half = Vector2(0.137, 0.043)
	t._lid = lid
	t._keys = Node3D.new()
	t._keys.name = "LaptopKeys"
	lid.get_parent().add_child(t._keys)
	t._keys.transform = (lid.get_parent() as Node3D).global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, lid.global_position + Vector3(0, -0.009, 0.0715))
	t._keys.add_child(t)
	t._show_on(lid, Vector2(0.273, 0.168), Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, -0.0014, 0.107)))
	for b: Node in lid.get_parent().get_children():          # a laptop is a warm place
		if b is StaticBody3D and (b as Node3D).global_position.distance_to(t._keys.global_position + Vector3(0, -0.003, 0.034)) < 0.05: b.set_meta("warm", true)
	return t


func _show_on(screen: Node3D, size: Vector2, at: Transform3D) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.add_child(m)
	m.transform = at


func _ready() -> void:
	name = "TypingCat"
	_mat.shader = load("res://shaders/props/set_screen.gdshader")
	_page = Image.create(_wide, _high, false, Image.FORMAT_R8)
	_tex = ImageTexture.create_from_image(_page)
	_mat.set_shader_parameter("page", _tex)
	_mat.set_shader_parameter("cells", Vector2(_wide, _high))
	clear()
	PawPlaces.add(_keys, AABB(Vector3(-_half.x, 0.0, -_half.y), Vector3(_half.x * 2.0, 0.06, _half.y * 2.0)), _press, _lift)


func _exit_tree() -> void:
	if now == self: now = null
	if laptop == self: laptop = null


func clear() -> void:
	if page: page.shut()
	_page.fill(Color(0, 0, 0))
	_x = 0
	_y = 0
	_fresh = 0
	for i in _draft.size():
		_x = 0
		_y = i
		for c: String in _draft[i]: _put(c)
	_send()


func _put(c: String) -> void:
	if _x >= _wide:
		_x = 0
		_y += 1
	if _y >= _high:                                  # the page moves up
		var rest := _page.get_region(Rect2i(0, 1, _wide, _high - 1))
		_page.fill(Color(0, 0, 0))
		_page.blit_rect(rest, Rect2i(0, 0, _wide, _high - 1), Vector2i.ZERO)
		_y = _high - 1
	_page.set_pixel(_x, _y, Color8(maxi(LETTERS.find(c), 0), 0, 0))
	_x += 1


func _send() -> void:
	_tex.update(_page)
	_mat.set_shader_parameter("cursor", Vector2(_x, _y))


func _letter(at: Vector3) -> String:
	var p := _keys.global_transform.affine_inverse() * at
	p = Vector3(p.x * 0.175 / _half.x, p.y, p.z * 0.068 / _half.y)          # measured on the keys of the desk
	if p.z > 0.045: return " "
	var row: String = ROWS[clampi(int((p.z + 0.058) / 0.036), 0, 2)]
	return row[clampi(int((p.x + 0.16) / 0.32 * row.length()), 0, row.length() - 1)]


func _lift(i: int) -> void:
	_down[i] = ""
	if call_: call_.lift(i)
	if page: page.lift(i)


func _press(i: int, at: Vector3) -> void:
	if _lid and _lid.amount < 0.4: return
	if call_ and call_.paw(i, at): return
	if page and _show <= 0.0 and page.paw(i, (_keys.global_transform.affine_inverse() * at).x / _half.x):
		for k in 2: _count(at)
		return
	for k in randi_range(1, 3): _type(_letter(at + _keys.global_basis.x * randf_range(-0.022, 0.022)), at)
	_down[i] = _letter(at)
	_wait[i] = 0.5
	_send()


func _type(c: String, at: Vector3) -> void:
	_put(c)
	_fresh += 1
	_count(at)
	if _fresh < 90 or randf() > 0.12: return
	sent += 1
	_fresh = 0
	_show = 3.2
	Sfx.play(&"robot_chime", at, -10.0, 1.6)
	Bus.mischief.emit(&"letter_sent", self, 30, at)
	Bus.cat_did.emit(&"letter_sent", self)


func _count(at: Vector3) -> void:
	typed += 1
	Sfx.play(&"key", at)
	if typed % 25 == 0: Bus.mischief.emit(&"typing", self, 5, at)


func _physics_process(dt: float) -> void:
	if call_ and call_.tick(dt): return
	if page and page.tick(dt): return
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
