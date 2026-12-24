class_name BedroomLife
extends Node3D
## The lights respond to the house clock, while manual switches keep control in manual mode.

var _wait := 0.0


static func start(room: Node3D) -> void:
	var life := BedroomLife.new()
	life.name = "BedsideHours"
	room.add_child(life)
	life._hours()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		_hours()


func _hours() -> void:
	if World.light == null or World.clock == null or not World.light.automatic:
		return
	var hour: float = World.clock.hour
	World.light.switch(&"bed_left", (hour >= 6.5 and hour < 7.4) or (hour >= 19.0 and hour < 22.8))
	World.light.switch(&"bed_right", (hour >= 6.7 and hour < 7.5) or (hour >= 20.4 and hour < 23.1) or World.human != null and World.human.get(&"bed_lamp") == true)
