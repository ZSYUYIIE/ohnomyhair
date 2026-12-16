@tool
class_name SalonDecor
extends Node2D
## Reference-painted salon furnishings, kept behind interactive silhouettes.
@export var layout_seed := 0
@export var size := Vector2(1280,720)
@export var wall_color := Color.WHITE
const SHEET := preload("res://assets/art/reference/level.webp")
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
	draw_texture_rect_region(SHEET,Rect2(30,240,140,200),Rect2(12,390,198,280))
	draw_texture_rect_region(SHEET,Rect2(size.x*0.77,35,90,270),Rect2(1120,170,115,345))
