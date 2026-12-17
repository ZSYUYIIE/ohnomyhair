class_name HairDryer
extends Area2D
## Floor-standing salon blow dryer: a column of warm air above it. Position is the
## column's top-left corner; the dryer sits at its bottom center.
## - A gliding twin-tails rises (to the top of the column, then bobs there).
##   Carrying a friend she still rises, just slower (the friend's weight).
## - Anyone else falls slower in the warm air.
## - Everyone inside is dried instantly (shampoo showers make you wet) - unless a running
##   shower is pouring on them at the same time.
## Combo "Hair-copter": pompadour stands on the gliding twin-tails' head and rides up at
## full speed - faster than being carried.

@export var size := Vector2(64, 320)
@export var lift_speed := 300.0
@export var carry_lift_speed := 160.0
@export var lift_accel := 1800.0
@export var warm_fall_speed := 260.0
## Off = no warm air at all (no lift, no drying, no slow fall). A lever can switch it on.
@export var active := true

## About as tall as a friend, so a dryer never hides the door or the lever beside it.
const ART_SIZE := Vector2(110, 122)
const ON := preload("res://assets/art/props/dryer_on.png")
const OFF := preload("res://assets/art/props/dryer_off.png")

var _t := 0.0


## Lever hook (Lever.toggled): switching on lifts whoever is already in the column.
func set_active(on: bool) -> void:
	active = on
	set_deferred("monitoring", on)
	if not on:
		for p: Player in get_tree().get_nodes_in_group("players"):
			p.updrafts.erase(self)
	queue_redraw()


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYERS
	monitorable = false
	Player.add_rect_shape(self, size, size / 2.0)
	monitoring = active
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_t += delta
	if not active or not monitoring:   # monitoring follows `active` one frame later
		return
	for body in get_overlapping_bodies():
		if body is Player:
			body.dry()
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body is Player and self not in body.updrafts:
		body.updrafts.append(self)


func _on_body_exited(body: Node) -> void:
	if body is Player:
		body.updrafts.erase(self)


func _exit_tree() -> void:
	for p: Player in get_tree().get_nodes_in_group("players"):
		p.updrafts.erase(self)


func _draw() -> void:
	var at := Rect2(size.x * 0.5 - ART_SIZE.x * 0.5, size.y - ART_SIZE.y, ART_SIZE.x, ART_SIZE.y)
	if active:
		# Warm air: wavy gold strokes rising up the column, like the main page's dryer.
		var lanes := int(size.x / 16.0)
		for i in lanes:
			var x := 8.0 + i * 16.0
			var y := size.y - fmod(_t * 150.0 + i * 97.0, size.y)
			var last := Vector2(x, y)
			for k in range(1, 6):
				var next := Vector2(x + sin(k * 1.5 + _t * 4.0 + i) * 4.0, y - k * 7.0)
				if next.y < 0.0: break
				Crayon.line(self, last, next, Color("f0a81e"), 4.0)
				last = next
	draw_texture_rect(ON if active else OFF, at, false)
