class_name Belongings
extends RefCounted
## The land register of the house as data: every piece of furniture that a cat can rub its cheek on, where it stands, and which places of Robin (Plan.stations) belong to it.
## The names stay the same in every life, so they can be saved. What moves has a name of its own kind: chair, robot, robin, toy:<title>, person:<who>, and thing:<kind>@<place where it belongs>.
## A radiator is radiator:<room>.
##   find(body, point) -> the name of what is there, &"" = nobody can own that (walls)      title(id)   of_station(station)   anchor(id) -> what the mark hangs on

const ROBIN := &"robin"
const CHAIR := &"chair"
## The five great pieces. Who owns them all, owns the house (staff.gd)
const BIG: Array[StringName] = [&"chair", &"sofa", &"bed", &"fridge", &"coffee_table"]
## id: [title on the sticker, from, to, stations]. A point that lies in two of them belongs to the smaller one
const ROWS := {
	&"sofa": ["the sofa", Vector3(-2.31, 0.0, 2.00), Vector3(-0.09, 0.90, 3.00), [&"sofa", &"sofa_left", &"sofa_right", &"sofa_nap"]],
	&"armchair": ["the armchair", Vector3(-5.30, 0.0, 1.55), Vector3(-4.05, 0.95, 2.76), [&"armchair"]],
	&"lamp": ["the reading lamp", Vector3(-4.67, 0.0, 1.35), Vector3(-4.37, 1.45, 1.65), []],
	&"coffee_table": ["the coffee table", Vector3(-1.86, 0.0, 0.85), Vector3(-0.62, 0.44, 1.55), []],
	&"tv": ["the television", Vector3(-1.93, 0.0, -0.77), Vector3(-0.17, 1.32, -0.28), [&"tv"]],
	&"records": ["the record player", Vector3(-0.10, 0.0, -0.38), Vector3(0.40, 1.15, 0.73), [&"records"]],
	&"piano": ["the piano", Vector3(-6.62, 0.0, -0.96), Vector3(-5.06, 1.24, -0.32), [&"piano"]],
	&"window_seat": ["the window seat", Vector3(-2.68, 0.0, 4.20), Vector3(-0.52, 0.45, 5.05), [&"window"]],
	&"cat_tree": ["the cat tree", Vector3(-6.52, 0.0, 1.72), Vector3(-5.96, 1.50, 2.30), []],
	&"fireplace": ["the fireplace", Vector3(-6.62, 0.0, 2.33), Vector3(-5.72, 2.62, 3.90), [&"fireplace"]],
	&"bookcase": ["the bookcase", Vector3(-6.62, 0.0, 3.90), Vector3(-6.26, 2.45, 4.98), [&"bookcase"]],
	&"plant": ["the big plant", Vector3(-3.13, 0.0, 4.45), Vector3(-2.71, 0.60, 4.87), []],
	&"toy_basket": ["the toy basket", Vector3(-2.79, 0.0, 2.67), Vector3(-2.41, 0.19, 3.05), []],
	&"fir": ["the Christmas tree", Vector3(-0.66, 0.0, 3.60), Vector3(-0.06, 2.30, 4.20), [&"tree"]],
	&"chest": ["the chest", Vector3(-1.09, 0.0, -1.40), Vector3(-0.35, 0.56, -1.05), []],
	&"console": ["the hall table", Vector3(0.45, 0.0, 3.20), Vector3(0.80, 1.80, 4.40), [&"console"]],
	&"bench": ["the shoe bench", Vector3(1.97, 0.0, 1.51), Vector3(2.36, 0.53, 2.69), []],
	&"coats": ["the coats", Vector3(1.88, 0.25, 1.47), Vector3(2.36, 1.97, 2.73), [&"coats"]],
	&"umbrellas": ["the umbrella stand", Vector3(2.03, 0.0, 3.07), Vector3(2.33, 0.45, 3.37), []],
	&"fridge": ["the refrigerator", Vector3(-2.38, 0.0, -3.36), Vector3(-1.66, 1.83, -2.60), [&"fridge"]],
	&"stove": ["the stove", Vector3(-6.62, 0.0, -4.33), Vector3(-5.96, 0.98, -3.69), [&"stove"]],
	&"counter": ["the kitchen counter", Vector3(-6.62, 0.0, -5.02), Vector3(-1.63, 0.94, -4.36), [&"counter", &"coffee", &"treats"]],
	&"corner": ["the kitchen counter", Vector3(-6.62, 0.0, -5.02), Vector3(-5.97, 0.94, -3.49), [&"counter"]],
	&"dishwasher": ["the dishwasher", Vector3(-5.30, 0.0, -5.02), Vector3(-4.69, 0.90, -4.36), []],
	&"sink": ["the sink", Vector3(-4.69, 0.0, -5.02), Vector3(-3.71, 1.27, -4.36), [&"sink"]],
	&"coffee_machine": ["the coffee machine", Vector3(-3.01, 0.90, -4.94), Vector3(-2.70, 1.27, -4.59), [&"coffee"]],
	&"toaster": ["the toaster", Vector3(-2.49, 0.90, -4.68), Vector3(-2.16, 1.11, -4.47), []],
	&"bread_bin": ["the bread bin", Vector3(-2.11, 0.90, -4.98), Vector3(-1.70, 1.13, -4.69), []],
	&"kettle": ["the kettle", Vector3(-6.55, 0.94, -4.28), Vector3(-6.30, 1.21, -4.03), []],
	&"shelf": ["the kitchen shelf", Vector3(-6.58, 0.0, -1.41), Vector3(-5.70, 1.82, -1.03), []],
	&"table": ["the kitchen table", Vector3(-6.29, 0.0, -3.29), Vector3(-5.31, 0.76, -2.31), [&"table", &"table_guest"]],
	&"dinner_chair": ["Robin's chair", Vector3(-5.98, 0.0, -2.33), Vector3(-5.46, 0.89, -1.79), [&"table"]],
	&"guest_chair": ["the other chair", Vector3(-5.28, 0.0, -3.00), Vector3(-4.69, 0.89, -2.44), [&"table_guest"]],
	&"bar_stool": ["the bar stool", Vector3(-4.42, 0.0, -1.91), Vector3(-3.92, 0.75, -1.41), [&"bar"]],
	&"bar_stool_2": ["the other bar stool", Vector3(-4.96, 0.0, -1.83), Vector3(-4.52, 0.75, -1.39), []],
	&"bar": ["the bar", Vector3(-4.99, 0.0, -1.38), Vector3(-3.85, 1.08, -0.82), [&"bar"]],
	&"trash": ["the kitchen bin", Vector3(-2.00, 0.0, -2.57), Vector3(-1.67, 0.65, -2.23), [&"trash"]],
	&"washer": ["the washing machine", Vector3(-0.95, 0.0, -5.05), Vector3(-0.30, 0.86, -4.45), [&"washer"]],
	&"dryer": ["the dryer", Vector3(-0.29, 0.0, -5.05), Vector3(0.35, 0.86, -4.45), []],
	&"ironing": ["the ironing board", Vector3(-1.49, 0.08, -3.32), Vector3(-1.38, 1.25, -2.94), []],
	&"sack": ["the big sack", Vector3(-1.47, 0.0, -4.96), Vector3(-1.13, 0.46, -4.67), []],
	&"dock": ["the robot's garage", Vector3(0.02, 0.0, -3.07), Vector3(0.36, 0.25, -2.70), []],
	&"bucket": ["the bucket", Vector3(0.04, 0.0, -3.39), Vector3(0.32, 0.27, -3.12), []],
	&"tub": ["the bath tub", Vector3(0.51, 0.0, -4.93), Vector3(1.21, 0.66, -3.29), [&"shower"]],
	&"laundry": ["the laundry basket", Vector3(0.54, 0.0, -3.01), Vector3(1.00, 0.60, -2.57), []],
	&"toilet": ["the toilet", Vector3(2.18, 0.0, -3.81), Vector3(2.82, 0.85, -3.37), [&"toilet"]],
	&"basin": ["the wash basin", Vector3(2.30, 0.0, -4.82), Vector3(2.82, 1.00, -4.04), [&"basin"]],
	&"bath_stool": ["the little stool", Vector3(1.54, 0.0, -4.81), Vector3(1.90, 0.35, -4.45), []],
	&"bed": ["the bed", Vector3(3.64, 0.0, -1.02), Vector3(5.64, 1.08, 1.34), [&"bed", &"bed_edge"]],
	&"bedside": ["the bedside table", Vector3(3.15, 0.0, -0.76), Vector3(3.64, 0.77, -0.29), []],
	&"bedside_2": ["the other bedside table", Vector3(5.74, 0.0, -0.74), Vector3(6.25, 0.73, -0.25), []],
	&"wardrobe": ["the wardrobe", Vector3(2.42, 0.0, 1.67), Vector3(3.40, 2.49, 3.43), [&"wardrobe"]],
	&"dresser": ["the chest of drawers", Vector3(2.58, 0.0, 4.32), Vector3(3.69, 1.78, 4.97), [&"dresser"]],
	&"bedroom_chair": ["the bedroom chair", Vector3(5.64, 0.0, 3.73), Vector3(6.24, 0.96, 4.33), []],
	&"basket": ["the basket", Vector3(5.87, 0.0, 2.94), Vector3(6.29, 0.46, 3.36), []],
	&"desk": ["the desk", Vector3(4.07, 0.0, -4.97), Vector3(5.73, 1.38, -4.15), [&"desk"]],
	&"bookshelf": ["the bookshelf", Vector3(2.99, 0.0, -4.76), Vector3(3.36, 1.92, -3.50), [&"bookshelf"]],
	&"printer": ["the printer", Vector3(3.08, 0.0, -3.35), Vector3(3.70, 1.13, -2.63), [&"printer"]],
	&"paper_basket": ["the waste paper basket", Vector3(3.73, 0.0, -3.63), Vector3(4.03, 0.31, -3.33), []],
	&"guitar": ["the guitar", Vector3(4.03, 0.0, -1.57), Vector3(4.41, 1.07, -1.41), []],
	&"old_box": ["the old box", Vector3(6.00, 0.0, -1.62), Vector3(6.52, 0.37, -1.10), []],
}
const NEAR := 0.15               ## metres: so far a thing may lie from its old place and is still the same one

static var _of := {}             ## station -> ids


static func of_station(station: StringName) -> Array:
	if _of.is_empty():
		_of[&"desk"] = [CHAIR]
		for id: StringName in ROWS: for s: StringName in ROWS[id][3]: (_of.get_or_add(s, []) as Array).append(id)
	return _of.get(station, [])


static func title(id: StringName) -> String:
	if ROWS.has(id): return ROWS[id][0]
	match id:
		CHAIR: return "the office chair"
		ROBIN: return "the human"
		&"robot": return "the robot"
	var s := String(id)
	var words := s.get_slice(":", 1).get_slice("@", 0).replace("_", " ")
	if s.begins_with("radiator:"): return "the radiator"
	if s.begins_with("person:"): return {"pat": "the plumber", "alex": "the guest"}.get(words, "the visitor")
	return "the " + words.trim_prefix("the ")


static func find(body: Object, at: Vector3) -> StringName:
	var n := body as Node
	if n == null: return &""
	if n is Prop: return _thing(n as Prop) if not (n as Prop).is_broken else &""
	for up in 3:                                 # a solid shape is a child of the person, the seat a child of the chair
		if n is Human: return ROBIN if n == World.human else StringName("person:%s" % n.get("who") if "who" in n else "person:visitor")
		if n is SwivelChair: return CHAIR
		if n is ToyBody: return StringName("toy:" + (n as ToyBody).title)
		if n is RobotVac: return &"robot"
		if n.name.begins_with("Warm_"): return StringName("radiator:" + n.name.trim_prefix("Warm_"))
		n = n.get_parent()
		if n == null: break
	return at_place(at)


## The smallest piece of furniture around a point.
static func at_place(at: Vector3) -> StringName:
	var found: StringName = &""
	var least := INF
	for id: StringName in ROWS:
		var a: Vector3 = ROWS[id][1]
		var b: Vector3 = ROWS[id][2]
		if at.x < a.x or at.x > b.x or at.z < a.z or at.z > b.z or at.y < a.y or at.y > b.y: continue
		var size := (b.x - a.x) * (b.y - a.y) * (b.z - a.z)
		if size >= least: continue
		least = size
		found = id
	return found


static func _thing(p: Prop) -> StringName:
	var h := p.home.origin
	return StringName("thing:%s@%.2f,%.2f,%.2f" % [p.kind, h.x, h.y, h.z])


static func _prop(id: String) -> Prop:
	var kind := StringName(id.get_slice(":", 1).get_slice("@", 0))
	var q := id.get_slice("@", 1).split_floats(",")
	if q.size() != 3: return null
	var best: Prop = null
	var least := NEAR
	for p in Props.all:
		if not is_instance_valid(p) or p.kind != kind or p.is_broken: continue
		var far := p.home.origin.distance_to(Vector3(q[0], q[1], q[2]))
		if far < least:
			least = far
			best = p
	return best


## A saved name, as it is called in this life. &"" = that thing does not exist any more.
static func known(saved: String) -> StringName:
	if saved.begins_with("thing:"):
		var p := _prop(saved)
		return _thing(p) if p else &""
	if ROWS.has(StringName(saved)) or saved in ["chair", "robot", "robin"] or saved.begins_with("toy:") or saved.begins_with("radiator:"): return StringName(saved)
	return &""


## What a mark moves with. null = it stands still, or it is not there now.
static func anchor(id: StringName) -> Node3D:
	match id:
		CHAIR: return SwivelChair.now if is_instance_valid(SwivelChair.now) else null
		ROBIN: return World.human
		&"robot": return RobotVac.now if is_instance_valid(RobotVac.now) else null
	var s := String(id)
	if s.begins_with("thing:"): return _prop(s)
	if s.begins_with("toy:"): for t: Node in World.stage.find_children("*", "ToyBody", true, false): if (t as ToyBody).title == s.substr(4): return t
	return null


static func moves(id: StringName) -> bool: return not ROWS.has(id) and not id.begins_with("radiator:")


## The middle of a piece of furniture, a little above its lower half.
static func middle(id: StringName) -> Vector3:
	if ROWS.has(id):
		var a: Vector3 = ROWS[id][1]
		var b: Vector3 = ROWS[id][2]
		return Vector3((a.x + b.x) * 0.5, minf(b.y, 0.9) * 0.7, (a.z + b.z) * 0.5)
	var on := anchor(id)
	return on.global_position + Vector3.UP * 0.3 if on else Vector3.INF
