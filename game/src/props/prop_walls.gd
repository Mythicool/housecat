class_name PropWalls
extends RefCounted
## The walls of glass and ceramic things as profiles [radius, height] in metres: "out" goes from the middle of the bottom up to the rim, "in" goes from the middle of the inner bottom to the rim.
## The looks and the shards are made from the same numbers, so a broken mug is the mug that stood there.
## keep: a part that stays whole when it breaks (stem of a wine glass, lid of a jar): a closed profile. handle: points of a tube.

static func of(kind: StringName, o: Dictionary) -> Dictionary:
	var v: Variant = o.get("size", null)
	match kind:
		&"glass": return {"out": [[0, 0], [0.030, 0], [0.032, 0.002], [0.0365, 0.118]], "in": [[0, 0.009], [0.0305, 0.010], [0.0350, 0.1185]], "mat": "glass", "raw": "glass"}
		&"wine_glass": return {"out": [[0, 0.086], [0.012, 0.090], [0.036, 0.118], [0.041, 0.150], [0.034, 0.205]], "in": [[0, 0.092], [0.035, 0.119], [0.040, 0.150], [0.033, 0.205]], "mat": "glass", "raw": "glass",
			"keep": [[0, 0], [0.034, 0], [0.034, 0.002], [0.006, 0.006], [0.0036, 0.020], [0.0036, 0.080], [0.006, 0.087], [0, 0.088]]}
		&"mug": return {"out": [[0, 0], [0.034, 0], [0.040, 0.006], [0.041, 0.088], [0.0385, 0.091]], "in": [[0, 0.008], [0.035, 0.010], [0.036, 0.088]], "mat": "glazed_ceramic", "raw": "terracotta",
			"handle": [Vector3(0.038, 0.074, 0), Vector3(0.062, 0.076, 0), Vector3(0.070, 0.050, 0), Vector3(0.060, 0.026, 0), Vector3(0.038, 0.020, 0)]}
		&"bowl":
			var r: float = v if v is float else 0.08
			# A flat key dish has a level well under the loose change.
			var centre: float = o.get("flat_well", 0.009)
			var foot: float = o.get("flat_well", 0.011)
			# On the key dish, keep the four 17 mm coins clear of the slope.
			var well := r * (0.51 if o.has("flat_well") else 0.42)
			return {"out": [[0, 0], [r * 0.45, 0], [r * 0.47, 0.006], [r * 0.93, r * 0.40], [r, r * 0.62]], "in": [[0, centre], [well, foot], [r * 0.89, r * 0.42], [r - 0.004, r * 0.625]], "mat": "glazed_ceramic", "raw": "terracotta"}
		&"plate":
			var r: float = (v if v is float else 0.2) * 0.5
			return {"out": [[0, 0], [r * 0.58, 0], [r, 0.014]], "in": [[0, 0.005], [r * 0.60, 0.005], [r, 0.0165]], "mat": "porcelain", "raw": "terracotta"}
		&"vase":
			var s: float = v if v is float else 1.0
			return _by(s, {"out": [[0, 0], [0.030, 0], [0.048, 0.030], [0.050, 0.070], [0.030, 0.125], [0.021, 0.150], [0.026, 0.168]], "in": [[0, 0.008], [0.044, 0.032], [0.045, 0.070], [0.026, 0.125], [0.018, 0.150], [0.023, 0.168]],
				"mat": "glazed_ceramic", "raw": "terracotta"})
		&"jar":
			var s: float = v if v is float else 1.0
			return _by(s, {"out": [[0, 0], [0.046, 0], [0.048, 0.005], [0.048, 0.110], [0.040, 0.124], [0.040, 0.132]], "in": [[0, 0.004], [0.0445, 0.006], [0.0455, 0.110], [0.0375, 0.124], [0.0375, 0.132]], "mat": "glass", "raw": "glass",
				"keep": [[0, 0.132], [0.044, 0.132], [0.045, 0.134], [0.045, 0.150], [0.042, 0.153], [0, 0.153]], "keep_mat": "birch"})
		&"cotton_jar": return {"out": [[0, 0], [0.044, 0], [0.045, 0.004], [0.045, 0.090]], "in": [[0, 0.004], [0.042, 0.006], [0.042, 0.090]], "mat": "glass", "raw": "glass", "keep": [[0, 0.090], [0.046, 0.090], [0.046, 0.100], [0, 0.112]], "keep_mat": "chrome"}
		&"toothbrush_cup", &"pen_cup": return {"out": [[0, 0], [0.034, 0], [0.036, 0.004], [0.037, 0.095]], "in": [[0, 0.006], [0.032, 0.008], [0.033, 0.095]], "mat": "glazed_ceramic", "raw": "terracotta"}
		&"bottle": return {"out": [[0, 0], [0.036, 0], [0.038, 0.004], [0.038, 0.170], [0.030, 0.205], [0.014, 0.240], [0.013, 0.290]], "in": [[0, 0.006], [0.034, 0.008], [0.035, 0.170], [0.027, 0.203], [0.011, 0.240], [0.010, 0.290]], "mat": "gloss", "raw": "glass",
			"keep": [[0, 0.286], [0.016, 0.286], [0.016, 0.305], [0, 0.305]]}
		&"perfume": return {"out": [[0, 0], [0.024, 0], [0.026, 0.003], [0.026, 0.050], [0.010, 0.056], [0.008, 0.064]], "in": [[0, 0.006], [0.020, 0.008], [0.021, 0.047], [0.006, 0.054], [0.005, 0.064]], "mat": "glass", "raw": "glass",
			"keep": [[0, 0.060], [0.012, 0.060], [0.012, 0.085], [0, 0.085]], "keep_mat": "brass"}
		&"snow_globe":
			var out := [[0.022, 0.0255]]
			var inside := [[0.020, 0.0268]]
			for i in range(1, 11):
				var a := lerpf(-0.91, PI * 0.5, i / 10.0)
				out.append([0.036 * cos(a), 0.054 + 0.036 * sin(a)])
				inside.append([0.0342 * cos(a), 0.054 + 0.0342 * sin(a)])
			return {"out": out, "in": inside, "mat": "glass", "raw": "glass", "keep": [[0, 0], [0.036, 0], [0.038, 0.004], [0.030, 0.024], [0, 0.024]], "keep_mat": "walnut"}
		&"bauble":
			var r: float = v if v is float else 0.032
			var out := []
			var inside := []
			for i in 11:
				var a := lerpf(-PI * 0.5, PI * 0.42, i / 10.0)
				out.append([r * cos(a), r + r * sin(a)])
				inside.append([(r - 0.0012) * cos(a), r + (r - 0.0012) * sin(a)])
			return {"out": out, "in": inside, "mat": "glass" if o.get("clear", false) else "gloss", "raw": "glass" if o.get("clear", false) else "chrome"}
		&"egg":
			var out := []
			var inside := []
			for i in 11:
				var a := lerpf(-PI * 0.5, PI * 0.5, i / 10.0)
				out.append([0.0215 * cos(a) * (1.0 - 0.10 * sin(a)), 0.028 + 0.028 * sin(a)])
				inside.append([0.0203 * cos(a) * (1.0 - 0.10 * sin(a)), 0.028 + 0.0268 * sin(a)])
			return {"out": out, "in": inside, "mat": "plastic", "raw": "plaster"}
		&"figure":       # hollow porcelain: an egg shape of its size
			var out := []
			var inside := []
			for i in 11:
				var a := lerpf(-PI * 0.5, PI * 0.5, i / 10.0)
				out.append([0.026 * cos(a), 0.040 + 0.040 * sin(a)])
				inside.append([0.0225 * cos(a), 0.040 + 0.0365 * sin(a)])
			var clear := str(o.get("title", "")).contains("glass")
			return {"out": out, "in": inside, "mat": "glass" if clear else "porcelain", "raw": "glass" if clear else "plaster"}
		&"plant_pot":
			var s: float = v if v is float else 0.05
			return {"out": [[0, 0], [s * 0.72, 0], [s * 0.95, s * 1.5], [s * 1.05, s * 1.5], [s * 1.05, s * 1.8], [s * 0.95, s * 1.8]], "in": [[0, s * 0.12], [s * 0.62, s * 0.14], [s * 0.86, s * 1.5], [s * 0.93, s * 1.8]], "mat": "glazed_ceramic", "raw": "terracotta"}
		&"picture_frame": return {"pane": Vector2(0.10, 0.13), "mat": "glass", "raw": "glass"}
	return {}


static func _by(s: float, w: Dictionary) -> Dictionary:
	for key: String in ["out", "in", "keep"]:
		if w.has(key): w[key] = (w[key] as Array).map(func(p: Array) -> Array: return [p[0] * s, p[1] * s])
	return w


## The closed profile for Kit.lathe.
static func profile(w: Dictionary) -> Array:
	var list: Array = (w.out as Array).duplicate()
	var back: Array = (w["in"] as Array).duplicate()
	back.reverse()
	list.append_array(back)
	return list
