class_name MirrorView
extends Node3D
## A real reflection in the mirror of the bathroom, for as long as this node lives. A second eye stands behind the wall, as far from the glass as the eye of the player on this side, and looks into the same room through the frame.
## Every point of its picture is drawn at the place of the glass through which it was seen (looking_glass.gdshader).
## low: it shows what one would see if the mirror hung so many metres lower. The real one ends above the head of a cat that sits on the counter. In a room nobody notices that, and one sees the whole cat.
## Everything of it is gone when the node is freed. At other times the mirror is polished metal, as always.

const GLASS := Rect2(-0.2795, 1.2155, 0.559, 0.709)          ## the metal between the frame, in the space of the basin (x, y)
const FRONT := 0.0424                                       ## metres before the wall
const DEEP := 2.5                                           ## metres from the glass to the wall behind the cat. Without an end it draws the garden through this wall: 30 million triangles instead of 4
const SHOWN := 0.05                                         ## metres of the counter that one sees below the paws

var there := 0.0:                ## 0 .. 1
	set(v):
		there = v
		_mat.set_shader_parameter("there", v)
var low := 0.0
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _mat := ShaderMaterial.new()


## shuts_out: picture layers that the mirror does not show.
func _init(shuts_out: int) -> void:
	name = "MirrorView"
	process_priority = 99                        # after the eye of the player
	top_level = true
	transform = BathParts.BASIN * Transform3D(Basis.IDENTITY, Vector3(GLASS.get_center().x, GLASS.get_center().y, FRONT))
	_cam.cull_mask = 0xFFFFF & ~shuts_out
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.use_hdr_2d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.add_child(_cam)
	add_child(_view)
	_mat.shader = preload("res://shaders/goat/looking_glass.gdshader")
	var pane := MeshInstance3D.new()
	pane.mesh = QuadMesh.new()
	(pane.mesh as QuadMesh).size = GLASS.size
	pane.material_override = _mat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


func _ready() -> void:
	var root := get_tree().root
	var high := clampi(int(root.size.y * root.scaling_3d_scale * 0.5), 360, 1080)          # as fine as the picture around it
	_view.size = Vector2i(int(high * GLASS.size.x / GLASS.size.y), high)
	_view.msaa_3d = root.msaa_3d                 # the same way of drawing as the game itself, or every material is prepared twice
	_view.positional_shadow_atlas_size = maxi(root.positional_shadow_atlas_size / 2, 1024)
	for q in 4: _view.set_positional_shadow_atlas_quadrant_subdiv(q, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	if World.light:
		var env := World.light.env.duplicate() as Environment
		for p: String in ["ssao_enabled", "ssr_enabled", "glow_enabled", "volumetric_fog_enabled", "adjustment_enabled"]: env.set(p, false)
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		_cam.environment = env
	_cam.current = true
	_mat.set_shader_parameter("view", _view.get_texture())
	_process(0.0)


## An eye in the space of the basin, x along the wall, z into the room.
static func inside(p: Vector3) -> Vector3: return BathParts.BASIN.affine_inverse() * p


## Where on the glass one sees something that stands at this place, both in the space of the basin.
static func on_glass(eye: Vector3, thing: Vector3) -> Vector2:
	var far := eye.z - FRONT
	var share := far / maxf(far + thing.z - FRONT, 0.01)
	return Vector2(lerpf(eye.x, thing.x, share), lerpf(eye.y, thing.y, share))


## How much lower the mirror has to hang so that this place, the paws of a cat, is right above the lower edge of the frame.
static func low_for(eye: Vector3, paws: Vector3) -> float:
	var far := eye.z - FRONT
	var share := far / maxf(far + paws.z - FRONT, 0.01)
	return clampf((GLASS.position.y + SHOWN - eye.y) / share + eye.y - paws.y, 0.0, 0.6)


## The second eye, in the house.
func eye() -> Vector3: return _cam.global_position


func shows(p: Vector3) -> bool: return _cam.is_position_in_frustum(p)


func _process(_dt: float) -> void:
	if World.cam == null: return
	var from := inside(World.cam.global_position)
	var far := maxf(from.z - FRONT, 0.05)
	var at := Vector3(from.x, from.y - low, FRONT - far)
	_cam.global_transform = BathParts.BASIN * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), at)
	var mid := GLASS.get_center() - Vector2(at.x, at.y + low)
	_cam.set_frustum(GLASS.size.y, Vector2(-mid.x, mid.y), far, far + DEEP)
