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


const ART := preload("res://assets/art/props/bell_idle.png")


func _draw() -> void:
	draw_texture_rect(ART,Rect2(-16,-18,32,36),false)
	if pressed:
		Crayon.check(self,Vector2(15,-14))
		draw_string(UiTheme.heading_font(),Vector2(-22,36),"DING!",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Crayon.INK)
