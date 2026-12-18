class_name ShowerHead
extends Area2D
## Shampoo-station shower: sprays a curtain of water on a timer and soaks anyone under it.
## Wet twin-tails can't glide, wet pompadour can't smash gel; a hair dryer dries you.
## off_time 0 = always on. Position is the top-left of the spray zone; the head hangs at its top.
## The zone reaches down to the floor, where the water splashes: it never stops in mid-air.
## While it pours on a hair dryer, that dryer's warm air stops (HairDryer.blowing()).
## A WaterValve wired to it (turned -> hold_off) shuts it for a few seconds; the last
## warn_time of that it drips, like a timed shower about to start.

@export var size := Vector2(96, 448)
@export var off_time := 1.8
@export var warn_time := 0.6
@export var on_time := 1.6
@export var phase := 0.0
## Hair dries by itself this long after the water stops (a dryer's nozzle is quicker).
@export var wet_seconds := 7.0
@export var active := true

const ART := preload("res://assets/art/props/shower.png")
## How hard the water pushes a rising friend back down (px/s²).
const PRESS := 2600.0

var _t := 0.0
var _held := 0.0   # seconds a valve keeps it shut
var _pour := 0.0   # seconds a valve makes it pour, timer or not (the boss room)


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYERS
	monitorable = false
	# Behind the props: a dryer under the shower stays in front of the water.
	z_index = -1
	add_to_group("showers")
	Player.add_rect_shape(self, size, size / 2.0)


func _physics_process(delta: float) -> void:
	if active: _t += delta
	_held = maxf(_held - delta, 0.0)
	_pour = maxf(_pour - delta, 0.0)
	if is_active():
		for body in get_overlapping_bodies():
			if body is Player:
				body.soak(wet_seconds)
				# The water presses you down: no jumping up through a running shower.
				if not body.carried_by and body.velocity.y < 0.0:
					body.velocity.y = minf(body.velocity.y + PRESS * delta, 0.0)
	queue_redraw()


func is_active() -> bool:
	if _pour > 0.0: return true
	return active and _held <= 0.0 and (off_time <= 0.0 or _cycle_time() >= off_time)


## A valve opened it: water for `seconds`, whatever its own timer says.
func pour(seconds: float) -> void:
	_pour = seconds
	queue_redraw()


## A valve shut it: off for `seconds` (a second turn starts the count again).
func hold_off(seconds: float) -> void:
	_held = seconds
	queue_redraw()


func held_left() -> float:
	return _held


func _is_warning() -> bool:
	if _held > 0.0:
		return active and _held < warn_time
	var t := _cycle_time()
	return active and off_time > 0.0 and t >= off_time - warn_time and t < off_time


func _cycle_time() -> float:
	return fmod(_t + phase, off_time + on_time)


## The spray zone in global space, for the dryers it may pour on.
func zone() -> Rect2:
	return Rect2(global_position, size)


func _draw() -> void:
	var cx := size.x / 2.0
	var water := Color("3d8fd6")
	var top := 34.0
	var shake := 0.0
	if is_active():
		# A full curtain of long wobbly streaks, all the way down, splashing at the bottom.
		var lanes := maxi(3, int(size.x / 11.0))
		for i in lanes:
			var x := 6.0 + i * (size.x - 12.0) / (lanes - 1)
			var y := fmod(_t * 620.0 + i * 53.0, 70.0) - 70.0
			while y < size.y - top:
				var a := Vector2(x + sin(y * 0.05 + i) * 2.0, top + maxf(y, 0.0))
				var b := Vector2(x + sin((y + 40.0) * 0.05 + i) * 2.0, top + minf(y + 40.0, size.y - top))
				if b.y > a.y + 4.0: Crayon.line(self, a, b, water, 4.0)
				y += 70.0
		var splashes := maxi(2, int(size.x / 26.0))
		for i in splashes:
			var sx := 8.0 + i * (size.x - 16.0) / (splashes - 1)
			var k := fmod(_t * 3.0 + i * 0.37, 1.0)
			for side in [-1.0, 1.0]:
				Crayon.line(self, Vector2(sx, size.y - 2.0), Vector2(sx + side * (10.0 + k * 6.0), size.y - 12.0 - k * 6.0), water, 3.5)
	elif _is_warning():
		# About to pour: the head shakes and drips.
		shake = sin(_t * 60.0) * 2.0
		for i in 3:
			var y := fmod(_t * 200.0 + i * 20.0, 60.0)
			var x := cx - 14.0 + i * 14.0
			Crayon.line(self, Vector2(x, top + y), Vector2(x, top + y + 8.0), water, 4.0)
	draw_texture_rect(ART, Rect2(cx - 42.0 + shake, -18.0, 84.0, 59.0), false)
