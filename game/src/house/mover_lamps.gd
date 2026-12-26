class_name MoverLamps
extends Node
## A lamp draws all its shadows again as soon as something moves in its light, and a cat never stands still: eleven lamps cost 4800 draws in every picture.
## So the cat and the human are on layers of their own. Only the strongest lamps around them (KEEP) throw their shadow.
## Every other lamp has a twin without shadows that lights only this one mover, and rays dim the twin when furniture stands in between.
## A lamp that gives a mover up must not have it in its shadows any more either: they are only drawn again when something else moves, and until then the shape of the mover would stay on the wall.
## A lamp that is weak beside the light of the room, or that cannot see the mover at all, never throws its shadow: nobody would see it, but all things around the lamp would be drawn again.
## Use: MoverLamps.add(root of the looks, World.LAYER_CAT, height of the middle)

const KEEP := [1, 1, 2, 3]       ## by quality
const WEAK := 0.02               ## a lamp with less than this share of the strongest one is not worth a twin
const FAINT := 0.06              ## a shadow is only worth it when the lamp gives this share of the light at the place of the mover
const SHARED := 1.5              ## a lamp that already draws its shadows for somebody else costs nothing more, so it is taken before one that is a little stronger
const HOLD := 0.6                ## seconds that a lamp counts as clear after the last ray got through

var on := true
var movers: Array[Dictionary] = []         ## {root, bit, mid, own: ids of lamps with shadow, twins: id -> {light, clear}, next}
var _age := 0.0


static func add(root: Node3D, bit: int, mid: float) -> void:
	var me := World.light.get_node_or_null("MoverLamps") as MoverLamps if World.light else null
	if me == null: return
	me.movers.append({"root": root, "bit": bit, "mid": mid, "own": {}, "twins": {}, "next": 0, "sight": {}, "bright": 0.0, "wait": 0.0, "since": 0.0})
	me._layers()


func _ready() -> void:
	name = "MoverLamps"
	process_priority = 95


func _layers() -> void:
	for m: Dictionary in movers:
		if not is_instance_valid(m.root): continue
		for g: Node in (m.root as Node).find_children("*", "VisualInstance3D", true, false):
			if not g is Light3D: RoomShadows.to_layer(g, m.bit)
		if m.root is VisualInstance3D: RoomShadows.to_layer(m.root, m.bit)


func _process(delta: float) -> void:
	_age += delta
	if _age > 2.0:               # hair, cups in the hand and other late pieces
		_age = 0.0
		_layers()
	for i in range(movers.size() - 1, -1, -1):
		if not is_instance_valid(movers[i].root):
			_forget(i)
			continue
		var m := movers[i]
		m.since += delta
		if (Engine.get_process_frames() + i) % 2: continue       # cat and human take turns, that saves 0.6 ms in every picture
		_choose(m, m.since)
		m.since = 0.0


func _choose(m: Dictionary, delta: float) -> void:
	var at: Vector3 = (m.root as Node3D).global_position + Vector3.UP * m.mid
	m.wait -= delta
	if m.wait <= 0.0:            # it adds up a whole room, twice a second is enough
		m.wait = 0.5
		m.bright = maxf(World.light.bounce.brightness(at, Vector3.DOWN), 0.0)
	var list := []
	var best := 0.0
	for id: StringName in World.light.lamps:
		var l: Dictionary = World.light.lamps[id]
		var light: Light3D = l.light
		if not light.visible:
			m.sight.erase(id)
			if m.twins.has(id): m.twins[id].light.visible = false
			continue
		var power := 0.0
		if light is OmniLight3D:
			var d := light.global_position.distance_to(at)
			var edge := maxf(1.0 - pow(d / l.reach, 4.0), 0.0)
			power = light.light_energy * edge * edge / maxf(d * d, 0.04)
		if power > 0.0 and (list.size() == m.next or list.size() == m.next + 1 or not m.sight.has(id)): _peer(m, id, at, light.global_position)
		else: m.sight[id] = m.sight.get(id, 0.0) - delta
		best = maxf(best, power)
		var worth: bool = power > FAINT * m.bright * (0.7 if m.own.has(id) else 1.0) and m.sight[id] > 0.0 or not on
		var liked := 1.35 if m.own.has(id) else 1.0               # the present choice wins a draw
		if movers.any(func(o: Dictionary) -> bool: return not is_same(o, m) and o.own.has(id)): liked *= SHARED
		list.append([power * liked if worth else 0.0, id, power])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var keep: int = KEEP[clampi(int(Cfg.v("video/quality")), 0, 3)] if on else list.size()
	m.own.clear()
	for i in list.size():
		var id: StringName = list[i][1]
		var power: float = list[i][2]
		var light: Light3D = World.light.lamps[id].light
		var own: bool = (i < keep and list[i][0] > 0.0) or not light is OmniLight3D and not on
		if own: m.own[id] = true
		var bit: int = m.bit
		var any := own or movers.any(func(o: Dictionary) -> bool: return o.bit == bit and o.own.has(id))          # two on one layer (the cat and a mouse in the garden) would take the lamp from each other in every picture
		var mask: int = light.light_cull_mask | bit if any else light.light_cull_mask & ~bit
		if mask != light.light_cull_mask: light.light_cull_mask = mask
		mask = light.shadow_caster_mask | bit if any else light.shadow_caster_mask & ~bit
		if mask != light.shadow_caster_mask: light.shadow_caster_mask = mask
		_twin(m, id, light as OmniLight3D, not any and power > best * WEAK, delta)
	m.next = (m.next + 2) % maxi(list.size(), 1)


## Can the lamp see any part of the mover? Five rays, two lamps every second picture: all of them have their turn before HOLD is over.
func _peer(m: Dictionary, id: StringName, at: Vector3, lamp: Vector3) -> void:
	var space := get_viewport().world_3d.direct_space_state
	var aside := (lamp - at).cross(Vector3.UP).normalized() * 0.2
	for off: Vector3 in [Vector3.ZERO, Vector3.UP * m.mid * 0.8, Vector3.DOWN * m.mid * 0.7, aside, -aside]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(lamp, at + off, World.L_WORLD | World.L_FURNITURE))
		if hit.is_empty() or (hit.position as Vector3).distance_to(lamp) < 0.4:           # the shade of the lamp itself does not count
			m.sight[id] = HOLD
			return
	m.sight[id] = minf(m.sight.get(id, 0.0), 0.0)


func _twin(m: Dictionary, id: StringName, light: OmniLight3D, yes: bool, delta: float) -> void:
	var t: Dictionary = m.twins.get(id, {})
	if not yes:
		if not t.is_empty(): t.light.visible = false
		return
	if t.is_empty():
		var o := OmniLight3D.new()
		o.shadow_enabled = false
		o.omni_attenuation = light.omni_attenuation
		o.omni_range = light.omni_range
		o.light_specular = light.light_specular
		o.light_volumetric_fog_energy = 0.0
		o.light_cull_mask = m.bit
		add_child(o)
		t = {"light": o, "clear": 1.0}
		m.twins[id] = t
	var o: OmniLight3D = t.light
	o.global_position = light.global_position
	o.light_color = light.light_color
	var want := 1.0 if m.sight[id] > 0.0 else 0.0
	t.clear = move_toward(t.clear, want, delta * 3.0) if o.visible else want
	o.light_energy = light.light_energy * t.clear
	o.visible = t.clear > 0.01


func _forget(i: int) -> void:
	for id: StringName in movers[i].twins: movers[i].twins[id].light.queue_free()
	movers.remove_at(i)
