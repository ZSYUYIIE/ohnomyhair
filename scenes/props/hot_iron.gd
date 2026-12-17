@tool
class_name HotIron
extends Hazard
## A hair straightener lying open on the floor. It heats up on a timer: cold (steel
## plates), then a warning (plates glow orange, a "!" pops up) for `warn_time`, then
## red-hot for `on_time`. Touching it hot costs one heart and throws you off it - it
## burns, it doesn't kill (the player's hit invulnerability stops it hitting every frame).
## `active` false = unplugged: stays cold (a wave arena plugs it in later).

@export var off_time := 1.6
@export var warn_time := 0.5
@export var on_time := 1.0
@export var phase := 0.0
@export var active := true:
	set(value):
		active = value
		_t = 0.0
		queue_redraw()

const FRAME := Vector2(64, 32)
const COLD := preload("res://assets/art/props/iron_cold.png")
const WARM := preload("res://assets/art/props/iron_warm.png")
const HOT := preload("res://assets/art/props/iron_hot.png")

var _t := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if active:
		_t = fmod(_t + delta, off_time + on_time)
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
	var hot := is_active()
	var warning := _is_warning()
	draw_texture_rect(HOT if hot else WARM if warning else COLD,Rect2(0,top,size.x,FRAME.y),false)
	if hot:
		for x in range(8,int(size.x)-4,16):
			Crayon.line(self,Vector2(x,top),Vector2(x+sin(_t*9+x)*4,top-16),Color("e66322"),2.5)
	elif warning:
		draw_string(UiTheme.heading_font(),Vector2(size.x/2-5,top-8),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color("d47900"))
