extends Page
## Lettering on the shaded side of the living room. The marks use the same pen,
## wax grain and animated stroke length as the rest of the house's handwriting.

const CREAM := Color("#fff1d2")
const VERMILION := Color("#ed4c18")

## The big H dips below the other letters. The last stroke curls like Smokey's tail.
const LETTERS := [
	"111,76 103,114 96,156 91,193 91,220|185,81 175,119 169,160 166,207|96,155 131,149 169,146",
	"227,133 209,140 198,159 197,182 207,195 226,191 238,174 241,151 236,137 227,133",
	"271,135 263,162 266,184 277,192 294,180 303,158 308,136 304,169 309,187",
	"365,135 355,128 340,132 336,145 345,155 359,164 360,179 349,191 334,191 327,185",
	"386,163 408,159 425,150 429,136 418,128 400,136 388,156 386,175 394,190 412,191 430,182",
	"492,132 480,128 464,134 451,155 453,178 465,189 482,186 492,178",
	"554,130 541,126 522,138 511,162 513,178 526,181 543,166 554,129 552,165 560,179",
	"605,99 594,126 584,159 583,187 590,201|579,124 600,122 620,120",
]


## Several pen strokes of different thicknesses share a single animated Ink mesh.
class Brush extends Ink:
	var _strokes := Pen.Shape.new()

	func _init(tint: Color) -> void:
		super("", 1.0, tint, Ink.CRAYON)

	func stroke(path: String, radius: float) -> void:
		var part := Pen._make(path, 11, radius, 0.38, 0.0)
		_strokes.points.append_array(part.points)
		_strokes.uv.append_array(Transform2D(0.0, Vector2(_strokes.way, 0.0)) * part.uv)
		_strokes.way += part.way

	func finish(bounds: Vector2) -> void:
		var colors := PackedColorArray()
		colors.resize(_strokes.points.size())
		colors.fill(Color.WHITE)
		written = Pen.Written.new()
		written.size = bounds
		written.length = _strokes.way
		written.mesh = Pen._mesh(_strokes.points, _strokes.uv, colors)
		_strokes = null
		_fit()


func _init(root: Control) -> void:
	super(Vector2(800, 1080))
	# Keep the sheet transform for the existing pointer hit tests, hide only the paper.
	sheet.material = null
	sheet.self_modulate = Color.TRANSPARENT
	sheet.pivot_offset = Vector2(0, 540)
	_fit_title(root)
	root.resized.connect(_fit_title.bind(root))
	var logo := Brush.new(CREAM)
	logo.stroke(LETTERS[0], 8.2)
	for i in range(1, LETTERS.size()): logo.stroke(LETTERS[i], 6.6)
	logo.stroke("192,250 237,230 306,218 372,221 449,232 536,246 583,244 617,229 630,206 627,190 615,183", 2.3)
	logo.stroke("224,235 284,221 352,219 449,232 536,246 583,244 617,229 630,206 627,190 615,183", 5.2)
	logo.stroke("455,233 531,246 587,242 616,228 630,204 626,190 614,182", 8.0)
	logo.stroke("603,231 622,214 624,199 614,186", 2.0)
	logo.finish(Vector2(650, 260))
	logo.scale = Vector2.ONE * (1080.0 / 941.0)
	sheet.add_child(logo)
	logo.write_in(1.35, 0.12)
	foot = text(" ", Vector2(99, 944), 54.0, CREAM, 585.0, Ink.PEN)
	foot.rotation_degrees = -4.4
	foot.outlined(Color(0.09, 0.035, 0.01, 0.40), 1.65)


func _fit_title(root: Control) -> void:
	# A narrower view keeps the long names away from the mug.
	var width := minf(root.size.x / 1920.0, 1.0)
	sheet.scale = Vector2(width, lerpf(width, 1.0, 0.6))
	queue_redraw()


func _draw() -> void:
	# Feather the shadow into the existing veil, fading out before the mug.
	var w := 862.0 * sheet.scale.x
	var shade := Color(0.064, 0.028, 0.014, 0.60)
	var mid := Color(shade, 0.42)
	var clear := Color(shade, 0.0)
	var x := w * 0.54
	draw_polygon([Vector2(0, -50), Vector2(x, -50), Vector2(x, 1080), Vector2(0, 1080)], [shade, mid, mid, shade])
	draw_polygon([Vector2(x, -50), Vector2(w, -50), Vector2(w, 1080), Vector2(x, 1080)], [mid, clear, clear, mid])


func option(words: String, action: Callable, hint := "") -> void:
	var n := rows.size()
	var row_y := 332.0 if n == 0 else 450.0 + (n - 1) * 101.0
	if n > 0 and rows[0].label.text != "A new life": row_y += 14.0
	var r := button(words, Vector2(121, row_y), action, hint)
	var k := (84.0 if n == 0 else 76.0) / WORDS
	# A player name can be up to fourteen letters. Keep it all on one line.
	var limit := 550.0 if n == 0 else 435.0
	r.label.scale = Vector2(minf(k, limit / r.label.size.x), k)
	r.label.color = CREAM
	r.label.set_instance_shader_parameter(&"edge", 1.15)
	r.label.outlined(Color(0.09, 0.035, 0.01, 0.36), 1.75)
	var wide := r.label.size.x * r.label.scale.x
	r.size = Vector2(wide + 16.0, 92.0)
	var mark := Brush.new(VERMILION)
	mark.stroke("0,22 61,10 153,2 245,1 315,4 389,10", 3.4)
	mark.stroke("355,25 287,18 196,16 104,20 39,32", 3.8)
	mark.finish(Vector2(389, 36))
	mark.position = Vector2(-30, 77)
	if n == 0 and words != "A new life": mark.position.y += 10.0  # room below the y in Smokey or Retry
	mark.scale = Vector2((wide + 70.0) / mark.size.x, 1.0 if n == 0 else 0.58)
	mark.hide()
	r.line = mark
	r.add_child(mark)
