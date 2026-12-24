class_name Diary
extends RefCounted
## The page that the cat writes in the evening. write(sim) returns {day, title, lines, points, count, wishes, best}.

const OPEN := ["Dear diary, it is me, the owner of the house.", "Today I was good. Here are the exceptions.", "I have been awake for almost four hours today.", "Nobody thanked me again.", "The human was in my house the whole day."]
const NOTHING := ["Nothing fell today. I must be ill.", "I looked at a mug for a long time. It was enough.", "I was so quiet that I heard the dust."]
const CLOSE := ["Tomorrow I will look at the shelf again.", "The tree still stands. It knows why.", "Now I lie down on the pillow. The human can have the edge.", "Good night. I will be singing at three.", "I regret nothing. I only slept badly, five times."]


## The nonsense of the day, see Tricks.today. {n} number, {words} the last tricks of the best run, {room}
const RUNS := [
	["I jumped a little. For the bones.", "There was some movement today. {n} points, if one counts.", "A small thing in the {room}: {words}. I do not talk about it."],
	["In the {room} I did {words}. The furniture has seen worse. No, it has not.", "{words}, in the {room}. {n} points. My mother would be worried.", "I left the floor several times today and came back every time. {n}."],
	["{words}. I did not know either that I can do that. {n} points.", "The {room} is not big enough for me any more. {n} points.", "Somebody should have filmed the {room} today: {words}."],
	["{n} points in one breath, in the {room}. I am not a cat, I am an event.", "There are laws of nature. In the {room} I broke most of them. {n} points.", "{words}. {n} points. I will sleep until spring."],
]
const SLIPS := [
	["The human sat down very suddenly today. There was no chair.", "Robin lay on the floor once. I looked at them. They looked at me. We say nothing.", "The human has slipped. Two legs are simply not enough."],
	["The human sat down very quickly {n} times. Gravity is hard for tall people.", "Robin fell {n} times. I land on my feet. I only mention it.", "{n} times Robin was as small as I am. It suits them."],
	["Robin was on the floor {n} times. Perhaps they live there now.", "{n} falls. I begin to believe that the human does it for me."],
]
const FOUND := ["I have found something that nobody was supposed to find: {words}.", "There is something in this house that I will not write down. Only this: {words}.", "{words}. The human has lived here for years and does not know."]
const RECORDS := ["The {room} has never seen anything like it. A record.", "New best in the {room}. The old me was good. The new me is better.", "I have beaten the best cat of this house in the {room}. It was me."]
const DARED := ["Somebody dared me: \"{words}\". Now it is done, and nobody gave me a fish.", "\"{words}\". They said it cannot be done. Nobody said it, but they thought it."]
const THROWN := ["Today I was thrown {n} times. By things. I have made a list.", "{n} times something threw me through the air. I did not ask it to. I went back every time."]
const WASHED := ["{n} times nothing happened. I was washing my paw the whole time.", "If anybody asks: I was washing."]


static func write(s: Sim) -> Dictionary:
	var m := s.mischief
	var lines: PackedStringArray = [_one(OPEN)]
	var odd := _nonsense()
	if m.count == 0 and odd.is_empty(): lines.append(_one(NOTHING))
	elif m.count == 0: pass
	else:
		lines.append("%s today. All of them started it." % ("One thing fell to me" if m.count == 1 else "%d things fell to me" % m.count))
		if not m.best.is_empty():
			var what: String = m.best.get("what", "")
			lines.append("My best work%s: \"%s\". %d points." % [" was the " + what if what != "" else "", m.best.words, int(m.best.points)])
		if m.longest >= 3: lines.append("Once I did %d things in one breath. Art." % m.longest)
	lines.append_array(odd)
	var n := s.wishes.today.filter(func(w: Dictionary) -> bool: return w.done).size()
	lines.append(["I wished for five things. I got none. Typical.", "One wish came true. The other four are the fault of the human.", "Two wishes came true. I accept that.", "Three wishes came true. A decent day.", "Four of five wishes. So close to perfect, like me.", "All five wishes. I may have to raise my standards."][mini(n, 5)])
	var worst: StringName = &"hunger"
	for k: StringName in s.needs.value: if s.needs.value[k] > s.needs.value[worst]: worst = k
	if s.needs.value[worst] > 0.6: lines.append({&"hunger": "The bowl was empty for a whole eternity. Twenty minutes.", &"thirst": "I had to drink from my own bowl. Like an animal.", &"sleep": "I only slept fourteen hours. I am a wreck.", &"litter": "I do not want to talk about the litter box.",
		&"coat": "My fur is a scandal.", &"claws": "My claws are too long. The sofa will hear of it.", &"play": "It was boring. The ball does not even try.", &"warmth": "Winter has got in somewhere. I suspect the human."}[worst])
	var secret := Council.hint()
	if secret != "": lines.append(secret)
	if VisitorNight.hint() != "": lines.append(VisitorNight.hint())
	lines.append(_one(CLOSE))
	return {"day": World.clock.day, "title": m.title(), "rank": Comments.rank(m.today), "lines": lines, "points": m.today, "count": m.count, "wishes": n}


## At most three sentences, the rarest things first. A quiet day has none.
static func _nonsense() -> PackedStringArray:
	if Tricks.me == null: return []
	var t := Tricks.me.today
	var l: PackedStringArray = []
	var room := Tricks.room_name(StringName(t.room)).to_lower()
	if not t.found.is_empty(): l.append(_one(FOUND).format({"words": t.found[0]}))
	if int(t.best) > 0: l.append(_one(RUNS[Comments.size_of_run(int(t.best))]).format({"n": int(t.best), "room": room, "words": _row(t.words)}))
	if int(t.slips) > 0: l.append(_one(SLIPS[0 if int(t.slips) == 1 else (1 if int(t.slips) < 5 else 2)]).format({"n": int(t.slips)}))
	if not t.dares.is_empty(): l.append(_one(DARED).format({"words": t.dares[-1]}))
	if not t.broken.is_empty(): l.append(_one(RECORDS).format({"room": Tricks.room_name(StringName(t.broken[-1])).to_lower()}))
	if int(t.innocent) >= 2: l.append(_one(WASHED).format({"n": int(t.innocent)}))
	if int(t.thrown) >= 3: l.append(_one(THROWN).format({"n": int(t.thrown)}))
	return l.slice(0, 3)


## "a backflip, a wall kick and a splat", as one says it
static func _row(words: Array) -> String:
	var w := words.slice(-3).map(func(x: String) -> String: return x.to_lower())
	return String(w[0]) if w.size() == 1 else ", ".join(w.slice(0, -1)) + " and " + str(w[-1]) if not w.is_empty() else "something"


static func _one(list: Array) -> String: return list[randi() % list.size()]
