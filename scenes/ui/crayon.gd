class_name Crayon
extends RefCounted
## Deterministic, uneven pencil marks shared by the paper UI and world props.
const INK := Color("40372e")
const GOLD := Color("f2c62b")
const PINK := Color("ee62aa")
const BLUE := Color("347de6")

static func line(c: CanvasItem, a: Vector2, b: Vector2, color := INK, width := 2.0) -> void:
	var steps := maxi(2, int(a.distance_to(b) / 9.0))
	var normal := (b - a).normalized().orthogonal()
	var points := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		points.append(a.lerp(b, t) + normal * sin(i * 2.13 + a.x * 0.03) * sin(t * PI) * width * 0.32)
	c.draw_polyline(points, color, width, true)
	c.draw_polyline(points, Color(color, color.a * 0.22), width + 1.4, true)

static func loop(c: CanvasItem, rect: Rect2, color := GOLD, width := 3.0) -> void:
	var points := PackedVector2Array()
	for i in 65:
		var t := float(i) / 64.0 * TAU
		var wobble := 1.0 + sin(t * 5.0 + 0.7) * 0.028 + cos(t * 9.0) * 0.016
		points.append(rect.get_center() + Vector2(cos(t), sin(t)) * rect.size * 0.5 * wobble)
	c.draw_polyline(points, color, width, true)
	for i in points.size(): points[i] += Vector2(sin(i * 0.8) * 1.2, cos(i * 1.3) * 1.5)
	c.draw_polyline(points, Color(color, 0.42), width * 0.6, true)

static func check(c: CanvasItem, at: Vector2) -> void:
	line(c, at, at + Vector2(6, 7), Color("70a757"), 3.0)
	line(c, at + Vector2(6, 7), at + Vector2(19, -9), Color("70a757"), 3.0)

static func heart(c: CanvasItem, at: Vector2, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var t := float(i) / 32.0 * TAU
		points.append(at + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2*t) - 2.0 * cos(3*t) - cos(4*t))) * 0.62 + Vector2(0, 10))
	if filled: c.draw_colored_polygon(points, PINK)
	c.draw_polyline(points, PINK if filled else Color("bdbab5"), 1.6, true)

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
