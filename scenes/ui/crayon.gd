class_name Crayon
extends RefCounted
## Deterministic, uneven pencil marks shared by the paper UI and world props.
const INK := Color("3c140f")
const GOLD := Color("f2c62b")
const PINK := Color("ee62aa")
const BLUE := Color("347de6")

## The bare wax stroke (tools/art/make_crayon_font.py), laid along every line drawn in code.
const WAX := preload("res://assets/art/ui/wax.png")
## The stroke fills about this much of the picture's height.
const WAX_BODY := 0.62

static func line(c: CanvasItem, a: Vector2, b: Vector2, color := INK, width := 2.0) -> void:
	var length := a.distance_to(b)
	if length < 0.5: return
	var normal := (b - a).normalized().orthogonal()
	var steps := maxi(1, int(length / 14.0))
	var points := PackedVector2Array()
	for i in steps + 1:
		# A slight waver, the same every time for the same place.
		var off := sin(i * 1.9 + a.x * 0.13 + a.y * 0.21) * minf(width * 0.18, length * 0.03) if i > 0 and i < steps else 0.0
		points.append(a.lerp(b, float(i) / steps) + normal * off)
	stroke(c.get_canvas_item(), points, color, width, a.x * 0.37 + a.y * 0.61)

## A child's loop round something: nearly two laps that wander apart, bulge, flatten and
## miss their own start. The same `seed` always gives the same loop, so it never flickers.
static func loop(c: CanvasItem, rect: Rect2, color := GOLD, width := 3.0, seed := 2, laps := 1.85, rough := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed)
	# How far out the hand is at each of nine places per lap; the second lap wanders off the first.
	var out := PackedFloat32Array()
	for i in 9: out.append(1.0 + rng.randf_range(-0.13, 0.13) * rough)
	for i in 11: out.append(out[i % 9] * (1.0 + rng.randf_range(-0.07, 0.13) * rough))
	# However it wanders, it stays within a tenth of `rect`.
	var widest := 0.0
	for reach in out: widest = maxf(widest, reach)
	for i in out.size(): out[i] *= 1.1 / widest
	var start := rng.randf_range(-2.2, -1.2)
	var tilt := rng.randf_range(-0.09, 0.09) * rough
	var count := int(clampf((rect.size.x + rect.size.y) * 0.16, 22.0, 64.0) * laps)
	var points := PackedVector2Array()
	for i in count + 1:
		var lap := float(i) / count * laps
		var at := lap * 9.0
		var k := mini(int(at), 17)
		var reach := cubic_interpolate(out[k], out[k + 1], out[maxi(k - 1, 0)], out[mini(k + 2, 19)], at - k)
		points.append(rect.get_center() + (Vector2.from_angle(start + lap * TAU) * rect.size * 0.5 * reach).rotated(tilt))
	stroke(c.get_canvas_item(), points, color, width, rect.size.x + seed)

## Wax along a path: a strip of quads, each with its own piece of the painted stroke.
static func stroke(item: RID, points: PackedVector2Array, color: Color, width: float, seed := 0.0) -> void:
	if points.size() < 2 or color.a <= 0.0: return
	var half := width * 0.5 / WAX_BODY
	var per_px := 32.0 / (half * 2.0) / WAX.get_width()
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var at := fposmod(seed * 0.137, 1.0)
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var na := _side(points, i) * half
		var nb := _side(points, i + 1) * half
		var span := minf(a.distance_to(b) * per_px, 1.0)
		if at + span > 1.0: at = 0.0
		var n := verts.size()
		verts.append_array([a - na, a + na, b + nb, b - nb])
		uvs.append_array([Vector2(at, 0), Vector2(at, 1), Vector2(at + span, 1), Vector2(at + span, 0)])
		indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
		at += span
	RenderingServer.canvas_item_add_triangle_array(item, indices, verts, PackedColorArray([color]), uvs, PackedInt32Array(), PackedFloat32Array(), WAX.get_rid())

static func _side(points: PackedVector2Array, i: int) -> Vector2:
	var before := points[maxi(i - 1, 0)]
	var after := points[mini(i + 1, points.size() - 1)]
	return (after - before).normalized().orthogonal()

static func check(c: CanvasItem, at: Vector2) -> void:
	line(c, at, at + Vector2(12, 14), Color("60bf46"), 5.0)
	line(c, at + Vector2(12, 14), at + Vector2(38, -18), Color("60bf46"), 5.0)

static func heart(c: CanvasItem, at: Vector2, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var t := float(i) / 32.0 * TAU
		points.append(at + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2*t) - 2.0 * cos(3*t) - cos(4*t))) * 0.62 + Vector2(0, 10))
	if filled: c.draw_colored_polygon(points, PINK)
	c.draw_polyline(points, PINK if filled else Color("bdbab5"), 1.6, true)

## Crayon scissors pointing along +x from the pivot `at`: two blades, two red finger
## loops. `open` is the half-angle between the blades (radians). A white paper rim keeps
## them readable over any background; `blade` tints the blades (blue = parried, gold).
static func scissors(c: CanvasItem, at: Vector2, length: float, open := 0.3, blade := Color("cfd3dc"), handle := Color("e0453a")) -> void:
	var blade_len := length * 0.56
	var handle_len := length * 0.44
	var ring := length * 0.15
	for side in [-1.0, 1.0]:
		var d := Vector2.from_angle(open * side)
		var n: Vector2 = d.orthogonal() * side
		var shape := PackedVector2Array([at - d * 3.0 - n * 1.5, at + d * blade_len, at - d * 3.0 + n * length * 0.09])
		var outline := shape.duplicate()
		outline.append(shape[0])
		c.draw_polyline(outline, Color.WHITE, 6.0, true)
		c.draw_colored_polygon(shape, blade)
		for i in 3:
			line(c, outline[i], outline[i + 1], INK, 2.2)
		# The handle runs back from the pivot on the opposite side, ending in a loop.
		var back := Vector2.from_angle(PI - open * side * 1.6)
		var loop_at: Vector2 = at + back * (handle_len - ring)
		line(c, at, loop_at, INK, 2.6)
		c.draw_circle(loop_at, ring + 2.5, Color.WHITE)
		c.draw_arc(loop_at, ring * 0.72, 0.0, TAU, 20, handle, ring * 0.62, true)
		loop(c, Rect2(loop_at - Vector2.ONE * ring, Vector2.ONE * ring * 2.0), INK, 1.6, 0, 1.08, 0.3)
	c.draw_circle(at, 2.6, INK)


static func picture(c: CanvasItem, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	var image := texture.get_size()
	var factor := minf(rect.size.x / image.x, rect.size.y / image.y)
	var fitted := image * factor
	c.draw_texture_rect(texture, Rect2(rect.position + (rect.size - fitted) * 0.5, fitted), false, tint)

static func letters(c: CanvasItem, text: String, at: Vector2, font_size: int, color := INK) -> void:
	var font := UiTheme.heading_font()
	var x := 0.0
	for i in text.length():
		var letter := text.substr(i, 1)
		c.draw_set_transform(at + Vector2(x, sin(i * 1.71) * font_size * 0.035), sin(i * 2.31) * 0.045)
		c.draw_string(font, Vector2.ZERO, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	c.draw_set_transform(Vector2.ZERO)

## Diagonal wax hatching, clipped mathematically to a gameplay rectangle.
static func hatch(c: CanvasItem, rect: Rect2, color: Color) -> void:
	for offset in range(-int(rect.size.y),int(rect.size.x),5):
		var a := Vector2(maxf(0,offset),rect.size.y-minf(rect.size.y,maxf(0,-offset)))
		var b := Vector2(minf(rect.size.x,offset+rect.size.y),maxf(0,offset+rect.size.y-rect.size.x))
		line(c,rect.position+a,rect.position+b,color,2.6)
