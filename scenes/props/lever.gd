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


## "G" (or K, for player 2) over an unpulled lever while twin-tails can pull it.
var _key: Node2D
var _key_text := ""


func _show_key() -> void:
	var text := ""
	if not is_on:
		for p: Player in get_tree().get_nodes_in_group("players"):
			if p.hair == Player.Hair.TWIN_TAILS and p.ability.lever_in_reach() == self:
				text = "G" if p.player_id == 1 else "K"
	if text == _key_text: return
	_key_text = text
	if _key == null:
		_key = Node2D.new()
		_key.z_index = 4
		_key.position = Vector2(0, -78)
		_key.draw.connect(func():
			if _key_text.is_empty(): return
			_key.draw_circle(Vector2.ZERO, 17.0, Color("fffaf6"))
			Crayon.loop(_key, Rect2(-19, -19, 38, 38), Crayon.GOLD, 4.5)
			_key.draw_string(UiTheme.heading_font(), Vector2(-20, 10), _key_text, HORIZONTAL_ALIGNMENT_CENTER, 40, 28, Crayon.INK))
		add_child(_key)
	_key.queue_redraw()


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
	if Engine.is_editor_hint():
		return
	_show_key()
	if spring_time <= 0.0 or not is_on:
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
