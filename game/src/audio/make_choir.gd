class_name MakeChoir
extends RefCounted
## One sung note of a cat at A4 (440 Hz): the mouth opens, holds the note as well as a cat can, and closes. Choir (src/goat/rival) plays it higher and lower, so that it can carry a tune.

const VOWELS := [["m", "a", "a", "o"], ["m", "e", "a", "u"], ["u", "o", "a", "o"], ["m", "i", "e", "o"]]


static func note(s: Score, of: String) -> void:
	var long := s.near(1.85 if of == "long" else 0.95, 0.05)
	s.take(long + 0.12, {"room": 0.14})
	var v: Array = VOWELS[s.turn % VOWELS.size()]
	MakeMeow.throat(s, 0.0, long, 0.0, 440.0, [
		[0, 0.86, 0, v[0], 0.4, 0.4, 0, 0.8, 0.2], [0.06, 0.96, 0.6, v[0], 0.5, 0.3, 0.1, 0.6, 0.1], [0.16, 1.01, 0.95, v[1], 0.8, 0.25, 0.12, 0, 0],
		[0.45, 1.0, 1.0, v[2], 0.9, 0.22, 0.18, 0, 0], [0.70, 0.995, 0.95, v[2], 0.85, 0.25, 0.22, 0, 0], [0.88, 0.96, 0.55, v[3], 0.6, 0.35, 0.15, 0, 0], [1, 0.84, 0, "u", 0.3, 0.5, 0, 0, 0]], {"vib_hz": s.near(5.6, 0.1)})
