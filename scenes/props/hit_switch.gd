class_name HitSwitch
extends Area2D
## Reception service bell: rings once when a parried scissor hits it, then stays on (latching).

signal activated

var pressed := false


func _ready() -> void:
	collision_layer = Layers.INTERACTABLES
	collision_mask = 0
	Player.add_rect_shape(self, Vector2(28, 28), Vector2.ZERO)


func on_scissor(scissor: Scissor) -> void:
	scissor.queue_free()
	if pressed:
		return
	pressed = true
	Sound.play("bell", 0.0)
	activated.emit()
	queue_redraw()


## Hang it up again (the boss room's bell can be rung once per spell).
func rearm() -> void:
	pressed = false
	queue_redraw()


const ART := preload("res://assets/art/props/bell_idle.png")
const RUNG := preload("res://assets/art/props/bell_rung.png")


func _draw() -> void:
	draw_texture_rect(RUNG if pressed else ART,Rect2(-16,-18,32,36),false)
	if pressed:
		Crayon.check(self,Vector2(15,-14))
