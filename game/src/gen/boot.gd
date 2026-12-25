extends RefCounted
## Boot steps of the tools. The first step starts to translate all texture shaders on all processor cores, while the house is built. The last one waits until every texture is drawn.
static func steps() -> Array:
	return [
		{"at": 100, "name": "Mixing paint", "run": func() -> void:
			World.main.tree_exited.connect(TexBaker.close)
			World.booted.connect(Kit.empty_pack)
			TexBaker.warm(Mats.textures())},
		{"at": 950, "name": "Letting the paint dry", "run": func() -> void: await TexBaker.finish()},
		{"at": 9999, "name": "Packing for the browser", "run": func() -> void: if WebBake.on: await WebBake.run()},
	]
