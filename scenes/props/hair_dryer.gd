class_name HairDryer
extends Area2D
## Floor-standing salon blow dryer: a column of warm air above it. Position is the
## column's top-left corner; the dryer sits at its bottom center.
## - A gliding twin-tails rises (to the top of the column, then bobs there).
##   Carrying a friend she still rises, just slower (the friend's weight).
## - Anyone else falls slower in the warm air.
## - Near the nozzle (DRY_REACH above the dryer) soaked hair dries in Player.DRY_SECONDS;
##   higher up the warm air only lifts.
## - A shower pouring on the column stops the warm air: no lift, no drying, no slow fall.
## - cycle_on > 0: it blows that long, sputters for SPUTTER seconds, rests cycle_off, and so on.
## Combo "Hair-copter": pompadour stands on the gliding twin-tails' head and rides up at
## full speed - faster than being carried.

@export var size := Vector2(64, 320)
@export var lift_speed := 300.0
@export var carry_lift_speed := 160.0
@export var lift_accel := 1800.0
@export var warm_fall_speed := 260.0
## Off = no warm air at all (no lift, no drying, no slow fall). A lever can switch it on.
@export var active := true
@export var cycle_on := 0.0
@export var cycle_off := 0.0
@export var cycle_phase := 0.0

## How far above the dryer's top (px) its air still dries hair.
const DRY_REACH := 80.0
## The last part of a blowing spell, when it coughs before it stops.
const SPUTTER := 0.6

## About as tall as a friend, so a dryer never hides the door or the lever beside it.
const ART_SIZE := Vector2(110, 122)
const ON := preload("res://assets/art/props/dryer_on.png")
const OFF := preload("res://assets/art/props/dryer_off.png")

var _t := 0.0
var _shape: CollisionShape2D


## After size changed (a RollingDryer fits its column under a ceiling): resize the zone.
func refit() -> void:
	if _shape == null: return
	(_shape.shape as RectangleShape2D).size = size
	_shape.position = size / 2.0
	queue_redraw()


## Warm air is coming out: switched on, and no shower is pouring on the column.
func blowing() -> bool:
	if not active or resting(): return false
	var column := Rect2(global_position, size)
	for shower: ShowerHead in get_tree().get_nodes_in_group("showers"):
		if shower.is_active() and shower.is_visible_in_tree() and shower.zone().intersects(column):
			return false
	return true


## Between spells of a cycling dryer.
func resting() -> bool:
	return cycle_on > 0.0 and fmod(_t + cycle_phase, cycle_on + cycle_off) >= cycle_on


func _sputtering() -> bool:
	return cycle_on > 0.0 and not resting() and fmod(_t + cycle_phase, cycle_on + cycle_off) >= cycle_on - SPUTTER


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
	_shape = Player.add_rect_shape(self, size, size / 2.0)
	monitoring = active
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not active or not monitoring or not blowing():   # monitoring follows `active` one frame later
		return
	var nozzle := global_position.y + size.y - ART_SIZE.y - DRY_REACH
	for body in get_overlapping_bodies():
		if body is Player and body.global_position.y + Player.HALF_SIZE.y >= nozzle:
			body.dry_step(delta)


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
	if blowing() and not (_sputtering() and int(_t * 8.0) % 2 == 0):
		# Warm air: gold chevrons rising up the column, wavy lines along its sides
		# (flickering while a cycling dryer coughs before it stops).
		var gold := Color("f0a81e")
		var span := maxf(size.y - ART_SIZE.y * 0.55, 40.0)
		for i in int(span / 56.0):
			var y := span - fmod(_t * 120.0 + i * 56.0, span)
			var x := size.x / 2.0 + sin(y * 0.03 + _t * 3.0) * 4.0
			var ink := Color(gold, clampf(y / 60.0, 0.0, 1.0))
			Crayon.line(self, Vector2(x - 16.0, y + 10.0), Vector2(x, y), ink, 4.0)
			Crayon.line(self, Vector2(x, y), Vector2(x + 16.0, y + 10.0), ink, 4.0)
		for side in [6.0, size.x - 6.0]:
			var y := span - fmod(_t * 150.0, 40.0)
			while y > 18.0:
				Crayon.line(self, Vector2(side + sin(y * 0.08 + _t * 5.0) * 3.0, y), Vector2(side + sin((y - 18.0) * 0.08 + _t * 5.0) * 3.0, y - 18.0), Color(gold, 0.55), 3.0)
				y -= 40.0
	draw_texture_rect(ON if active and not resting() else OFF, at, false)
