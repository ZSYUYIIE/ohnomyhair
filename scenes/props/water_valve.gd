class_name WaterValve
extends Node2D
## A red hand wheel on the wall, piped to one or more showers. A pompadour dash at it (on
## foot or a sling dash while carried) turns it and stops there: every shower wired to
## `turned` stops for `stop_time` seconds (ShowerHead.hold_off). A drop beside the wheel for each second left.
## Position is the wheel's centre. Wire it with turned -> ShowerHead.hold_off.

signal turned(seconds: float)

@export var stop_time := 5.0
## Off: drawn faded, a dash does nothing (the boss room switches its valves on later).
@export var enabled := true:
	set(value):
		enabled = value
		queue_redraw()
## After its water time runs out it can't be turned again for this long.
@export var cooldown := 0.0

const ART := preload("res://assets/art/props/valve.png")
const ART_TURNED := preload("res://assets/art/props/valve_turned.png")
const DROP := preload("res://assets/art/props/valve_drop.png")
const ART_SIZE := Vector2(48, 48)
## How close (px, from the wheel's centre to a dashing pompadour's) counts as a hit.
const REACH := Vector2(34, 40)
const PIPE := Color("7a8596")

var _left := 0.0
var _rest := 0.0
var _showers: Array[ShowerHead] = []


func _ready() -> void:
	# Behind the showers (their heads cover the pipe's end), in front of the scenery.
	z_index = -2
	for c in get_signal_connection_list("turned"):
		if c.callable.get_object() is ShowerHead:
			_showers.append(c.callable.get_object())


func _physics_process(delta: float) -> void:
	if _left > 0.0 and _left - delta <= 0.0: _rest = cooldown
	_left = maxf(_left - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	if not ready_to_turn():
		queue_redraw()
		return
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and p.ability is Pompadour and p.ability.rammed_recently():
			var d := (p.global_position + Vector2(0, -4)) - global_position
			# Only a dash at the wheel counts (not one starting beside it, heading away).
			var toward: bool = absf(d.x) < 10.0 or signf(-d.x) == p.ability.dash_direction()
			if absf(d.x) <= REACH.x and absf(d.y) <= REACH.y and toward and _left < stop_time - 0.4:
				# He rams the wheel and stops there, like at a wall (no flying on past it,
				# off a ledge into the dye or on through the shower it just shut).
				p.ability.cancel_dash()
				p.velocity.x = 0.0
				turn()
	queue_redraw()


## Wire it in code (a pipe is drawn to the shower): `method` is hold_off (stop the water)
## or pour (start it).
func pipe_to(shower: ShowerHead, method := "hold_off") -> void:
	turned.connect(Callable(shower, method))
	_showers.append(shower)
	queue_redraw()


func turn() -> void:
	_left = stop_time
	Sound.play("door", 0.0, -2.0)
	turned.emit(stop_time)


func is_shut() -> bool:
	return _left > 0.0


func ready_to_turn() -> bool:
	return enabled and _rest <= 0.0


func _draw() -> void:
	for s in _showers:
		if is_instance_valid(s): _draw_pipe(s)
	var faded := Color(1, 1, 1, 0.35) if not enabled or _rest > 0.0 else Color.WHITE
	draw_texture_rect(ART_TURNED if _left > 0.0 else ART, Rect2(-ART_SIZE / 2.0, ART_SIZE), false, faded)
	# One drop per second still to go, in an arc over the wheel.
	for i in ceili(_left):
		var a := deg_to_rad(-150.0 + i * 30.0)
		var at := Vector2(cos(a), sin(a)) * 32.0 + Vector2(0, -2)
		draw_texture_rect(DROP, Rect2(at - Vector2(6, 7), Vector2(12, 14)), false)


## Up from the wheel to just under the ceiling, across, and down into the shower head.
func _draw_pipe(s: ShowerHead) -> void:
	var head := to_local(s.global_position + Vector2(s.size.x / 2.0, 10.0))
	var top := head.y - 2.0
	var x := 0.0
	var pts := [Vector2(x, -ART_SIZE.y / 2.0 + 4.0), Vector2(x, top), Vector2(head.x, top), head]
	for i in pts.size() - 1:
		Crayon.line(self, pts[i], pts[i + 1], PIPE, 5.0)
