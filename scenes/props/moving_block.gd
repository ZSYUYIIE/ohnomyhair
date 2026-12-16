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


func _draw() -> void:
	var art := preload("res://assets/art/crayon/lift.png")
	# Preserve trolley proportions; collision height must never squash the drawing.
	var width := minf(size.x, 150.0)
	var height := width * art.get_height() / float(art.get_width())
	draw_texture_rect(art, Rect2((size.x-width)*0.5, 0, width, height), false)
	# The top is the actual standing surface, regardless of trolley illustration bounds.
	Crayon.line(self,Vector2.ZERO,Vector2(size.x,0),Crayon.INK,3.0)
