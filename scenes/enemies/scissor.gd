class_name Scissor
extends Area2D
## Projectile from turrets and the barber bot. Hurts players; after a parry it switches
## to player_attack and can hit enemies and service bells.

const SPEED := 240.0
const DEFLECT_SPEED_MULTIPLIER := 1.5
const DAMAGE := 1

var direction := Vector2.LEFT
var speed := SPEED
var deflected := false
## Tossed up by twin-tails after a Hair Catch: flies straight up, twice as fast.
var golden := false
## Twin-tails holding it in her pigtails (Hair Catch), or null.
var holder: Player = null
## Only Tony's scissors restyle a player, and only after an unblocked damaging hit.
var restyles := false


func _ready() -> void:
	add_to_group("scissors")
	collision_layer = Layers.ENEMY_ATTACK
	collision_mask = Layers.WORLD | Layers.PLAYERS
	Player.add_rect_shape(self, Vector2(20, 8), Vector2.ZERO)
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if holder:
		if not is_instance_valid(holder) or not holder.alive:
			queue_free()
			return
		global_position = holder.global_position + Vector2(0, -Player.HALF_SIZE.y - 26)
		rotation += delta * 18.0
		return
	position += direction * speed * delta


func deflect() -> void:
	Sound.play("parry")
	deflected = true
	direction = -direction
	speed *= DEFLECT_SPEED_MULTIPLIER
	rotation = direction.angle()
	collision_layer = Layers.PLAYER_ATTACK
	collision_mask = Layers.WORLD | Layers.ENEMIES | Layers.INTERACTABLES
	queue_redraw()


func redirect(new_direction: Vector2, at: Vector2) -> void:
	direction = new_direction
	global_position = at
	rotation = direction.angle()


## Combo "Hair Catch": twin-tails' open pigtails grab a parried scissor and hold it.
## Held scissors don't hit anything until tossed.
func catch_by(p: Player) -> void:
	Sound.play("catch")
	holder = p
	set_deferred("monitoring", false)


## Twin-tails lets go: the scissor shoots straight up from `at_x`, golden.
func toss(at_x: float) -> void:
	Sound.play("toss")
	holder = null
	set_deferred("monitoring", true)
	golden = true
	direction = Vector2.UP
	speed = SPEED * 2.0
	global_position.x = at_x
	rotation = direction.angle()
	queue_redraw()


func return_from_afro(facing: float) -> void:
	holder = null
	golden = true
	deflected = true
	restyles = false
	direction = Vector2(facing, 0)
	speed = SPEED * 2
	rotation = direction.angle()
	global_position += Vector2(facing * 42, 0)
	set_deferred("monitoring", true)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body.has_method("take_hit"):
		if golden:
			body.take_hit(DAMAGE * 2, 6.0)
		elif deflected:
			body.take_hit(DAMAGE, 3.0)
		else:
			var hp_before: int = body.hp if body is Player else 0
			body.take_hit(DAMAGE, 0.0, Vector2(signf(direction.x) * 280.0, -240.0))
			if restyles and body is Player and body.alive and body.hp < hp_before:
				body.restyle_next.call_deferred()
		queue_free()
		return
	_stick()


## Into a wall or a gel curtain: it stays there a moment, quivering, then fades, so it is
## plain where it went. Nothing can touch it any more.
var _stuck := 0.0
func _stick() -> void:
	if _stuck > 0.0: return
	_stuck = 0.001
	remove_from_group("scissors")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	set_physics_process(false)
	Sound.play("land", 0.05, -10.0)
	var fade := create_tween()
	fade.tween_interval(0.35)
	fade.tween_property(self, "modulate:a", 0.0, 0.3)
	fade.tween_callback(queue_free)


func _on_area_entered(area: Area2D) -> void:
	if deflected and area.has_method("on_scissor"):
		area.on_scissor(self)


## Drawn, not a sprite: a 52 px crayon pair that snips as it flies, so it reads as
## scissors at a glance (the hitbox stays the tuned 20 x 8).
const LENGTH := 52.0
const RED := preload("res://assets/art/enemies/scissor/red.png")
const BLUE := preload("res://assets/art/enemies/scissor/blue.png")
const GOLD := preload("res://assets/art/enemies/scissor/gold.png")
var _snip := 0.0


func _process(delta: float) -> void:
	if _stuck > 0.0:
		_stuck += delta
		rotation = direction.angle() + sin(_stuck * 70.0) * 0.12 * maxf(0.0, 1.0 - _stuck * 2.5)
	else:
		_snip += delta
	queue_redraw()


func _draw() -> void:
	if _stuck > 0.0:
		# A little crayon burst where the tip went in.
		for i in 5:
			var ray := Vector2.from_angle(PI * 0.5 + (i - 2) * 0.55) * (1.0 + _stuck * 30.0)
			Crayon.line(self, Vector2(26, 0) + ray * 8.0, Vector2(26, 0) + ray * 15.0, Color(Crayon.GOLD, maxf(0.0, 1.0 - _stuck * 3.0)), 2.2)
	elif not holder:
		# Speed lines trail behind the finger loops.
		for i in 3:
			var y := (i - 1) * 7.0
			Crayon.line(self, Vector2(-LENGTH * 0.62 - i * 4.0, y), Vector2(-LENGTH * 0.95 - i * 6.0, y), Color(Crayon.INK, 0.45), 1.6)
	var art: Texture2D = GOLD if golden else BLUE if deflected else RED
	var frame := int(_snip * 8.0) % 2  # open, closed
	draw_texture_rect_region(art, Rect2(-26, -13, 52, 26), Rect2(frame * 104, 0, 104, 52))
	if golden: Crayon.loop(self, Rect2(-28, -18, 56, 36), Crayon.GOLD, 2.0)
