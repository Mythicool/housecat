class_name WebPack
extends RefCounted
## What the graphics card works out on Windows, finished, for places without compute shaders (World.web: the browser, or --rendering-method gl_compatibility).
## The Windows game writes the pack with `-- --bake_web` (src/gen/web_bake.gd) into build/web_pack/, tools/export_web.sh puts it into the game as res://web_pack/.
## It is made by our own code and is never kept in git. One file for each thing:
##   WebPack.get_var("cat_coat")            a Variant, squeezed
##   WebPack.image("tex_oak_albedo")        a picture (WebP)
##   WebPack.on()                           false: no pack here, everything gets a plain stand-in

const INSIDE := "res://web_pack/"

static var _dir := "?"


static func dir() -> String:
	if _dir == "?":
		_dir = ""
		for d: String in [World.arg("pack"), INSIDE, ProjectSettings.globalize_path("res://").path_join("../build/web_pack/").simplify_path() + "/"]:
			if d != "" and FileAccess.file_exists(d.path_join("pack.txt")):
				_dir = d.trim_suffix("/") + "/"
				break
		if _dir == "": push_warning("WebPack: there is no pack, the picture stays plain. Make one with -- --bake_web")
	return _dir


static func on() -> bool: return dir() != ""


static func has(name: String) -> bool: return on() and (FileAccess.file_exists(_dir + name + ".var") or FileAccess.file_exists(_dir + name + ".webp"))


## The thing or null. Any thread.
static func get_var(name: String) -> Variant:
	if not on(): return null
	var f := FileAccess.open(_dir + name + ".var", FileAccess.READ) if FileAccess.file_exists(_dir + name + ".var") else null
	if f == null: return null
	if f.get_32() == 0x46504347:               # "GCPF": written with open_compressed, by an older bake
		f = FileAccess.open_compressed(_dir + name + ".var", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		return f.get_var()
	f.seek(0)
	var size := f.get_64()
	return bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(size, FileAccess.COMPRESSION_ZSTD))


static func image(name: String) -> Image:
	if not on(): return null
	if not FileAccess.file_exists(_dir + name + ".webp"):
		push_error("WebPack: the picture %s is not in the pack" % name)      # or the walls are white, and nobody knows why
		return null
	var i := Image.new()
	return i if i.load_webp_from_buffer(FileAccess.get_file_as_bytes(_dir + name + ".webp")) == OK else null


static func texture(name: String, mipmaps := true) -> ImageTexture:
	var i := image(name)
	if i == null: return null
	if mipmaps: i.generate_mipmaps()
	return ImageTexture.create_from_image(i)
