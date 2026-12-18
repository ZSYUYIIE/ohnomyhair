class_name CrayonBox
extends StyleBox
## Paper fill with a wobbly wax outline, drawn straight to the canvas item, so theme
## Buttons, PanelContainers and tabs keep the hand-drawn look of the crayon art.
## The wobble is seeded by the rectangle's size, so a box never shimmers between frames.

const PAPER := preload("res://assets/art/ui/paper.webp")

var fill := Color.WHITE
var ink := Crayon.INK
var width := 3.0
## Pixels the outline is drawn outside the control (a focus ring around a button).
var expand := 0.0
## Offset of a soft paper shadow under the box (a button's "lift"); 0 = none.
var lift := 0.0


func _init(fill_color := Color.WHITE, ink_color := Crayon.INK, line_width := 3.0, pad := 14.0, shadow := 0.0, grow := 0.0) -> void:
	fill = fill_color
	ink = ink_color
	width = line_width
	lift = shadow
	expand = grow
	content_margin_left = pad + 4.0
	content_margin_right = pad + 4.0
	content_margin_top = pad
	content_margin_bottom = pad


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var r := rect.grow(expand)
	var outline := _outline(r)
	if lift > 0.0:
		var shadow := PackedVector2Array()
		for p in outline:
			shadow.append(p + Vector2(1.5, lift))
		RenderingServer.canvas_item_add_polygon(to_canvas_item, shadow, PackedColorArray([Color(0.25, 0.18, 0.12, 0.16)]))
	if fill.a > 0.0:
		# A calm part of the same sheet everything else lies on, tinted by the fill.
		var uvs := PackedVector2Array()
		for p in outline:
			uvs.append((Vector2(0.14, 0.16) + (p - r.position) / Vector2(1800, 1010)).clamp(Vector2.ZERO, Vector2.ONE))
		RenderingServer.canvas_item_add_polygon(to_canvas_item, outline, PackedColorArray([fill]), uvs, PAPER.get_rid())
	if width <= 0.0 or ink.a <= 0.0:
		return
	var edge := outline.duplicate()
	edge.append(outline[0])
	edge.append(outline[1])
	Crayon.stroke(to_canvas_item, edge, ink, width * 1.25, r.size.x + r.size.y)


## A slightly hand-wobbled rounded rectangle, sampled every few pixels.
func _outline(r: Rect2) -> PackedVector2Array:
	var radius := minf(16.0, minf(r.size.x, r.size.y) * 0.3)
	var inner := r.grow(-radius - width * 0.5)
	var seed := r.size.x * 0.37 + r.size.y * 0.71
	var points := PackedVector2Array()
	var corners := [inner.position + Vector2(inner.size.x, 0), inner.end, inner.position + Vector2(0, inner.size.y), inner.position]
	var starts := [-PI / 2.0, 0.0, PI / 2.0, PI]
	for c in 4:
		# Corner arc, then the straight side up to the next corner.
		for i in 7:
			var t: float = starts[c] + PI / 2.0 * i / 6.0
			points.append(corners[c] + Vector2(cos(t), sin(t)) * radius)
		var a: Vector2 = corners[c] + Vector2.from_angle(starts[c] + PI / 2.0) * radius
		var b: Vector2 = corners[(c + 1) % 4] + Vector2.from_angle(starts[(c + 1) % 4]) * radius
		var steps := maxi(1, int(a.distance_to(b) / 14.0))
		var normal := (b - a).normalized().orthogonal()
		for i in range(1, steps):
			var t := float(i) / steps
			points.append(a.lerp(b, t) + normal * (sin(t * 5.0 + seed + c) * 1.8 + sin(t * 17.0 + seed) * 0.8))
	return points
