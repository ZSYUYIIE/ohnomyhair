class_name Door
extends StaticBody2D
## Solid until open() has been called `locks` times (one per switch wired to it).
## Wire MORE switches than `locks` for an "any N of M" door: each latching switch
## calls open() once, extra calls after it opens are ignored.
## Origin is the top-left corner.

@export var size := Vector2(32, 160)
@export var locks := 1

var is_open := false
## How many open() calls it takes (locks as authored) and how many it has had.
var needed := 1
var progress := 0
## Service bells wired to this door: the sign on it shows one little bell for each it needs.
var _bells := false
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	_shape = Player.add_rect_shape(self, size, size / 2)
	needed = maxi(locks, 1)
	_bells = get_incoming_connections().any(func(c): return c.signal.get_object() is HitSwitch)


func open() -> void:
	if is_open:
		return
	locks -= 1
	progress = mini(progress + 1, needed)
	queue_redraw()
	if locks > 0:
		return
	is_open = true
	Sound.play("door", 0.0)
	_shape.set_deferred("disabled", true)
	if _bells:
		Level.banner_for(self, "The staff door is open!", 1.8)
	queue_redraw()


func _draw() -> void:
	# Open: only a faint trace of the door is left, with a check on it.
	draw_texture_rect(PropArt.sized("staff_door", size), PropArt.sized_rect(size), false, Color(1, 1, 1, 0.16) if is_open else Color.WHITE)
	if is_open: Crayon.check(self,Vector2(size.x/2.0,size.y/2.0))
	elif _bells: _draw_sign()


const SIGNS := [preload("res://assets/art/props/door_sign_1.png"), preload("res://assets/art/props/door_sign_2.png"), preload("res://assets/art/props/door_sign_3.png")]
const BELL := [preload("res://assets/art/props/door_bell_off.png"), preload("res://assets/art/props/door_bell_on.png")]


## Grey bells are still to ring, gold ones have rung.
func _draw_sign() -> void:
	var board: Texture2D = SIGNS[mini(needed, 3) - 1]
	var at := Vector2((size.x - board.get_width() * 0.5) * 0.5, size.y * 0.14)
	draw_texture_rect(board, Rect2(at, board.get_size() * 0.5), false)
	for i in mini(needed, 3):
		draw_texture_rect(BELL[1 if i < progress else 0], Rect2(at + Vector2(4, 4 + i * 15), Vector2(18, 15)), false)
