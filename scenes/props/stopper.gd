class_name Stopper
extends StaticBody2D
## A wooden wedge on the floor that stops a RollingDryer (friends walk straight over it).
## Origin is its bottom centre.

const ART := preload("res://assets/art/props/stopper.png")
const ART_SIZE := Vector2(36, 32)


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	Player.add_rect_shape(self, Vector2(24, 40), Vector2(0, -20))


func _draw() -> void:
	draw_texture_rect(ART, Rect2(Vector2(-ART_SIZE.x / 2.0, -ART_SIZE.y), ART_SIZE), false)
