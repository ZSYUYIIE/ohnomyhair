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


## Painted at 2x: 48 px caps and a 160 px middle that repeats, so a door can be 3 tiles
## tall or fill a whole wall; the knob is drawn once, at a friend's hand height.
const ART := preload("res://assets/art/props/staff_door_closed.png")
const KNOB := preload("res://assets/art/props/staff_door_knob.png")
const CAP := 24.0
const MIDDLE := 80.0


func _draw() -> void:
	var ink := Crayon.INK
	if not is_open:
		_draw_closed()
	else:
		Crayon.line(self,Vector2.ZERO,Vector2(0,size.y),Color("92bb77"),2.0)
		Crayon.check(self,Vector2(size.x/2.0,size.y/2.0))
	if needed > 1: _draw_counter(ink)


func _draw_closed() -> void:
	var y := CAP
	while y < size.y - CAP:
		var h := minf(MIDDLE, size.y - CAP - y)
		draw_texture_rect_region(ART, Rect2(0, y, size.x, h), Rect2(0, CAP * 2.0, ART.get_width(), h * 2.0))
		y += h
	draw_texture_rect_region(ART, Rect2(0, 0, size.x, CAP), Rect2(0, 0, ART.get_width(), CAP * 2.0))
	draw_texture_rect_region(ART, Rect2(0, size.y - CAP, size.x, CAP), Rect2(0, ART.get_height() - CAP * 2.0, ART.get_width(), CAP * 2.0))
	draw_texture_rect(KNOB, Rect2(size.x - 20.0, size.y - 60.0, 16, 16), false)


func _draw_counter(ink: Color) -> void:
	for i in needed:
		var pip := Vector2(size.x / 2.0, size.y * 0.6 + i * 13)
		draw_circle(pip, 5.5, ink)
		draw_circle(pip, 4.0, Color("f1c40f") if i < progress else Color("f4e9d8"))
	var label := Rect2(Vector2(1, size.y * 0.6 + needed * 13 - 2), Vector2(size.x - 2, 13))
	draw_rect(label, ink)
	draw_string(UiTheme.heading_font(), label.position + Vector2(0, 10.5), "%d/%d" % [progress, needed], HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 11, Color("f1c40f") if progress > 0 else Color("f4e9d8"))
