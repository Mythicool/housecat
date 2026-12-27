extends RefCounted
## Every sound of the Under. How it is made stands in make_hall.gd, make_above.gd, make_machines.gd and make_things.gd.
## Row: [maker, function, word, takes, dB at one metre, how much the pitch changes from time to time]. Speech is -20 at one metre, a soft paw -38. Twenty metres take 20 dB away.
## A maker that is called "press" is made of notes, see trio.gd.

const ROWS := {
	# the air: loops at the ears and in the cracks
	&"air": ["hall", "air", "low", 1, -47.0, 0.0],
	&"draft": ["hall", "air", "draft", 1, -27.0, 0.0],
	# wood that settles, dust that runs. They come from everywhere
	&"settle": ["hall", "wood", "settle", 6, -20.0, 0.10],
	&"groan": ["hall", "wood", "groan", 4, -19.0, 0.08],
	&"trickle": ["hall", "dust", "trickle", 6, -27.0, 0.12],
	&"ting": ["hall", "dust", "ting", 5, -27.0, 0.10],
	&"coins": ["hall", "dust", "coins", 4, -25.0, 0.08],
	# the house, through the boards of the sky
	&"far_radio": ["above", "radio", "", 4, -13.0, 0.02],
	&"far_pipe": ["above", "house", "pipe", 3, -13.0, 0.10],
	&"far_chair": ["above", "house", "chair", 4, -11.0, 0.10],
	&"far_fridge": ["above", "house", "fridge", 2, -13.0, 0.04],
	&"far_door": ["above", "house", "door", 3, -9.0, 0.08],
	&"far_dishes": ["above", "house", "dishes", 3, -13.0, 0.08],
	&"far_marble": ["above", "house", "marble", 3, -11.0, 0.10],
	# the great metronome
	&"tick": ["machines", "clock", "tick", 4, -13.0, 0.012],
	&"tock": ["machines", "clock", "tock", 4, -13.5, 0.012],
	&"clockwork": ["machines", "clock", "work", 1, -30.0, 0.0],
	# the scale
	&"pan": ["machines", "brass", "pan", 4, -13.0, 0.04],
	&"pan_gong": ["machines", "brass", "gong", 2, -10.0, 0.03],
	&"chain": ["machines", "brass", "chain", 5, -21.0, 0.08],
	# the records
	&"crackle": ["machines", "record", "crackle", 1, -27.0, 0.0],
	&"rumble": ["machines", "record", "rumble", 1, -24.0, 0.0],
	&"scratch": ["machines", "record", "scratch", 5, -13.0, 0.06],
	&"groove": ["press", "", "", 1, -20.0, 0.0],
	&"groove_back": ["press", "", "", 1, -20.0, 0.0],
	# the organ, the bridge, the bellows
	&"chiff": ["machines", "pipe", "chiff", 4, -22.0, 0.05],
	&"breath": ["machines", "pipe", "breath", 1, -28.0, 0.0],
	&"peg": ["machines", "small", "peg", 6, -22.0, 0.06],
	&"bellows": ["machines", "small", "bellows", 2, -14.0, 0.04],
	# giant things that fall: slow, deep, with a tail
	&"fall_wood": ["things", "fall", "wood", 3, -12.0, 0.07],
	&"fall_metal": ["things", "fall", "metal", 3, -12.0, 0.07],
	&"fall_china": ["things", "fall", "china", 3, -12.0, 0.07],
	&"fall_soft": ["things", "fall", "soft", 3, -14.0, 0.07],
	# who lives here
	&"hop": ["things", "wool", "hop", 6, -33.0, 0.12],
	&"pff": ["things", "wool", "pff", 4, -24.0, 0.10],
	&"snore": ["things", "wool", "snore", 4, -30.0, 0.03],
	# the forty keys and what they call
	&"key_0": ["things", "key", "0", 1, -15.0, 0.0], &"key_1": ["things", "key", "2", 1, -15.0, 0.0], &"key_2": ["things", "key", "4", 1, -15.0, 0.0], &"key_3": ["things", "key", "5", 1, -15.0, 0.0],
	&"key_4": ["things", "key", "7", 1, -15.0, 0.0], &"key_5": ["things", "key", "9", 1, -15.0, 0.0], &"key_6": ["things", "key", "11", 1, -15.0, 0.0], &"key_7": ["things", "key", "12", 1, -15.0, 0.0],
	&"clash": ["things", "clash", "", 5, -19.0, 0.08],
	&"plug": ["things", "vacuum", "plug", 1, -9.0, 0.0],
	&"click": ["things", "vacuum", "click", 2, -8.0, 0.0],
	&"howl": ["things", "vacuum", "howl", 1, -10.0, 0.0],
	&"squeal": ["things", "vacuum", "squeal", 1, -14.0, 0.0],
	&"plop": ["things", "vacuum", "plop", 2, -9.0, 0.05],
	&"rattle": ["things", "vacuum", "rattle", 4, -14.0, 0.10],
}
