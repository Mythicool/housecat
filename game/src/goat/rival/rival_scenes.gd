class_name RivalScenes
extends RefCounted
## What Robin does about the other cat: runs after it from window to window, always one window late, while nobody watches the table. And what Robin says about the singing.
## On the screen only words in capitals can be read, the rest is "blah" (MindWords.heard).

const SEES := [["There is a CAT at the window!", &"surprised"], ["Who is THAT? HEY!", &"surprised"], ["Oh NO. Not THAT one again.", &"sigh"]]
const SHOO := [["SHOO! Go HOME!", &"scold"], ["This window is TAKEN! SHOO!", &"scold"], ["HEY! Off my FLOWERS!", &"scold"]]
const LATE := [["WHERE did it go?", &"surprised"], ["It was HERE. I SAW it.", &"surprised"], ["GONE. How is it so FAST?", &"surprised"]]
const THERE := [["There! The OTHER window!", &"surprised"], ["It is going ROUND the HOUSE!", &"surprised"]]
const PROUD := [["It is WASHING. It LOOKS at me and it is WASHING.", &"surprised"], ["It does not CARE. Look at it. It does NOT care.", &"sigh"]]
const DONE := [["And STAY out. ... GOOD cat. Not you. YOU.", &"laugh"], ["We showed THEM.", &"laugh"], ["My DINNER.", &"surprised"], ["I am OUT of breath. Because of a CAT.", &"sigh"]]


const PLEASE := [["PLEASE. The NEIGHBOURS.", &"sigh"], ["The whole STREET is awake. PLEASE.", &"sigh"], ["Is that ... a CAROL?", &"surprised"]]
const AGAIN := [["It is getting LOUDER.", &"sigh"], ["We will have to MOVE.", &"sigh"], ["They will write us a LETTER.", &"sigh"], ["The high one is FLAT.", &"surprised"]]
const THANKS := [["THANK you. THANK you.", &"sigh"], ["And now NOBODY sings. EVER again.", &"scold"], ["... it was a little bit BEAUTIFUL.", &"laugh"]]


static func add_all() -> void:
	HumanMind.add_scene(&"rival_shoo", shoo)
	HumanMind.add_scene(&"choir_please", please)


static func one(s: MindScene, list: Array, wait_for := true) -> void:
	if s.over: return
	var line: Array = list[randi() % list.size()]
	var long := s.human.say(line[0], line[1])
	if wait_for: await s.wait(long + 0.15)


static func shoo(s: MindScene) -> void:
	var d := s.about as WindowDuel
	s.most = 70.0
	s.mood(&"oh")
	# The body moves through the garden while its parent stays at the origin.
	s.look(d.maple.c.body)
	s.tell(&"notice")
	one(s, SEES, false)
	if not await s.empty_hands() or s.over: return
	if is_instance_valid(d): s.look(d.maple.c.body) # Putting something down borrowed the gaze.
	for i in 4:
		if s.over or not is_instance_valid(d) or not d.is_on() or d.phase in [WindowDuel.LEAVES, WindowDuel.TRUCE]: break
		var w := d.maple.window
		var before := RivalWay.before(w, -0.42, 0.0)
		if not await s.near(before, 0.75, &"chase"): break
		if s.over: return
		var glass := RivalWay.glass(w)
		await s.face(glass)
		if s.over: return
		s.look(glass)
		if d.maple.window == w and d.maple.doing == WindowCat.SITS and d.phase in [WindowDuel.WAITS, WindowDuel.CONTEST]:
			s.play(&"clap")
			one(s, SHOO, false)
			await s.wait(0.55)
			if s.over: return
			var runs := d.shooed()
			if runs: s.tell(&"shoo")
			elif d.phase == WindowDuel.WAITS: d.maple.c.act(&"groom")
			await s.wait(1.4)
			if s.over: return
			s.human.stop_play()
			if not runs: await one(s, PROUD)
			if d.phase == WindowDuel.CONTEST or not runs: await s.until(func() -> bool: return not is_instance_valid(d) or d.maple.window != w or not d.is_on(), 14.0)
		else:
			await one(s, LATE)
			if s.over: return
			if d.is_on(): await one(s, THERE)
	if s.over: return
	s.look(World.cat)
	await one(s, DONE)


## The pillow is round the head, both hands press it to the ears, and so Robin walks through the house.
static func please(s: MindScene) -> void:
	var c := s.about as Choir
	# Robin must wait through the slowest song and its last reply.
	s.most = 120.0
	if not await s.empty_hands() or s.over: return
	var hat := EarPillow.new()
	hat.put_on(s)
	s.mood(&"sad")
	s.look(World.cat)
	s.tell(&"notice")
	await s.near(RivalWay.before(c.window, -0.5, 0.0), 0.9)
	if s.over: return
	await s.face(RivalWay.glass(c.window))
	s.look(World.cat)
	await one(s, PLEASE)
	while not s.over and is_instance_valid(c) and c.is_on():
		await s.wait(randf_range(6.0, 9.0))
		if s.over: return
		if c.is_on() and c.stage == Choir.SINGS: await one(s, AGAIN)
	if s.over: return
	hat.take_off()
	await s.wait(0.5)
	await one(s, THANKS)
