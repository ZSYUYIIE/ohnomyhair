extends Control
## Rebuilt from the recovered generated story illustration, preserving both characters.
const DESIGN := Vector2(1672, 941)
const FRIENDS := preload("res://assets/art/opening/cutscene_10_trust_me.png")
const ROBOT := preload("res://assets/art/crayon/barber_bot.png")
## The painted PLAY pill and "about" are covered with paper; MainMenu draws New Game /
## Continue / About there instead (cover pixels, clear of the robot's arm at x 585).
const BLANK := Rect2(14, 545, 556, 396)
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
	# The approved painting is the actual menu, with separate accessible hit areas.
	canvas.draw_texture_rect(preload("res://assets/art/reference/title.webp"), Rect2(Vector2.ZERO, DESIGN), false)
	canvas.draw_rect(BLANK, Color.WHITE)
