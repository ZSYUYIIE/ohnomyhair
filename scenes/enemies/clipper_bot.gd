class_name ClipperBot
extends CharacterBody2D
## Melee enemy: PATROL -> STUNNED -> DEAD. Touching it hurts unless it's stunned; after a
## cut it reels back dazed for RECOIL_STUN, so it never cuts the same friend twice in a row.
## Origin is at the feet.
## hunt: instead of patrolling it walks toward the nearest friend, hops up onto a ledge
##   a friend stands on (one-way shelves included), and never walks off into hair dye.
## armored: a helmet. Hits that would damage it only shove it back (into the dye, maybe);
##   a stunning hit with no damage (the hair whip) knocks the helmet askew, and while it
##   is stunned like that the next damaging hit scraps it.

const SIZE := Vector2(28, 24)

@export var speed := 100.0
@export var patrol_range := 96.0
@export var hp := 2
## Boss reinforcements land on the corner shelves, then walk off onto the floor.
@export var use_platforms := false
@export var hunt := false
@export var armored := false
## A hunter's hop: about three tiles up.
const HOP := 640.0
## After cutting a friend it reels back and stands dazed this long.
const RECOIL_STUN := 0.8

var direction := 1.0
var stun := 0.0
var _start_x := 0.0
var _landed := false
## Armored: a whip has knocked the helmet askew (until the stun wears off).
var _dazed := false
var _drop_left := 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD | (Layers.PLATFORMS if use_platforms or hunt else 0)
	Player.add_rect_shape(self, SIZE, Vector2(0, -SIZE.y / 2))
	_start_x = global_position.x


func _physics_process(delta: float) -> void:
	velocity.y += 1800.0 * delta
	if stun > 0.0:
		stun -= delta
		if stun <= 0.0: _dazed = false
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	elif use_platforms and not _landed:
		# Fall into the announced shelf slot before beginning the full-width patrol.
		velocity.x = 0.0
	elif hunt:
		_hunt()
		_hurt_touching_players()
	else:
		if global_position.x > _start_x + patrol_range:
			direction = -1.0
		elif global_position.x < _start_x - patrol_range:
			direction = 1.0
		if is_on_floor() and _dye_ahead():
			direction *= -1.0   # a patrol turns at the dye's edge too
		velocity.x = direction * speed
		_hurt_touching_players()
	move_and_slide()
	if is_on_floor(): _landed = true
	if is_on_wall() and stun <= 0.0 and not hunt:
		direction *= -1.0
	queue_redraw()


## Walk toward the nearest friend; hop up to them; stop at a ledge over dye.
func _hunt() -> void:
	var target: Player = null
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and (target == null or global_position.distance_to(p.global_position) < global_position.distance_to(target.global_position)):
			target = p
	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 30.0)
		return
	var dx := target.global_position.x - global_position.x
	var feet := target.global_position.y + Player.HALF_SIZE.y
	if absf(dx) > 6.0: direction = signf(dx)
	velocity.x = direction * speed if absf(dx) > 6.0 else 0.0
	if _drop_left > 0.0:
		_drop_left -= get_physics_process_delta_time()
		if _drop_left <= 0.0: set_collision_mask_value(8, true)
	if not is_on_floor():
		# In the air it never steers out over the dye (a friend up on a shelf above the pit
		# used to lure hunters off the rim).
		if _over_dye(global_position.x + direction * (SIZE.x * 0.5 + 6.0)):
			velocity.x = 0.0
		return
	var above := feet < global_position.y - 40.0
	var below := feet > global_position.y + 40.0
	if above and (absf(dx) < 3.0 * 32.0 or is_on_wall()) and not _hop_meets_dye():
		velocity.y = -HOP
	elif below and absf(dx) < 2.0 * 32.0 and _drop_left <= 0.0:
		# Down through a one-way shelf (Layers.PLATFORMS is bit 8).
		set_collision_mask_value(8, false)
		_drop_left = 0.3
	elif _dye_ahead():
		velocity.x = 0.0


## A hop carries it about two tiles forward: true if any of that lands over dye.
func _hop_meets_dye() -> bool:
	for step in [SIZE.x * 0.5 + 6.0, 40.0, 64.0, 88.0]:
		if _over_dye(global_position.x + direction * step):
			return true
	return false


## True when, straight down from x (at its feet's height), dye comes before any floor.
func _over_dye(x: float) -> bool:
	var from := Vector2(x, global_position.y - 6.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 640), collision_mask)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	var floor_y: float = hit.position.y if not hit.is_empty() else INF
	for pool in get_tree().get_nodes_in_group("dye_pools"):
		var r := Rect2(pool.global_position, pool.size)
		if x >= r.position.x - 4.0 and x <= r.end.x + 4.0 and r.position.y > from.y and r.position.y <= floor_y + 2.0:
			return true
	return false


## True when the next step forward has no floor under it and hair dye somewhere below.
func _dye_ahead() -> bool:
	var ahead := global_position + Vector2(direction * (SIZE.x * 0.5 + 6.0), 0.0)
	var space := get_world_2d().direct_space_state
	# From just above the feet, so it meets a one-way shelf's top instead of starting inside it.
	var ray := PhysicsRayQueryParameters2D.create(ahead + Vector2(0, -6), ahead + Vector2(0, 14), collision_mask)
	if not space.intersect_ray(ray).is_empty(): return false
	for pool in get_tree().get_nodes_in_group("dye_pools"):
		var r := Rect2(pool.global_position, pool.size)
		if ahead.x >= r.position.x - 4.0 and ahead.x <= r.end.x + 4.0 and r.position.y > global_position.y - 4.0:
			return true
	return false


## Hair dye: scrapped.
func die() -> void:
	Sound.play("robot_break")
	queue_free()


func _hurt_touching_players() -> void:
	var me := Rect2(global_position + Vector2(-SIZE.x / 2, -SIZE.y), SIZE)
	for p: Player in get_tree().get_nodes_in_group("players"):
		var them := Rect2(p.global_position - Player.HALF_SIZE, Player.HALF_SIZE * 2.0)
		if p.alive and me.intersects(them):
			var away := signf(p.global_position.x - global_position.x)
			var hearts := p.hp
			p.take_hit(1, 0.0, Vector2(away * 320.0, -280.0))
			if p.hp < hearts:
				# It bumps back and stands dazed a moment: no second cut as you land.
				stun = maxf(stun, RECOIL_STUN)
				velocity.x = -away * 180.0
				return


func take_hit(damage: int, stun_time: float = 0.0, knockback := Vector2.ZERO) -> void:
	if armored and damage > 0 and not _dazed:
		# The helmet takes it: shoved back, no harm done.
		Sound.play("parry", 0.0, -4.0)
		velocity = Vector2(knockback.x * 1.6, minf(knockback.y, -200.0)) if knockback != Vector2.ZERO else velocity
		stun = maxf(stun, 0.25)
		return
	if armored and damage == 0 and stun_time > 0.0:
		_dazed = true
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
	if armored:
		# A steel helmet on its head; knocked askew while a whip has it dazed.
		var tilt := 0.5 if _dazed else 0.0
		draw_set_transform(Vector2(2, -30 + (4 if _dazed else 0)), tilt, Vector2(direction, 1.0))
		var dome := PackedVector2Array()
		for i in 13: dome.append(Vector2(cos(PI + i * PI / 12.0) * 15.0, sin(PI + i * PI / 12.0) * 11.0))
		draw_colored_polygon(dome, Color("aeb3bf"))
		for i in 12: Crayon.line(self, dome[i], dome[i + 1], Color("4a4552"), 2.5)
		Crayon.line(self, Vector2(-17, 0), Vector2(17, 0), Color("4a4552"), 3.0)
	draw_set_transform(Vector2.ZERO)
