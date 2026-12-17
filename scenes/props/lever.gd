@tool
class_name Lever
extends Area2D
## Pulled by twin-tails (skill key while in reach). Listeners connect to `toggled`
## (MovingBlock.trigger does this).
## one_shot: stays down once pulled. spring_time > 0: springs back after that many
## seconds, and every pull re-arms the timer. Neither: a plain on/off toggle.

signal toggled(on: bool)

const OFF := preload("res://assets/art/props/lever_off.png")
const ON := preload("res://assets/art/props/lever_on.png")

@export var one_shot := false
@export var spring_time := 0.0

var is_on := false
var _remaining := 0.0


func _ready() -> void:
	queue_redraw()
	if not Engine.is_editor_hint(): add_to_group("levers")


func can_interact() -> bool:
	return spring_time > 0.0 or not one_shot or not is_on


func interact(_by: Node) -> bool:
	if not can_interact(): return false
	if spring_time > 0.0:
		_remaining = spring_time
		if not is_on:
			is_on = true
			toggled.emit(true)
	else:
		is_on = not is_on
		toggled.emit(is_on)
	Sound.play("lever")
	queue_redraw()
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or spring_time <= 0.0 or not is_on:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		is_on = false
		toggled.emit(false)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(ON if is_on else OFF,Rect2(-36,-56,72,72),false)
	if is_on: Crayon.check(self,Vector2(26,-46))
	if spring_time > 0.0 and is_on: Crayon.line(self,Vector2(-24,-60),Vector2(-24+48*_remaining/spring_time,-60),Crayon.GOLD,4.0)
