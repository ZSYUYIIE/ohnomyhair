@tool
class_name SalonDecor
extends Node2D
## Reference-painted salon furnishings, kept behind interactive silhouettes.
@export var layout_seed := 0
@export var size := Vector2(1280,720)
@export var wall_color := Color.WHITE
## The default furnishing; rooms dressed with DecorPieces hang their own.
var show_mirror := true
const SHEET := preload("res://assets/art/reference/level.webp")
func _ready() -> void:
	if not show_mirror: return
	var mirror := Node2D.new()
	mirror.set_script(preload("res://scenes/ui/reference_cutout.gd"))
	mirror.texture = SHEET
	mirror.source = Rect2(12,390,198,280)
	mirror.destination = Rect2(30,240,140,200)
	mirror.reject_red = true
	add_child(mirror)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
