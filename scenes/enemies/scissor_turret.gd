class_name ScissorTurret
extends StaticBody2D
## Wall-mounted scissor dispenser: fires scissors on a timer (a red light blinks just before). A parried scissor jams it (take_hit stun).

@export var interval := 2.5
@export var direction := Vector2.LEFT
@export var first_shot_delay := 1.0

var _timer := 0.0
var _jam := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Layers.ENEMIES
	collision_mask = 0
	Player.add_rect_shape(self, Vector2(28, 28), Vector2.ZERO)
	_timer = first_shot_delay


func _physics_process(delta: float) -> void:
	if _jam > 0.0:
		_jam -= delta
		queue_redraw()
		return
	_timer -= delta
	if _timer < 0.45:
		queue_redraw()
	if _timer <= 0.0:
		_timer = interval
		fire()


func fire() -> void:
	Sound.play("scissor_fire", 0.08, -3.0)
	var scissor := Scissor.new()
	scissor.direction = direction
	scissor.position = position + direction * 24.0
	get_parent().add_child.call_deferred(scissor)


## Turrets can't be destroyed; any hit just jams them for stun_time seconds.
func take_hit(_damage: int, stun_time: float = 0.0, _knockback := Vector2.ZERO) -> void:
	if stun_time > _jam:
		_jam = stun_time
		_timer = interval
	queue_redraw()


const IDLE := preload("res://assets/art/enemies/dispenser/idle.png")
const JAMMED := preload("res://assets/art/enemies/dispenser/jammed.png")
const WARNING := preload("res://assets/art/enemies/dispenser/warning.png")


func _draw() -> void:
	# The art's nozzle faces right: mirror it for left, turn it for up/down.
	if absf(direction.x) >= absf(direction.y):
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(signf(direction.x), 1.0))
	else:
		draw_set_transform(Vector2.ZERO, direction.angle())
	# The red lamp flares for the last 0.4 s before a shot.
	var art := JAMMED if _jam > 0.0 else WARNING if _timer < 0.4 else IDLE
	draw_texture_rect(art, Rect2(-20, -22, 40, 40), false)
	draw_set_transform(Vector2.ZERO)
