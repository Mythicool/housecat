class_name Plan
extends RefCounted
## The floor plan as numbers. Every module may read it. Only the house module changes it.
## Metres. +x is east, +z is south (the sun side), the floor is y = 0. Inner walls stand on these lines, outer walls stand outside of them.

const CEIL := 2.6
const OUTER := 0.30              ## thickness of outer walls
const INNER := 0.12              ## thickness of inner walls
const BOUNDS := Rect2(-6.6, -5.0, 13.2, 10.0)

## Rect2(x, z, width, depth)
const ROOMS := {
	&"kitchen": Rect2(-6.6, -5.0, 5.0, 4.0),
	&"utility": Rect2(-1.6, -5.0, 2.0, 2.6),
	&"bath": Rect2(0.4, -5.0, 2.5, 2.6),
	&"office": Rect2(2.9, -5.0, 3.7, 4.0),
	&"hall": Rect2(-1.6, -2.4, 4.5, 1.4),
	&"entry": Rect2(0.4, -1.0, 2.0, 6.0),      # one space with the hall, no wall between them
	&"living": Rect2(-6.6, -1.0, 7.0, 6.0),
	&"bedroom": Rect2(2.4, -1.0, 4.2, 6.0),
}

## run "x": the wall follows the x axis and stands at z = at. run "z": it follows the z axis and stands at x = at.
const WALLS := [
	{"run": "x", "at": -5.0, "from": -6.6, "to": 6.6, "outer": true},
	{"run": "x", "at": 5.0, "from": -6.6, "to": 6.6, "outer": true},
	{"run": "z", "at": -6.6, "from": -5.0, "to": 5.0, "outer": true},
	{"run": "z", "at": 6.6, "from": -5.0, "to": 5.0, "outer": true},
	{"run": "x", "at": -2.4, "from": -1.6, "to": 2.9, "outer": false},
	{"run": "x", "at": -1.0, "from": -6.6, "to": 0.4, "outer": false},
	{"run": "x", "at": -1.0, "from": 2.4, "to": 6.6, "outer": false},
	{"run": "z", "at": -1.6, "from": -5.0, "to": -1.0, "outer": false},
	{"run": "z", "at": 0.4, "from": -5.0, "to": -2.4, "outer": false},
	{"run": "z", "at": 0.4, "from": -1.0, "to": 5.0, "outer": false},
	{"run": "z", "at": 2.9, "from": -5.0, "to": -1.0, "outer": false},
	{"run": "z", "at": 2.4, "from": -1.0, "to": 5.0, "outer": false},
]

## Holes in the walls. kind: arch (no door), door, front, slider (glass door), window. from/to along the wall, sill/head are heights.
## hinge: which end carries the hinges (from or to). into: the room the door leaf swings into. ajar: how far it stands open, in degrees.
const OPENINGS := {
	&"kitchen_living": {"kind": "arch", "run": "x", "at": -1.0, "from": -5.0, "to": -2.2, "sill": 0.0, "head": 2.3},
	&"kitchen_hall": {"kind": "arch", "run": "z", "at": -1.6, "from": -2.15, "to": -1.25, "sill": 0.0, "head": 2.1},
	&"living_entry": {"kind": "arch", "run": "z", "at": 0.4, "from": 1.0, "to": 2.8, "sill": 0.0, "head": 2.3},
	&"kitchen_utility": {"kind": "door", "run": "z", "at": -1.6, "from": -4.3, "to": -3.45, "sill": 0.0, "head": 2.05, "hinge": "from", "into": &"utility", "ajar": 78.0},
	&"utility_hall": {"kind": "door", "run": "x", "at": -2.4, "from": -1.1, "to": -0.25, "sill": 0.0, "head": 2.05, "hinge": "to", "into": &"utility", "ajar": 24.0},
	&"hall_bath": {"kind": "door", "run": "x", "at": -2.4, "from": 1.3, "to": 2.15, "sill": 0.0, "head": 2.05, "hinge": "to", "into": &"bath", "ajar": 35.0},
	&"hall_office": {"kind": "door", "run": "z", "at": 2.9, "from": -2.15, "to": -1.3, "sill": 0.0, "head": 2.05, "hinge": "to", "into": &"office", "ajar": 62.0},
	&"entry_bedroom": {"kind": "door", "run": "z", "at": 2.4, "from": 0.2, "to": 1.05, "sill": 0.0, "head": 2.05, "hinge": "from", "into": &"bedroom", "ajar": 48.0},
	&"front": {"kind": "front", "run": "x", "at": 5.0, "from": 0.9, "to": 1.9, "sill": 0.0, "head": 2.1, "hinge": "from", "into": &"entry", "ajar": 0.0},
	&"porch": {"kind": "slider", "run": "x", "at": 5.0, "from": -5.6, "to": -3.2, "sill": 0.0, "head": 2.25},
	&"living_south": {"kind": "window", "run": "x", "at": 5.0, "from": -2.6, "to": -0.6, "sill": 0.45, "head": 2.2},
	&"living_west": {"kind": "window", "run": "z", "at": -6.6, "from": 0.1, "to": 1.6, "sill": 0.75, "head": 2.2},
	&"kitchen_north": {"kind": "window", "run": "x", "at": -5.0, "from": -4.9, "to": -3.5, "sill": 1.12, "head": 2.15},
	&"kitchen_west": {"kind": "window", "run": "z", "at": -6.6, "from": -3.4, "to": -2.2, "sill": 0.95, "head": 2.15},
	&"bath_north": {"kind": "window", "run": "x", "at": -5.0, "from": 1.3, "to": 2.0, "sill": 1.35, "head": 2.1},
	&"office_east": {"kind": "window", "run": "z", "at": 6.6, "from": -3.7, "to": -2.1, "sill": 0.8, "head": 2.2},
	&"bedroom_east": {"kind": "window", "run": "z", "at": 6.6, "from": 1.2, "to": 3.0, "sill": 0.6, "head": 2.2},
	&"bedroom_south": {"kind": "window", "run": "x", "at": 5.0, "from": 3.8, "to": 5.4, "sill": 0.6, "head": 2.2},
}

## Places where the human stands, sits or lies. Furniture code registers them: Plan.station("desk", Transform3D(...), "sit"). -Z of the transform is where they face.
## poses: stand, sit, lie. Names: bed, desk, stove, sink, fridge, coffee, counter, table, sofa, armchair, tv, front_door, wardrobe, shower, toilet, basin, washer, litter, bowl, bookcase, tree, window
static var stations := {}


static func station(name: StringName, at: Transform3D, pose: StringName = &"stand") -> void:
	stations[name] = {"at": at, "pose": pose}


static func room_at(p: Vector3) -> StringName:
	for r: StringName in ROOMS:
		if (ROOMS[r] as Rect2).has_point(Vector2(p.x, p.z)): return r
	return &"outside"


static func center(room: StringName) -> Vector3:
	var c := (ROOMS[room] as Rect2).get_center()
	return Vector3(c.x, 0.0, c.y)
