@tool
class_name RoomExit
extends Area2D
## Door that fires `both_inside` once both players stand in it. Position is the top-left corner.

signal both_inside

## The glass shop door; the OPEN sign and the arrival pips above are drawn on top.
const ART := preload("res://assets/art/reference/level.webp")
const ART_REGION := Rect2(1480,507,153,190)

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
	draw_texture_rect_region(ART,door,ART_REGION)
	for i in 2:
		var at := Vector2(door.get_center().x-16+i*24,door.position.y-18)
		if i < _inside: Crayon.check(self,at)
		else: Crayon.loop(self,Rect2(at,Vector2(13,13)),Color("a9bca0"),1.5)


func door_rect() -> Rect2:
	var ratio := ART_REGION.size.x / ART_REGION.size.y
	var h := minf(size.y, size.x / ratio)
	var w := h * ratio
	return Rect2(Vector2((size.x - w) / 2.0, size.y - h), Vector2(w, h))
