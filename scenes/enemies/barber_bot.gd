class_name BarberBot
extends CharacterBody2D
## L6 (finale) boss: the runaway barber robot. Origin is at the feet.
## Loop: approach -> charge / aimed burst. The fight opens with a charge away from the
## friends into the gel by the corner ledge, so the first daze teaches the stomp.
## Ten health: phase 2 at 6, phase 3 at 3. Phase changes notify the arena controller.
## It can only be hurt while DAZED: a stomp on its head knob takes 2, a pompadour dash
## into it takes 1 (and it stays dazed, so both friends can score), a hair whip keeps it
## dizzy a second longer. It gets dazed by a parried scissor, by crashing at the end of a
## charge (longer into gel, which it smashes), and by water: a shower pouring on it shorts
## it out. Not dazed, every hit clangs off and throws the hitter back.
## Each state is a function that returns the next state, or `stay` to remain.

signal defeated
signal backup_called
signal phase_changed(number: int)

enum State { WALK, SHOOT, WINDUP, CHARGE, DAZED, HURT, DEAD }

const SIZE := Vector2(96, 128)
## The charge's damaging core is lower so a full jump (about 114 px) clears it.
## The upright running drawing keeps the same height; the jump window stays forgiving.
const CHARGE_HEIGHT := 72.0
const KNOB_HEIGHT := 40.0  # stomp zone on top of the head

@export var hp := 10
@export var walk_speed := 90.0
@export var walk_time := 1.6
## Stop approaching within this distance, keeping scissors readable without backsliding.
@export var keep_distance := 192.0
@export var shots := 3
@export var shot_gap := 0.5
## Every shot warns first, then stops tracking before release. No homing in flight.
const AIM_LOCK := 0.20
const AIM_WARNING := 0.65
const ACCELERATION := 600.0
const CHARGE_ACCELERATION := 2400.0
@export var windup_time := 0.7
@export var charge_speed := 560.0
@export var charge_timeout := 3.0
@export var crash_daze_time := 2.0
## Charging into a gel wall: it sticks in the gel (and smashes it) for longer.
@export var gel_daze_time := 4.0
@export var water_daze_time := 3.0
## After shorting out it shrugs off water for this long.
@export var water_proof_time := 6.0
## The fight's first move: a charge away from the friends into the near-side gel.
@export var opening_charge := true
## Long enough to carry your friend over on your head and launch them onto the knob.
@export var parry_daze_time := 4.0
@export var hurt_time := 0.8

var state := State.WALK
var facing := -1.0
var _t := 0.0
var _shots_left := 0
var _attack_index := 0
var _aim_target: Player
var _aim_point := Vector2.ZERO
var _aim_locked := false
var _knob: Area2D
var _max_hp := 10
var _bar: BossBar
var _animation_time := 0.0
var _pose_age := 0.0
var _last_pose := -1
var _gait_distance := 0.0
var _opening := false
var _started := false
var _water_proof := 0.0
var _clang_wait := 0.0
var _rammed_frames := {}   # player -> frame of the dash already counted
## The first daze shows "Jump on its head!" as well as the arrow.
var _teaching := false
var _taught := false


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Layers.ENEMIES
	collision_mask = Layers.WORLD
	Player.add_rect_shape(self, SIZE, Vector2(0, -SIZE.y / 2))
	_knob = Area2D.new()
	_knob.collision_layer = 0
	_knob.collision_mask = Layers.PLAYERS
	_knob.monitorable = false
	Player.add_rect_shape(_knob, Vector2(SIZE.x - 8, KNOB_HEIGHT), Vector2(0, -SIZE.y))
	add_child(_knob)
	_max_hp = hp
	_enter(State.WALK)


func _physics_process(delta: float) -> void:
	_animation_time += delta
	_pose_age = _pose_age + delta if state == _last_pose else 0.0
	_last_pose = state
	if _bar == null:
		# Made on the first tick, which only comes once its room is the current one.
		_bar = BossBar.new(self)
		add_child(_bar)
	velocity.y += 1800.0 * delta
	_t -= delta
	_clang_wait -= delta
	_water_proof -= delta
	if not _started:
		_started = true
		if opening_charge: _open_with_charge()
	_check_water()
	var next: State = state
	match state:
		State.WALK: next = _walk(delta)
		State.SHOOT: next = _shoot()
		State.WINDUP: next = _windup()
		State.CHARGE: next = _charge(delta)
		State.DAZED: next = _dazed()
		State.HURT: next = _hurt()
		State.DEAD: velocity.x = 0.0
	var before := position.x
	move_and_slide()
	if state in [State.WALK, State.CHARGE] and is_on_floor():
		_gait_distance += absf(position.x - before)
	if next != state:
		_enter(next)
	queue_redraw()


func _enter(new_state: State) -> void:
	if state == State.DAZED and new_state != State.DAZED and _teaching:
		_teaching = false
		_taught = true
	state = new_state
	_pose_age = 0.0
	if state != State.WALK and state != State.CHARGE:
		velocity.x = 0.0
	match state:
		State.WALK:
			_t = walk_time
		State.SHOOT:
			_shots_left = shots
			_prepare_aim()
		State.WINDUP:
			_t = windup_time
			if not _opening: _face_target()
		State.CHARGE:
			Sound.play("boss_charge", 0.0)
			_t = charge_timeout
		State.HURT:
			_t = hurt_time


# --- States -------------------------------------------------------------------

func _walk(delta: float) -> State:
	_face_target()
	var target := _nearest_player()
	var gap := absf(target.global_position.x - global_position.x) if target else keep_distance
	var desired := facing * walk_speed if gap > keep_distance + 32.0 else 0.0
	velocity.x = move_toward(velocity.x, desired, ACCELERATION * delta)
	_hurt_touching_players()
	if _t > 0.0:
		return State.WALK
	var attack: State = [State.WINDUP, State.SHOOT][_attack_index % 2]
	_attack_index += 1
	return attack


func _shoot() -> State:
	velocity.x = 0.0
	if not _aim_locked and _t <= AIM_LOCK:
		_aim_locked = true
	elif not _aim_locked and is_instance_valid(_aim_target) and _aim_target.alive:
		_aim_point = _aim_target.global_position
		if absf(_aim_point.x - global_position.x) > 4:
			facing = signf(_aim_point.x - global_position.x)
	if _t <= 0.0 and _shots_left > 0:
		_fire()
		_shots_left -= 1
		if _shots_left > 0:
			_prepare_aim()
		else:
			_t = 0.35
	if _shots_left == 0 and _t <= 0.0:
		return State.WALK
	return State.SHOOT


func _windup() -> State:
	velocity.x = 0.0
	return State.CHARGE if _t <= 0.0 else State.WINDUP


func _charge(delta: float) -> State:
	velocity.x = move_toward(velocity.x, facing * charge_speed, CHARGE_ACCELERATION * delta)
	_hurt_touching_players()
	if is_on_wall():
		_opening = false
		var gel := false
		for i in get_slide_collision_count():
			var wall := get_slide_collision(i).get_collider()
			if wall and wall.has_method("smash") and wall.has_method("is_solid") and wall.is_solid():
				wall.smash(true)
				gel = true
		daze(gel_daze_time if gel else crash_daze_time)
		Sound.play("boss_stomp", 0.05, -4.0)  # the crash into the wall
		return State.DAZED
	if _t <= 0.0:
		_opening = false
		return State.WALK
	return State.CHARGE


func _dazed() -> State:
	velocity.x = 0.0
	for body in _knob.get_overlapping_bodies():
		if body is Player and body.alive and body.velocity.y > 0.0:
			_stomped_by(body)
			return State.DEAD if hp <= 0 else State.HURT
	if hp <= 0:
		return State.DEAD
	return State.WALK if _t <= 0.0 else State.DAZED


func _hurt() -> State:
	velocity.x = 0.0
	return State.WALK if _t <= 0.0 else State.HURT


# --- Interactions -------------------------------------------------------------

func daze(seconds: float) -> void:
	if state == State.DEAD or state == State.HURT:
		return
	var was_dazed := state == State.DAZED
	if not was_dazed:
		Sound.play("boss_daze")
		if not _taught: _teaching = true
	state = State.DAZED
	_t = maxf(_t, seconds) if was_dazed else seconds
	velocity.x = 0.0


func is_dazed() -> bool:
	return state == State.DAZED


## A parried scissor (stun 3 s, golden 6 s) dazes it. Dazed: a pompadour dash hurts it, a
## whip keeps it dizzy longer. Anything else clangs off and throws the hitter back.
func take_hit(damage: int, stun_time: float = 0.0, _knockback := Vector2.ZERO) -> void:
	if state == State.DEAD:
		return
	if stun_time >= 2.0:
		daze(maxf(parry_daze_time, stun_time))  # a golden (hair-caught) scissor dazes longer
		return
	if state == State.DAZED:
		var rammer := _rammer()
		if damage > 0 and rammer:
			_rammed_by(rammer)
		elif damage == 0 and stun_time > 0.0:
			_t = minf(_t + 1.0, 6.0)   # the whip: dizzy a second longer
			ClangBurst.at(get_parent(), global_position + Vector2(0, -SIZE.y - 10), 0.6)
		return
	_clang()


## A dashing pompadour close by (the hit came from his dash, not a parry swing).
func _rammer() -> Player:
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and p.ability is Pompadour and p.ability.rammed_recently() \
				and absf(p.global_position.x - global_position.x) < SIZE.x / 2.0 + 60.0 \
				and _rammed_frames.get(p, -1) != p.ability.dash_started_frame():
			return p
	return null


func _rammed_by(player: Player) -> void:
	_rammed_frames[player] = player.ability.dash_started_frame()
	Sound.play("boss_stomp", 0.0, -3.0)
	ClangBurst.at(get_parent(), global_position + Vector2(signf(player.global_position.x - global_position.x) * SIZE.x * 0.4, -SIZE.y * 0.5), 1.0, Color("e8573f"))
	player.hit_stop(0.06)
	_lose(1)


## Not dizzy: the hit bounces off with a gold clang where it landed, and throws the
## nearest friend (the one who hit) back.
func _clang() -> void:
	if _clang_wait > 0.0: return
	var hitter: Player = null
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and absf(p.global_position.x - global_position.x) < SIZE.x / 2.0 + 90.0 \
				and (hitter == null or absf(p.global_position.x - global_position.x) < absf(hitter.global_position.x - global_position.x)):
			hitter = p
	if hitter == null: return
	_clang_wait = 0.3
	var side := signf(hitter.global_position.x - global_position.x)
	if side == 0.0: side = -facing
	Sound.play("parry", 0.0, -2.0)
	ClangBurst.at(get_parent(), Vector2(global_position.x + side * (SIZE.x / 2.0 + 4.0), clampf(hitter.global_position.y, global_position.y - SIZE.y + 16.0, global_position.y - 16.0)))
	if hitter.ability.has_method("cancel_dash"):
		hitter.ability.cancel_dash()
	if hitter.carried_by == null:
		hitter.velocity = Vector2(side * 420.0, -240.0)
		hitter.control_lock = 0.25


## Water on its circuits: a shower pouring on it dazes it (then it's waterproof a while).
func _check_water() -> void:
	if _water_proof > 0.0 or state in [State.DAZED, State.HURT, State.DEAD]:
		return
	var me := Rect2(global_position + Vector2(-SIZE.x / 2, -SIZE.y), SIZE)
	for shower: ShowerHead in get_tree().get_nodes_in_group("showers"):
		if shower.is_active() and shower.is_visible_in_tree() and shower.zone().intersects(me):
			_water_proof = water_proof_time
			daze(water_daze_time)
			ClangBurst.at(get_parent(), global_position + Vector2(0, -SIZE.y * 0.6), 1.2, Color("3d8fd6"))
			return


func _open_with_charge() -> void:
	var target := _nearest_player()
	facing = -signf(target.global_position.x - global_position.x) if target else 1.0
	if facing == 0.0: facing = 1.0
	_opening = true
	_enter(State.WINDUP)


func _stomped_by(player: Player) -> void:
	Sound.play("boss_stomp", 0.0)
	player.launch(96.0)
	player.make_invincible(1.2)
	player.hit_stop(0.08)
	ClangBurst.at(get_parent(), global_position + Vector2(0, -SIZE.y), 1.5)
	_lose(2)


func _lose(amount: int) -> void:
	var previous_phase := phase()
	hp = maxi(hp - amount, 0)
	if hp <= 0:
		collision_layer = 0
		Level.banner_for(self, "The assistant is down!", 2.0)
		defeated.emit()
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.8)
		tween.tween_callback(queue_free)
	elif phase() != previous_phase:
		if phase() == 2:
			Level.banner_for(self, "PHASE 2: valves + backup!", 1.8)
			backup_called.emit()
		else:
			_enrage()
		phase_changed.emit(phase())


## The last 30% of health: furious, with additional arena pressure.
func _enrage() -> void:
	Level.banner_for(self, "PHASE 3: it's furious - ring the bell!", 1.8)
	walk_speed *= 1.35
	charge_speed *= 1.2
	windup_time = 0.5
	shots = 5
	shot_gap = 0.40


func phase() -> int:
	if hp <= maxi(1, roundi(_max_hp * 0.3)): return 3
	if hp <= maxi(2, roundi(_max_hp * 0.6)): return 2
	return 1


func _fire() -> void:
	var scissor := Scissor.new()
	scissor.position = position + Vector2(facing * (SIZE.x / 2 + 16), -30)
	var offset := _aim_point - (get_parent() as Node2D).to_global(scissor.position)
	scissor.direction = offset.normalized() if offset.length() > 1.0 else Vector2(facing, 0)
	# Close shots get at least 0.6 seconds of flight, in addition to the warning.
	scissor.speed = minf(Scissor.SPEED * (1.15 if phase() == 3 else 1.0), maxf(1.0, offset.length() / 0.6))
	get_parent().add_child.call_deferred(scissor)


func _prepare_aim() -> void:
	var candidates: Array[Player] = []
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.alive: candidates.append(player)
	_aim_target = candidates[(shots - _shots_left) % candidates.size()] if not candidates.is_empty() else null
	_aim_point = _aim_target.global_position if is_instance_valid(_aim_target) else global_position + Vector2(facing * 250, -30)
	if absf(_aim_point.x - global_position.x) > 4:
		facing = signf(_aim_point.x - global_position.x)
	_aim_locked = false
	_t = maxf(AIM_WARNING - (0.1 if phase() == 3 else 0.0), shot_gap)


func _face_target() -> void:
	var target := _nearest_player()
	if target and absf(target.global_position.x - global_position.x) > 4.0:
		facing = signf(target.global_position.x - global_position.x)


func _nearest_player() -> Player:
	var best: Player = null
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and (best == null or absf(p.global_position.x - global_position.x) < absf(best.global_position.x - global_position.x)):
			best = p
	return best


func _hurt_touching_players() -> void:
	var h := CHARGE_HEIGHT if state == State.CHARGE else SIZE.y
	var me := Rect2(global_position + Vector2(-SIZE.x / 2, -h), Vector2(SIZE.x, h))
	for p: Player in get_tree().get_nodes_in_group("players"):
		var them := Rect2(p.global_position - Player.HALF_SIZE, Player.HALF_SIZE * 2.0)
		if p.alive and me.intersects(them):
			p.take_hit(1, 0.0, Vector2(signf(p.global_position.x - global_position.x) * 360.0, -300.0))


const Doodle := preload("res://scenes/enemies/assistant_doodle.gd")


func _draw() -> void:
	Doodle.paint(self, State.keys()[state].to_lower(), _animation_time, _pose_age, facing, absf(velocity.x) > 1.0, phase() == 3, _gait_distance)
	if state == State.SHOOT and _shots_left > 0:
		# The aim, in wax: a broken red line from the scissors to a loop round the target
		# (it stops wobbling once the aim is locked).
		var aim := to_local(_aim_point)
		var muzzle := Vector2(facing * (SIZE.x / 2 + 16), -30)
		var tint := Color("b8241c") if _aim_locked else Color("d23a2f", 0.8)
		var n := maxi(2, int(muzzle.distance_to(aim) / 22.0))
		for i in n:
			if i % 2 == 0:
				Crayon.line(self, muzzle.lerp(aim, float(i) / n), muzzle.lerp(aim, float(i + 1) / n), tint, 3.5)
		Crayon.loop(self, Rect2(aim - Vector2(26, 32), Vector2(52, 64)), tint, 3.5, 5, 1.85, 0.4 if _aim_locked else 1.0)
	var top := -SIZE.y
	if state == State.DAZED:
		# Dizzy: a gold loop round the knob and a bobbing arrow onto it.
		Crayon.loop(self, Rect2(-34, top - 14, 68, 40), Crayon.GOLD, 4.0, 7)
		var bob := sin(_animation_time * 6.0) * 6.0
		var tip := top - 20.0 + bob
		Crayon.line(self, Vector2(0, tip - 62), Vector2(1, tip), Crayon.INK, 6.0)
		Crayon.line(self, Vector2(-17, tip - 18), Vector2(1, tip), Crayon.INK, 6.0)
		Crayon.line(self, Vector2(18, tip - 17), Vector2(1, tip), Crayon.INK, 6.0)
		if _teaching:
			Crayon.letters(self, "Jump on its head!", Vector2(-62, top - 98), 24)


## Boss health bar at the top of the screen: name, phase and one red block per hair left.
class BossBar extends CanvasLayer:
	var boss: BarberBot
	var _panel: Control
	const FRAME := preload("res://assets/art/ui/hud/boss_bar.png")
	const FULL := preload("res://assets/art/ui/hud/boss_seg_full.png")
	const EMPTY := preload("res://assets/art/ui/hud/boss_seg_empty.png")

	func _init(b: BarberBot) -> void:
		boss = b
		layer = 12

	func _ready() -> void:
		visible = false
		_panel = Control.new()
		_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_panel.offset_left = -190
		_panel.offset_right = 190
		_panel.offset_top = 34
		_panel.offset_bottom = 84
		_panel.draw.connect(_draw_bar)
		add_child(_panel)

	func _process(_delta: float) -> void:
		visible = is_instance_valid(boss) and boss.hp > 0
		_panel.queue_redraw()

	func _draw_bar() -> void:
		var ink := Crayon.INK
		# Name and phase sit above the painted frame, one block per hit left inside it.
		_panel.draw_texture_rect(FRAME, Rect2(Vector2.ZERO, _panel.size), false)
		var font := UiTheme.heading_font()
		_panel.draw_string(font, Vector2(8, -4), "THE ASSISTANT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
		_panel.draw_string(font, Vector2(8, -4), "PHASE %d   %d/%d" % [boss.phase(), boss.hp, boss._max_hp], HORIZONTAL_ALIGNMENT_RIGHT, _panel.size.x - 16, 18, Color("b0306a"))
		var gap := 3.0
		var w := (_panel.size.x - 44 - (boss._max_hp - 1) * gap) / boss._max_hp
		for i in boss._max_hp:
			_panel.draw_texture_rect(FULL if i < boss.hp else EMPTY, Rect2(22 + i * (w + gap), _panel.size.y / 2.0 - 8, w, 16), false)
