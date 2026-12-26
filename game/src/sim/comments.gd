class_name Comments
extends RefCounted
## What the paper stickers say about mischief: dry, short, never mean. Mischief asks with pick(). A comment does not come back on the same day.
## Pools: "broke:mug" (kind and thing) before the situation ("+eyes") before the kind ("broke"). % is the name of the thing.

const LINES := {
	# --- things that break
	"broke": ["gravity still works", "it had a good life", "now there are more of them", "floor: 1, %: 0", "it was the middle of the table", "the % jumped", "some assembly required", "sounded expensive", "a lesson in physics",
		"it is flat now", "nobody liked that %", "you barely looked at it", "the % knew the risks", "abstract art", "minimalism", "one less thing to dust"],
	"broke:mug": ["CRASH. favourite mug", "coffee tastes better from the floor", "world's best owner. was", "Mondays", "it had a chip anyway", "Robin has two hands and eleven mugs"],
	"broke:glass": ["the glass was half empty", "the glass was half full", "crisp", "it is water's fault", "now it is called shards"],
	"broke:wine_glass": ["cheers", "a dry white", "notes of oak and floor", "it needed to breathe"],
	"broke:plate": ["dinner is served. everywhere", "a Greek wedding", "one plate less to wash", "you are welcome"],
	"broke:bowl": ["it rolled a little. nice", "bowled over"],
	"broke:vase": ["grandma's vase. was", "the flowers wanted to lie down", "it was ugly. you did what others only thought", "flowers belong on the ground"],
	"broke:plant_pot": ["the plant started it", "nature is healing", "you freed it", "soil: also a kind of carpet"],
	"broke:egg": ["breakfast has landed", "it came first", "over easy", "the chicken will never know"],
	"broke:snow_globe": ["snow. indoors", "the tiny village has a problem", "first flood in the history of the snowman"],
	"broke:figure": ["it stared at you first", "it was always so fragile about everything", "porcelain has no reflexes"],
	"broke:picture_frame": ["not a good picture of you anyway", "the frame job", "Aunt Vera finally looks down"],
	"broke:bauble": ["they come in packs of twelve", "it looked like a toy. it was a toy", "pop", "eleven left"],
	"broke:perfume": ["the house smells of Paris", "you smell of Paris", "eau de floor"],
	"broke:jar": ["contents may have settled", "shelf life: over"],
	"vet_escape": ["the box goes home empty", "you were never here. all morning", "one cat: 1, one doctor: 0"],
	"wet_escape": ["clean AND free", "you take the water with you", "the towel never had a chance"],
	# --- things that fall
	"fell": ["it was in your way", "the edge was right there", "now it is a floor %", "tested. it falls", "it wanted to see the carpet", "sorted by height", "the % is fine. sadly", "you moved it to a safer place", "plop", "again?",
		"room for a cat", "Newton would be proud", "the % slipped. on a paw", "it needed exercise", "down is also a direction"],
	"fell:book": ["speed reading", "you prefer the film", "a page-turner", "a light read. not that light"],
	"fell:phone": ["hang up", "screen time is over", "Robin has one missed cat", "it can ring down there"],
	"fell:glasses": ["Robin did not see that coming", "nobody saw anything now"],
	"fell:remote": ["you control the channel", "nothing on anyway", "the batteries went for a walk"],
	"fell:keys": ["Robin stays home today", "found them. lost them"],
	"fell:alarm_clock": ["time flies", "five more minutes", "you have ended Monday"],
	"fell:camera": ["a moving picture", "smile"],
	"fell:headphones": ["sound of impact: excellent", "drop the bass"],
	"fell:carving": ["knock on wood", "it was a tree once. it knows how to fall", "carved by hand. moved by paw"],
	"fell:apple": ["Newton again", "an apple a day. on the floor"],
	"fell:candle": ["lights out", "safety first"],
	"fell:toothbrush": ["Robin does not need to know", "five-second rule"],
	"fell:tree_star": ["a star has fallen. make a wish", "the star of the show"],
	"fell:record": ["a hit", "it dropped. the single"],
	"fell:cushion": ["it was no use up there", "a soft crime"],
	"fell:soap": ["clean floor", "it slipped. for once that is true"],
	"fell:laptop": ["the cloud will know", "offline"],
	# --- spills
	"spilled": ["it is wet now", "a small lake", "the floor was thirsty", "spread the joy", "modern plumbing", "it looks bigger outside of the glass", "do not cry over it"],
	"spilled:milk": ["no use crying", "finally in a bowl your size", "milk: 1, floor: 0"],
	"spilled:coffee": ["Robin is awake now anyway", "ground coffee", "the floor will not sleep tonight"],
	"spilled:tea": ["tea time", "very British"],
	"spilled:flour": ["it is snowing", "paw prints: evidence", "you could bake. you will not"],
	"spilled:soil": ["a garden. indoors", "worms not included", "outdoors has come to you"],
	"spilled:corn flakes": ["breakfast for everyone", "crunchy carpet"],
	"spilled:cereal": ["breakfast for everyone", "crunchy carpet"],
	"spilled:wine": ["red goes with everything", "a full-bodied floor"],
	# --- special things
	"drank": ["that was not your glass", "cat backwash. delicious", "you tested it. it is wet", "Robin will never know. the hair will tell", "yours tastes the same. but still"],
	"chicken": ["dinner for one", "it was cooked for you. nobody said it", "a whole bird. you left the bones, out of politeness", "chased, eaten, innocent", "you have dinner now. Robin has soup", "it was almost your size", "a bird, finally", "this will be told for generations", "it was going to be eaten anyway"],
	"order": ["free delivery", "Robin pays. Robin always pays", "customers who bought this also bought: more", "one paw, one click", "it arrives on Tuesday", "forty kilos of tuna. a reasonable number", "one click. one paw", "Robin will wonder about the invoice", "thank you for your purchase"],
	"opened": ["doors are a suggestion", "burglar with whiskers", "you only wanted to look", "it was not locked. only heavy", "handles are for people"],
	"scratched": ["art", "it had no texture before", "the sofa called you names", "you improved it", "it was too smooth", "signed: the cat", "there is a post for that. boring"],
	"paper": ["it goes on and on", "wheee", "one sheet at a time. or not"],
	"paper_all": ["two hundred sheets under the sea", "a red carpet. in white", "now it is easier to reach"],
	"tap_on": ["running water, like in the wild", "the brook in the bathroom", "bills are for people"],
	"flood": ["Atlantis", "the kitchen has a pool now", "high tide", "Robin will need a boat"],
	"tree_shake": ["something lives in the tree. you", "timber? not yet", "the birds have left"],
	"tree_down": ["TIMBER", "Christmas is lying down", "the tree fell. you were nowhere", "it was leaning. for weeks. ask anyone"],
	"curtain_claws": ["a ladder made of cloth", "nice view from here", "fringe is in fashion"],
	"curtain_ring": ["ping", "one of many", "still hanging. more or less"],
	"curtain_down": ["let there be light", "curtain call", "the show is over", "you are a ghost now"],
	"piano": ["Opus 1 in cat minor", "Chopin had only two paws", "jazz", "the neighbours love you", "it is not wrong. it is free"],
	"typing": ["jjjjjjjjjjj;;;", "a strong opening line", "you are helping", "better than the first draft"],
	"letter_sent": ["Best regards, mmmmmmmkkk", "SENT. the boss will understand", "you have quit Robin's job"],
	"tv_on": ["finally something with birds", "you pay the licence in fur"],
	"tv_paw": ["the bird is behind the glass. again", "interactive television"],
	"record_on": ["music for falling mugs", "good taste. good claws"],
	"scratch": ["DJ Whiskers", "wicka wicka", "it is a remix now"],
	"record_hangs": ["and again. and again. and again. and", "this is the best part. this is the best part"],
	"hairball": ["a gift. from inside", "you made this yourself", "not on the tiles. never on the tiles"],
	"accident": ["the litter box was far away. emotionally", "the shoe had it coming", "nobody discuss this"],
	# --- the nonsense
	"toaster": ["breakfast is airborne", "you are done on both sides", "ding", "the setting was: cat", "crumbs in high places"],
	"chair": ["one more round", "a meeting got out of hand", "it has five wheels and no brakes", "the room is spinning. or you", "office hours"],
	"sled": ["cardboard has no brakes", "the captain goes down with the box", "winter sports", "nobody checked the box", "express delivery"],
	"tablecloth": ["ta-daa", "the plates did not know this trick", "a magician never repeats it. you will", "table: clean", "it works on television"],
	"static": ["zap", "your fur is now an appliance", "do not touch the cat", "carpet power", "shocking. sorry"],
	"council": ["the motion was carried", "seven cats, one opinion", "all in favour of tuna", "the minutes are secret", "you did not see them. they saw you"],
	# --- a run of tricks, by its size
	"run:0": ["the floor was not impressed", "a warm-up", "that counts. barely", "nobody planned that", "small, but on purpose", "you have seen birds do more"],
	"run:1": ["cats do not do that", "physics looked away", "that was not a plan. it was a style", "the sofa wants to talk about it", "you meant to do that", "again. nobody filmed it"],
	"run:2": ["a vet would like a word", "the carpet stands up and claps", "bones are optional", "gravity has filed a complaint", "the neighbours heard a cartoon", "you have eight and a half lives left"],
	"run:3": ["there is no name for this animal", "the laws of nature have left the house", "somewhere a goat is crying", "the house needs a moment", "science will deny this", "you landed. the legend did not"],
	"innocent": ["Nothing happened."],
	# --- situations
	"+eyes": ["you looked Robin in the eye", "eye contact was made", "without blinking", "a statement", "you both knew it would happen", "who blinks, sweeps", "power move"],
	"+slow": ["slowly. on purpose", "one centimetre at a time", "nobody can prove intent", "patience is a skill", "the long goodbye"],
	"+guest": ["in front of the guest", "company has seen it", "now two people know", "Robin smiles. Robin does not smile", "the guest will tell everybody", "best behaviour, almost"],
	"+seen": ["there was a witness", "Robin saw that", "in front of everyone", "act surprised", "look at the plant. blame the plant"],
	"+zoom": ["you cannot steer at this speed", "collateral", "it was in the racing line", "too fast to feel sorry", "brakes: theoretical"],
	"+chain": ["and another one", "while you are at it", "you are on a roll", "it is a series now", "domino", "do not stop now"],
	"+many": ["a small avalanche", "everything must go", "spring cleaning. in December", "the shelf is free now"],
	"+night": ["3 a.m. is a time like any other", "the neighbours are up too now", "who needs sleep. not you", "it was too quiet"],
	"+alone": ["no witnesses", "it was like that when they came home", "the wind. it was the wind", "nobody was here. least of all you"],
	"+high": ["it had time to think on the way down", "long way down", "it flew. for a moment"],
}
const TITLES := [
	[0, "Angel"], [20, "Suspiciously quiet"], [80, "Small gray cloud"], [200, "Bit of a rascal"], [400, "Known to the police"], [700, "Problem with paws"], [1100, "Insurance case"],
	[1600, "Force of nature"], [2300, "The reason for the meeting"], [4000, "Legend"], [6500, "Not in any animal book"], [11000, "The end of physics"],
]

static var _used := {}


static func new_day() -> void: _used.clear()


static func count() -> int:
	var n := 0
	for k: String in LINES: n += (LINES[k] as Array).size()
	return n


static func title(points: int) -> String:
	var t := "Angel"
	for row: Array in TITLES:
		if points >= int(row[0]): t = row[1]
	return t


## 0..11: which title that is.
static func rank(points: int) -> int:
	var n := 0
	for i in TITLES.size():
		if points >= int(TITLES[i][0]): n = i
	return n


## 0 a small run of tricks .. 3 a great one.
static func size_of_run(points: int) -> int: return 0 if points < 150 else (1 if points < 400 else (2 if points < 1000 else 3))


## kind: of Bus.mischief. thing: what it happened to ("mug"). tags: what was special ("eyes", "slow", "zoom" ...), the first one is the most special.
static func pick(kind: String, thing := "", tags: Array = [], thing_words := "") -> String:
	var pools: Array[String] = []
	var special: Array[String] = []
	for t: String in tags: if LINES.has("+" + t): special.append("+" + t)
	if thing != "" and LINES.has(kind + ":" + thing) and randf() < 0.8: pools.append(kind + ":" + thing)
	if not special.is_empty():
		if randf() < 0.55: pools.push_front(special[0])
		else: pools.append(special[0])
	pools.append(kind)
	pools.append_array(special)
	pools.append("fell")
	for p in pools:
		var free: Array = (LINES.get(p, []) as Array).filter(func(l: String) -> bool: return not _used.has(l) and (thing_words != "" or not l.contains("%")))
		if free.is_empty(): continue
		var line: String = free[randi() % free.size()]
		_used[line] = true
		return line.replace("%", thing_words)
	return "that too"
