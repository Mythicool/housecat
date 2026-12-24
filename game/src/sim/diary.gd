class_name Diary
extends RefCounted
## The page that the cat writes in the evening. write(sim) returns {day, title, lines, points, count, wishes, best}.

const OPEN := ["Dear diary, it is me, the owner of the house.", "Today I was good. Here are the exceptions.", "I have been awake for almost four hours today.", "Nobody thanked me again.", "The human was in my house the whole day."]
const NOTHING := ["Nothing fell today. I must be ill.", "I looked at a mug for a long time. It was enough.", "I was so quiet that I heard the dust."]
const CLOSE := ["Tomorrow I will look at the shelf again.", "The tree still stands. It knows why.", "Now I lie down on the pillow. The human can have the edge.", "Good night. I will be singing at three.", "I regret nothing. I only slept badly, five times."]


static func write(s: Sim) -> Dictionary:
	var m := s.mischief
	var lines: PackedStringArray = [_one(OPEN)]
	if m.count == 0: lines.append(_one(NOTHING))
	else:
		lines.append("%s today. All of them started it." % ("One thing fell to me" if m.count == 1 else "%d things fell to me" % m.count))
		if not m.best.is_empty():
			var what: String = m.best.get("what", "")
			lines.append("My best work%s: \"%s\". %d points." % [" was the " + what if what != "" else "", m.best.words, int(m.best.points)])
		if m.longest >= 3: lines.append("Once I did %d things in one breath. Art." % m.longest)
	var n := s.wishes.today.filter(func(w: Dictionary) -> bool: return w.done).size()
	lines.append(["I wished for five things. I got none. Typical.", "One wish came true. The other four are the fault of the human.", "Two wishes came true. I accept that.", "Three wishes came true. A decent day.", "Four of five wishes. So close to perfect, like me.", "All five wishes. I may have to raise my standards."][mini(n, 5)])
	var worst: StringName = &"hunger"
	for k: StringName in s.needs.value: if s.needs.value[k] > s.needs.value[worst]: worst = k
	if s.needs.value[worst] > 0.6: lines.append({&"hunger": "The bowl was empty for a whole eternity. Twenty minutes.", &"thirst": "I had to drink from my own bowl. Like an animal.", &"sleep": "I only slept fourteen hours. I am a wreck.", &"litter": "I do not want to talk about the litter box.",
		&"coat": "My fur is a scandal.", &"claws": "My claws are too long. The sofa will hear of it.", &"play": "It was boring. The ball does not even try.", &"warmth": "Winter has got in somewhere. I suspect the human."}[worst])
	lines.append(_one(CLOSE))
	return {"day": World.clock.day, "title": m.title(), "rank": Comments.rank(m.today), "lines": lines, "points": m.today, "count": m.count, "wishes": n}


static func _one(list: Array) -> String: return list[randi() % list.size()]
