@tool
class_name SalonDecor
extends Node2D
## Plain wall colour behind a room in the editor. In the game every room sits on the
## level's one sheet of crumpled paper (Level) with its own DecorPieces.
@export var layout_seed := 0
@export var size := Vector2(1280,720)
@export var wall_color := Color.WHITE
func _draw() -> void:
	if Engine.is_editor_hint(): draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
