extends Control
## Rebuilt from the recovered generated character strips, not replacement character art.
const DESIGN := Vector2(1672, 941)
const TWIN := preload("res://assets/art/characters/twin_tails/idle.png")
const QUIFF := preload("res://assets/art/characters/pompadour/idle.png")
const ROBOT := preload("res://assets/art/crayon/barber_bot.png")
var canvas: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas = Control.new()
	canvas.size = DESIGN
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_paint)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - DESIGN * factor) * 0.5
	canvas.queue_redraw()

func _paint() -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, DESIGN), Color.WHITE)
	Crayon.letters(canvas, "OH NO!", Vector2(78, 238), 154)
	Crayon.letters(canvas, "MY HAIR!", Vector2(74, 400), 147)
	Crayon.line(canvas, Vector2(86, 428), Vector2(646, 416), Crayon.GOLD, 11.0)
	# Large friends, medium scissors, small assistant: the agreed visual hierarchy.
	canvas.draw_texture_rect_region(TWIN, Rect2(508, 408, 510, 480), Rect2(0, 0, 136, 128))
	canvas.draw_texture_rect_region(QUIFF, Rect2(952, 390, 510, 480), Rect2(0, 0, 136, 128))
	Crayon.picture(canvas, ROBOT, Rect2(1410, 260, 133, 175))
	_scissors(Vector2(1055, 156))
	Crayon.loop(canvas, Rect2(54, 572, 455, 174), Crayon.GOLD, 11.0)
	Crayon.letters(canvas, "PLAY", Vector2(146, 701), 112)
	Crayon.letters(canvas, "about", Vector2(85, 857), 47)

func _scissors(at: Vector2) -> void:
	Crayon.line(canvas, at + Vector2(43, 72), at + Vector2(-42, -31), Color("8e999b"), 10.0)
	Crayon.line(canvas, at + Vector2(15, 79), at + Vector2(109, -25), Color("8e999b"), 9.0)
	Crayon.loop(canvas, Rect2(at + Vector2(-16, 62), Vector2(57, 64)), Crayon.GOLD, 8.0)
	Crayon.loop(canvas, Rect2(at + Vector2(40, 57), Vector2(59, 64)), Crayon.GOLD, 8.0)
	canvas.draw_circle(at + Vector2(33, 45), 5, Crayon.INK)
