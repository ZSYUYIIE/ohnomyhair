class_name ClipperBot
extends CharacterBody2D
## Melee enemy: PATROL -> STUNNED -> DEAD. Touching it hurts unless it's stunned.
## Origin is at the feet.

const SIZE := Vector2(28, 24)

@export var speed := 100.0
@export var patrol_range := 96.0
@export var hp := 2
## Boss reinforcements land on the corner shelves, then walk off onto the floor.
@export var use_platforms := false

var direction := 1.0
var stun := 0.0
var _start_x := 0.0
var _landed := false


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD | (Layers.PLATFORMS if use_platforms else 0)
	Player.add_rect_shape(self, SIZE, Vector2(0, -SIZE.y / 2))
	_start_x = global_position.x


func _physics_process(delta: float) -> void:
	velocity.y += 1800.0 * delta
	if stun > 0.0:
		stun -= delta
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	elif use_platforms and not _landed:
		# Fall into the announced shelf slot before beginning the full-width patrol.
		velocity.x = 0.0
	else:
		if global_position.x > _start_x + patrol_range:
			direction = -1.0
		elif global_position.x < _start_x - patrol_range:
			direction = 1.0
		velocity.x = direction * speed
		_hurt_touching_players()
	move_and_slide()
	if is_on_floor(): _landed = true
	if is_on_wall() and stun <= 0.0:
		direction *= -1.0
	queue_redraw()


func _hurt_touching_players() -> void:
	var me := Rect2(global_position + Vector2(-SIZE.x / 2, -SIZE.y), SIZE)
	for p: Player in get_tree().get_nodes_in_group("players"):
		var them := Rect2(p.global_position - Player.HALF_SIZE, Player.HALF_SIZE * 2.0)
		if p.alive and me.intersects(them):
			p.take_hit(1, 0.0, Vector2(signf(p.global_position.x - global_position.x) * 320.0, -280.0))


func take_hit(damage: int, stun_time: float = 0.0, knockback := Vector2.ZERO) -> void:
	hp -= damage
	stun = maxf(stun, stun_time)
	if knockback != Vector2.ZERO:
		velocity = knockback
	if hp <= 0:
		Sound.play("robot_break")
		queue_free()


const WALK := preload("res://assets/art/enemies/clipper/walk.png")
const STUNNED := preload("res://assets/art/enemies/clipper/stunned.png")
const FRAME := Vector2(96, 72)  # painted at 2x, feet on the bottom edge
const STEP := 9.0  # px walked per frame


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(direction, 1.0))
	var at := Rect2(-FRAME.x / 4.0, -FRAME.y / 2.0, FRAME.x / 2.0, FRAME.y / 2.0)
	if stun > 0.0:
		draw_texture_rect(STUNNED, at, false)
	else:
		var frames := int(WALK.get_width() / FRAME.x)
		var frame := posmod(floori(global_position.x * direction / STEP), frames)
		draw_texture_rect_region(WALK, at, Rect2(Vector2(frame * FRAME.x, 0), FRAME))
	draw_set_transform(Vector2.ZERO)
