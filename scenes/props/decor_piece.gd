@tool
class_name DecorPiece
extends Node2D
## Scenery only: one picture from assets/art/decor/, drawn behind everything playable.
## Position is where it touches: the floor, the ceiling, or its middle on a wall.

enum Anchor { FLOOR, WALL, CEILING }
const DIR := "res://assets/art/decor/%s.png"

@export var kind := "mirror":
	set(value):
		kind = value
		_load_art()
@export var anchor := Anchor.FLOOR
@export var mirrored := false

## Held here: a texture only loaded inside _draw is freed before it reaches the screen.
var _art: Texture2D


func _init() -> void:
	z_index = -7
	_load_art()


func _load_art() -> void:
	_art = load(DIR % kind) if ResourceLoader.exists(DIR % kind) else null
	queue_redraw()


func _draw() -> void:
	if not _art:
		return
	var size := _art.get_size() * 0.5  # decor is painted at 2x
	var top := -size.y if anchor == Anchor.FLOOR else 0.0 if anchor == Anchor.CEILING else -size.y / 2.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if mirrored else 1.0, 1.0))
	draw_texture_rect(_art, Rect2(Vector2(-size.x / 2.0, top), size), false)
	draw_set_transform(Vector2.ZERO)
