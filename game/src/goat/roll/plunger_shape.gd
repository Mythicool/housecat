extends RefCounted
## Looks of the plunger: a red rubber bell with a fold in it, and a wooden stick that has seen things.

static func build(k: Kit, kind: StringName, _o: Dictionary) -> bool:
	if kind != &"plunger": return false
	var rubber := Mats.plain(Color(0.42, 0.055, 0.035), 0.42)
	k.lathe([[0.052, 0.004], [0.060, 0.0], [0.066, 0.004], [0.068, 0.014], [0.064, 0.030], [0.052, 0.050], [0.050, 0.056], [0.052, 0.062], [0.046, 0.076], [0.030, 0.088], [0.020, 0.094], [0.018, 0.118], [0.0, 0.119]], Kit.HERE, rubber, 0.002, 40)
	k.lathe([[0.0, 0.080], [0.026, 0.078], [0.044, 0.060], [0.054, 0.034], [0.056, 0.012], [0.052, 0.004]], Kit.HERE, rubber, 0.001, 40)          # inside
	k.lathe([[0.0, 0.10], [0.0105, 0.10], [0.0115, 0.28], [0.0108, 0.42], [0.0125, 0.445], [0.0100, 0.457], [0.0, 0.460]], Kit.HERE, Mats.of("birch"), 0.002, 20)
	return true
