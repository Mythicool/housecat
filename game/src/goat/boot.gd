extends RefCounted
## The nonsense: what happens when everything that people say about cats is true. Each folder in here is a part with one owner and a boot.gd of its own, in the usual format
## (see src/core/boot.gd). A part that is missing is simply not there. The plan: docs/plans/G_PLAN.md
##   tricks   names, runs, slow motion, records and dares        toys      things that throw the cat or carry it
##   charms   lost bells and what they do                        secrets   what the house hides
##   hours    the cat that is there when a can opens, three in the morning at any hour
##   gadgets  small things that make big trouble: a paper bag, a label, bubble wrap
##   social   Robin plays along and loses, and the house remembers

const PARTS := ["tricks", "toys", "charms", "secrets", "hours", "social", "gadgets"]


static func steps() -> Array:
	var list := []
	for p: String in PARTS:
		var f := "res://src/goat/%s/boot.gd" % p
		if ResourceLoader.exists(f): list.append_array((load(f) as GDScript).steps())
	return list
