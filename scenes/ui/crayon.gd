class_name Crayon
extends RefCounted
## Deterministic, uneven pencil marks shared by the paper UI and world props.
const INK := Color("40372e")
const GOLD := Color("f2c62b")
const PINK := Color("ee62aa")
const BLUE := Color("347de6")

static func line(c: CanvasItem, a: Vector2, b: Vector2, color := INK, width := 2.0) -> void:
	var normal := (b-a).normalized().orthogonal()
	var steps := maxi(2,int(a.distance_to(b)/3.0))
	for strand in 6:
		var points := PackedVector2Array()
		for i in steps+1:
			var t := float(i)/steps
			var jitter := (fposmod(sin(i*127.1+strand*311.7+a.x*0.1+a.y)*43758.5453,1.0)-0.5)*0.85
			points.append(a.lerp(b,t)+normal*(jitter+float(strand)/6.0-0.5)*width)
		c.draw_polyline(points,Color(color,color.a*0.64),maxf(0.65,width*0.22),true)

static func loop(c: CanvasItem, rect: Rect2, color := GOLD, width := 3.0) -> void:
	for strand in 5:
		var points := PackedVector2Array()
		for i in 181:
			var t := float(i)/180.0*TAU
			var wobble := 1.0+sin(t*5.0+0.7)*0.025+sin(i*2.3+strand)*0.007
			points.append(rect.get_center()+Vector2(cos(t),sin(t))*rect.size*0.5*wobble+Vector2(sin(i+strand),cos(i*1.7+strand))*width*0.5)
		c.draw_polyline(points,Color(color,0.65),maxf(0.7,width*0.28),true)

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
		loop(c, Rect2(loop_at - Vector2.ONE * ring, Vector2.ONE * ring * 2.0), INK, 1.6)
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
