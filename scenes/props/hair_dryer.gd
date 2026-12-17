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

var _t := 0.0
var _drawing: Node2D


## Lever hook (Lever.toggled): switching on lifts whoever is already in the column.
func set_active(on: bool) -> void:
	active = on
	set_deferred("monitoring", on)
	if not on:
		for p: Player in get_tree().get_nodes_in_group("players"):
			p.updrafts.erase(self)
	queue_redraw()


func _ready() -> void:
	_drawing = Node2D.new()
	_drawing.set_script(preload("res://scenes/ui/reference_cutout.gd"))
	_drawing.texture = preload("res://assets/art/reference/level.webp")
	_drawing.source = Rect2(194,522,275,305)
	_drawing.reject_yellow = true
	_drawing.reject_blue = true
	add_child(_drawing)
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
	if not active:
		# Switched off: just the dryer, cold (dimmed), no air.
		_draw_dryer(Color(0.72,0.72,0.78))
		return
	# Warm air: faint cream streaks rising up the column (motion stays in code).
	var streaks := int(size.x / 16.0)
	for i in streaks:
		var x := 8.0 + i * 16.0
		var y := size.y - fmod(_t * 220.0 + i * 57.0, size.y)
		Crayon.line(self,Vector2(x,y),Vector2(x+sin(_t*6.0+i)*3.0,y-26.0),Crayon.GOLD,3.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0))
	_draw_dryer(Color.WHITE)

func _draw_dryer(tint: Color) -> void:
	# Keep the hood, stand and foot in their painted proportions.
	if not is_instance_valid(_drawing): return
	_drawing.destination = Rect2(size.x*0.5-ART_SIZE.x*0.5,size.y-ART_SIZE.y,ART_SIZE.x,ART_SIZE.y)
	_drawing.modulate = tint
	_drawing.queue_redraw()
