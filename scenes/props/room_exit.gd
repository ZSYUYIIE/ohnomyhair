@tool
class_name RoomExit
extends Area2D
## Door that fires `both_inside` once both players stand in it. Position is the top-left corner.

signal both_inside

## The way out: a check appears above for each friend who has arrived, and the door
## stands open once both are there.
const CLOSED := preload("res://assets/art/props/exit_door_closed.png")
const OPEN := preload("res://assets/art/props/exit_door_open.png")

@export var size := Vector2(64, 96):
	set(value):
		size = value
		queue_redraw()

var _inside := 0
var _fired := false


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
	$Shape.position = size / 2.0


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var count := 0
	for body in get_overlapping_bodies():
		if body.is_in_group("players"):
			count += 1
	if count != _inside:
		_inside = count
		queue_redraw()
	if count >= 2 and not _fired:
		_fired = true
		both_inside.emit()


func _draw() -> void:
	var door := door_rect()
	draw_texture_rect(OPEN if _inside >= 2 else CLOSED,door,false)
	for i in mini(_inside, 2):
		Crayon.check(self,Vector2(door.get_center().x-40+i*40,door.position.y-12))


func door_rect() -> Rect2:
	var ratio := CLOSED.get_size().aspect()
	var h := minf(size.y, size.x / ratio)
	var w := h * ratio
	return Rect2(Vector2((size.x - w) / 2.0, size.y - h), Vector2(w, h))
