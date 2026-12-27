extends Node
## The voice of the hall: one line at a time, shown as the words of people are shown in this game. Words in capitals are what the cat understands, the rest is blah.
## Part "sound" listens to spoke and gives it its three notes.

signal spoke(words: String, mood: StringName)

const RESTS := 2.5                             ## seconds between two calm lines. An offended voice waits for nobody
const LOOKS := {&"calm": &"calm", &"annoyed": &"happy", &"offended": &"angry"}          ## the colours of the subtitle in Hud.say
const MOUTH := Vector3(-39.5, 7.0, -16.5)      ## the loudspeaker over the glass of the control room

var _rest := 0.0


func _physics_process(dt: float) -> void: _rest -= dt


func say(words: String, mood: StringName) -> void:
	if _rest > 0.0 and mood != &"offended": return
	_rest = RESTS
	Bus.human_said.emit(words, LOOKS.get(mood, &"calm"), MOUTH)
	spoke.emit(words, mood)


func sleep() -> void: _rest = 0.0
