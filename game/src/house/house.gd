class_name House
extends Node3D
## The empty house. World.house. Rooms get their furniture from other files, which add their nodes here.

var doors := {}                  ## name of the opening -> Door
var garden: Garden
var shadows: RoomShadows          ## one shadow mesh for each room, and which rooms sun and moon reach
var view: VisibleRooms            ## which rooms are drawn. Loose things join their room with view.attach(room, node)


func build_shell() -> void:
	name = "House"
	Shell.new().build(self)
	for n: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[n]
		match o.kind:
			"door", "front":
				var d := Door.make(n, o)
				doors[n] = d
				add_child(d)
			"window": Openings.window(self, n, o)
			"slider": Openings.slider(self, n, o)
	Openings.finish_panes(self)


func build_fixtures() -> void:
	Fixtures.radiators(self)
	Fixtures.plates(self)
	Fixtures.ceiling_lamps(self)


func build_garden() -> void:
	garden = Garden.new()
	add_child(garden)
	preload("res://src/house/furniture/winter_eaves.gd").build(garden)
