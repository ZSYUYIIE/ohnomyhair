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
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	_shape = Player.add_rect_shape(self, size, size / 2)
	needed = maxi(locks, 1)


func open() -> void:
	if is_open:
		return
	locks -= 1
	progress = mini(progress + 1, needed)
	queue_redraw()
	if locks > 0:
		# Multi-lock doors say how far along the friends are (the bells only ding).
		Level.banner_for(self, "DING!  %d / %d  -  ring one more to open the staff door" % [progress, needed], 2.2)
		return
	is_open = true
	Sound.play("door", 0.0)
	_shape.set_deferred("disabled", true)
	if needed > 1:
		Level.banner_for(self, "%d / %d  -  the staff door is open!" % [progress, needed], 2.2)
	queue_redraw()


const ART := "res://assets/art/props/prop_door.png"


func _draw() -> void:
	var ink := Color("2b2140")
	if is_open:
		draw_rect(Rect2(Vector2.ZERO, size), Color(ink, 0.25), false, 2.0)
		if needed > 1:
			_draw_counter(ink)
		return
	draw_style_box(PropArt.nine_slice(ART, 8.0), Rect2(Vector2.ZERO, size))
	var window := Vector2(size.x / 2.0, minf(24.0, size.y / 4.0))
	var r := minf(size.x / 2.0 - 5.0, 9.0)
	draw_circle(window, r + 2.0, ink)
	draw_circle(window, r, Color("bfe3ef"))
	var plate := Rect2(Vector2(3, size.y * 0.45), Vector2(size.x - 6, 11))
	draw_rect(plate.grow(1.5), ink)
	draw_rect(plate, Color("f4e9d8"))
	draw_string(ThemeDB.fallback_font, plate.position + Vector2(0, 9), "STAFF", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 7, Color("4a3426"))
	if needed > 1:
		_draw_counter(ink)
		return
	# One gold pip per bell still needed.
	for i in maxi(locks, 1):
		var pip := Vector2(size.x / 2.0, size.y * 0.62 + i * 12)
		draw_circle(pip, 5.5, ink)
		draw_circle(pip, 4.0, Color("f1c40f"))


## Multi-lock doors: a pip per bell needed (gold = rung, hollow = still to ring) and an
## "n/N" count, so the state never rests on colour alone.
func _draw_counter(ink: Color) -> void:
	for i in needed:
		var pip := Vector2(size.x / 2.0, size.y * 0.6 + i * 13)
		draw_circle(pip, 5.5, ink)
		draw_circle(pip, 4.0, Color("f1c40f") if i < progress else Color("f4e9d8"))
	var label := Rect2(Vector2(1, size.y * 0.6 + needed * 13 - 2), Vector2(size.x - 2, 13))
	draw_rect(label, ink)
	draw_string(ThemeDB.fallback_font, label.position + Vector2(0, 10.5), "%d/%d" % [progress, needed], HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 11, Color("f1c40f") if progress > 0 else Color("f4e9d8"))
