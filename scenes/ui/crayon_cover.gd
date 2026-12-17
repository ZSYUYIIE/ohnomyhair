extends Control
## The main page: one painting, with the parts that change laid over it.
## The painting itself has no loop around NEW GAME (MainMenu draws that on hover).
const DESIGN := Vector2(1672, 941)
const PAGE := preload("res://assets/art/ui/title/main_menu.webp")
## Blank-paper patches, in page pixels: one fades CONTINUE, one hides the power icon.
const CONTINUE_OFF := preload("res://assets/art/ui/title/main_menu_continue_off.png")
const CONTINUE_OFF_AT := Vector2(594, 784)
const NO_QUIT := preload("res://assets/art/ui/title/main_menu_no_quit.png")
const NO_QUIT_AT := Vector2(1550, 12)
var canvas: Control
var can_continue := true:
	set(value):
		can_continue = value
		if canvas: canvas.queue_redraw()
var can_quit := true:
	set(value):
		can_quit = value
		if canvas: canvas.queue_redraw()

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
	canvas.draw_texture(PAGE, Vector2.ZERO)
	if not can_continue: canvas.draw_texture(CONTINUE_OFF, CONTINUE_OFF_AT)
	if not can_quit: canvas.draw_texture(NO_QUIT, NO_QUIT_AT)
