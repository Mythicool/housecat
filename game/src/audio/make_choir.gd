class_name MakeChoir
extends RefCounted
## One sung note of a cat at A4 (440 Hz): the mouth opens, holds the note as well as a cat can, and closes. Choir (src/goat/rival) plays it higher and lower, so that it can carry a tune.

const VOWELS := [["m", "i", "a", "o"], ["m", "e", "a", "u"], ["u", "e", "a", "o"], ["m", "i", "a", "u"]]


static func note(s: Score, of: String) -> void:
	var long := s.near(1.35 if of == "long" else 0.62, 0.05)
	s.take(long + 0.12, {"room": 0.14})
	var v: Array = VOWELS[s.turn % VOWELS.size()]
	var hold := 0.62 if of == "long" else 0.5
	MakeMeow.throat(s, 0.0, long, 0.0, 440.0, [
		[0, 0.82, 0, v[0], 0.4, 0.4, 0, 0.9, 0.3], [0.05, 0.92, 0.6, v[0], 0.5, 0.3, 0.12, 0.7, 0.2], [0.16, 1.03, 0.9, v[1], 0.75, 0.25, 0.10, 0.1, 0],
		[0.32, 1.01, 1.0, v[2], 0.9, 0.24, 0.20, 0, 0], [hold, 1.0, 0.95, v[2], 0.85, 0.26, 0.26, 0, 0], [0.84, 0.95, 0.55, v[3], 0.6, 0.35, 0.15, 0, 0], [1, 0.80, 0, "u", 0.3, 0.5, 0, 0, 0]], {"vib_hz": s.near(5.8, 0.1)})
