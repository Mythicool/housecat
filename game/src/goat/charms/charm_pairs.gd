class_name CharmPairs
extends RefCounted
## Two charms on one collar make one new thing. The list says what it is called and with which numbers the two parts work.

const LIST := {}

var charms: Charms


func _init(of: Charms) -> void:
	charms = of


static func key(ids: Array) -> String:
	var l := ids.map(func(i: Variant) -> String: return str(i))
	l.sort()
	return "+".join(l)


static func all_pairs(ids: Array) -> Array:
	var l := []
	for a in ids.size(): for b in range(a + 1, ids.size()): l.append([ids[a], ids[b]])
	return l


func title(ids: Array) -> String:
	var row: Dictionary = LIST.get(key(ids), {})
	return row.get("title", "%s and %s" % [charms.all[ids[0]].title, charms.all[ids[1]].title])


func use(ids: Array) -> bool:
	return charms.all[ids[0]].use() or charms.all[ids[1]].use()


func tick(_dt: float) -> void: pass
func end(_why: StringName) -> void: pass
