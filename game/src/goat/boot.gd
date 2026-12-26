extends RefCounted
## The nonsense: what happens when everything that people say about cats is true. Each folder in here is a part with one owner and a boot.gd of its own, in the usual format
## (see src/core/boot.gd). A part that is missing is simply not there. The plan: docs/plans/G_PLAN.md
##   tricks   names, runs, slow motion, records and dares        toys      things that throw the cat or carry it
##   charms   lost bells and what they do                        secrets   what the house hides
##   hours    the cat that is there when a can opens, three in the morning at any hour
##   visitor  the man in the chimney, in the night of 24 December
##   gadgets  small things that make big trouble: a paper bag, a label, bubble wrap
##   office   the printer copies the cat, the cat takes over the video call
##   social   Robin plays along and loses, and the house remembers
##   replay   the pet cameras: what has happened, once more, on the television and in the diary
##   roll     round things and water: the exercise ball, the lever of the toilet
##   porch    behind the glass door: deep snow, and a cat that comes back as a snowball
##   hunt     field mice in the snow beyond the porch
##   duel     territory contests with the neighbourhood cats
##   visitors people who ring the bell: a plumber, and a guest who is no cat person
##   doors    a cat is a liquid: under the door, one long arm, and Robin as the butler
##   rival    a second cat behind the glass, fat and orange: the duel at the windows, and the choir
##   deed     what a cat has rubbed its cheek on belongs to it, and Robin knows the law
##   ghosts   nobody will believe it: fifteen of something in the walls

const PARTS := ["tricks", "toys", "charms", "secrets", "hours", "social", "gadgets", "visitor", "replay", "office", "roll", "porch", "doors", "visitors", "rival", "ghosts", "deed", "hunt", "duel"]


static func steps() -> Array:
	var list := []
	for p: String in PARTS:
		var f := "res://src/goat/%s/boot.gd" % p
		if ResourceLoader.exists(f): list.append_array((load(f) as GDScript).steps())
	return list
