@tool
class_name SalonDecor
extends Node2D
## Faint room dressing with generous white space; never a gameplay silhouette.
@export var layout_seed := 0
@export var size := Vector2(1280,720)
@export var wall_color := Color.WHITE
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
	var mirror := preload("res://assets/art/crayon/mirror.png")
	Crayon.picture(self,mirror,Rect2(60,160,110,160),Color(1,1,1,0.25))
	Crayon.picture(self,mirror,Rect2(size.x-180,190,90,130),Color(1,1,1,0.18))
	Crayon.line(self,Vector2(size.x*0.65,35),Vector2(size.x*0.65,105),Color("e2d7eb"),1.2)
