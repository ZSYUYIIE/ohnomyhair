@tool
class_name HotIron
extends Hazard
## A hair straightener lying open on the floor. It heats up on a timer: cold (steel
## plates), then a warning (plates glow orange, a "!" pops up) for `warn_time`, then
## red-hot for `on_time`. Touching it hot costs one heart and throws you off it - it
## burns, it doesn't kill (the player's hit invulnerability stops it hitting every frame).
## `active` false = unplugged: stays cold (a wave arena plugs it in later).
## socket != 0: a wall socket at that local spot with the iron's cord running to it. Unplugged,
## the plug lies on the floor beside the iron; plugged in, it sits in the socket (with a spark).

@export var off_time := 1.6
@export var warn_time := 0.5
@export var on_time := 1.0
@export var phase := 0.0
@export var active := true:
	set(value):
		if value and not active: _spark = SPARK_TIME
		active = value
		_t = 0.0
		queue_redraw()
@export var socket := Vector2.ZERO

const FRAME := Vector2(64, 32)
const COLD := preload("res://assets/art/props/iron_cold.png")
const WARM := preload("res://assets/art/props/iron_warm.png")
const HOT := preload("res://assets/art/props/iron_hot.png")
const SOCKET := preload("res://assets/art/props/socket.png")
const PLUG := preload("res://assets/art/props/plug.png")
const SPARK_TIME := 0.6

var _t := 0.0
var _spark := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if active:
		_t = fmod(_t + delta, off_time + on_time)
	_spark = maxf(_spark - delta, 0.0)
	queue_redraw()


func is_active() -> bool:
	return active and _cycle_time() >= off_time


func _is_warning() -> bool:
	var t := _cycle_time()
	return active and t >= off_time - warn_time and t < off_time


func _cycle_time() -> float:
	return fmod(_t + phase, off_time + on_time)


func _touch(body: Node) -> void:
	if body is Player:
		Sound.play("iron_hiss")
		var away := signf(body.global_position.x - (global_position.x + size.x / 2.0))
		body.take_hit(1, 0.0, Vector2((away if away != 0.0 else 1.0) * 380.0, -420.0))


func _draw() -> void:
	var top := size.y - FRAME.y
	if socket != Vector2.ZERO:
		_draw_cord(top)
	var hot := is_active()
	var warning := _is_warning()
	draw_texture_rect(HOT if hot else WARM if warning else COLD,Rect2(0,top,size.x,FRAME.y),false)
	if hot:
		for x in range(8,int(size.x)-4,16):
			Crayon.line(self,Vector2(x,top),Vector2(x+sin(_t*9+x)*4,top-16),Color("e66322"),2.5)
	elif warning:
		draw_string(UiTheme.heading_font(),Vector2(size.x/2-5,top-8),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color("d47900"))


## The cord from the handle to the plug: in the wall socket when on, on the floor when not.
func _draw_cord(top: float) -> void:
	var from := Vector2(size.x - 4.0, top + 24.0)
	var floor_y := size.y - 2.0
	draw_texture_rect(SOCKET, Rect2(socket - Vector2(15, 18), Vector2(30, 36)), false)
	var plug_at := socket + Vector2(-26, 0) if active else Vector2(size.x + 30.0, floor_y - 8.0)
	var tail := plug_at + Vector2(-6, 0)
	var sag := Vector2((from.x + tail.x) / 2.0, floor_y)
	Crayon.line(self, from, Vector2(from.x + 10.0, floor_y), Crayon.INK, 2.5)
	Crayon.line(self, Vector2(from.x + 10.0, floor_y), sag, Crayon.INK, 2.5)
	Crayon.line(self, sag, tail, Crayon.INK, 2.5)
	if active:
		draw_texture_rect(PLUG, Rect2(plug_at - Vector2(8, 10), Vector2(30, 20)), false)
	else:
		draw_set_transform(plug_at, 0.25)
		draw_texture_rect(PLUG, Rect2(Vector2(-8, -10), Vector2(30, 20)), false)
		draw_set_transform(Vector2.ZERO)
	if _spark > 0.0:
		var c := socket + Vector2(2, -4)
		var r := 12.0 + (SPARK_TIME - _spark) * 30.0
		for k in 5:
			var a := k * TAU / 5.0 + 0.3
			Crayon.line(self, c + Vector2.from_angle(a) * r, c + Vector2.from_angle(a) * (r + 9.0), Color(Crayon.GOLD, _spark / SPARK_TIME), 2.5)
