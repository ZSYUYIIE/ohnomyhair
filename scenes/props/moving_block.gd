@tool
class_name MovingBlock
extends AnimatableBody2D
## Solid block (bridge / lift / gate). Position is the top-left corner.
## When `trigger` (e.g. a Lever) emits toggled(true) it slides by `move_offset`.

@export var size := Vector2(64, 32):
	set(value):
		size = value
		queue_redraw()
@export var move_offset := Vector2.ZERO:
	set(value):
		move_offset = value
		queue_redraw()
@export var duration := 0.6
## Only tints the editor preview of where the block moves to.
@export var color := Color("c9a227")
@export var trigger: Node

var _home := Vector2.ZERO
var _tween: Tween


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
	$Shape.position = size / 2.0
	_home = position
	if trigger:
		trigger.toggled.connect(_on_trigger_toggled)


func _on_trigger_toggled(on: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", _home + (move_offset if on else Vector2.ZERO), duration)


## The painted panel is a nine-patch (2x art, 48 px borders). Its middle repeats instead
## of stretching, so the wax strokes keep their size on a long plank.
const ART := preload("res://assets/art/props/block.png")
const PANEL := Rect2(3, 14, 186, 178)  # the ink inside the canvas
const BORDER := 45.0


func _draw() -> void:
	# Thin planks use a finer border so both edges still fit.
	var k := minf(0.5, minf(size.x, size.y) / (BORDER * 2.6))
	var columns := _spans(PANEL.position.x, PANEL.size.x, size.x, k)
	var rows := _spans(PANEL.position.y, PANEL.size.y, size.y, k)
	for row in rows:
		for column in columns:
			draw_texture_rect_region(ART, Rect2(column[0], row[0], column[1], row[1]), Rect2(column[2], row[2], column[3], row[3]))


## Cuts one axis into [to, to length, from, from length]: border, repeated middle, border.
static func _spans(from: float, from_length: float, length: float, k: float) -> Array:
	var edge := BORDER * k
	var middle := from_length - BORDER * 2.0
	var inside := length - edge * 2.0
	var repeats := maxi(1, roundi(inside / (middle * k)))
	var step := inside / repeats
	var spans := [[0.0, edge, from, BORDER]]
	for i in repeats:
		spans.append([edge + i * step, step, from + BORDER, middle])
	spans.append([length - edge, edge, from + from_length - BORDER, BORDER])
	return spans
