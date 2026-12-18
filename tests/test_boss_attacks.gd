extends PlayBot
## The assistant's attacks and the rules for hurting it, on real projectiles and bodies:
## aimed bursts (warning, aim lock, straight flight, parryable), the charge, the opening
## charge into the gel, a crash into gel vs a bare wall, water shorting it out, and what
## happens to a hit when it is - and isn't - dazed. Its scissors never change a haircut.
const Finale := preload("res://scenes/levels/level_06.tscn")


func _run() -> void:
	await _aimed_burst()
	await _opening_charge()
	await _hits_when_not_dazed()
	await _hits_when_dazed()
	await _gel_and_water()
	finish()


func _boss_room(still := true) -> BarberBot:
	await load_level(Finale, 3)
	var boss: BarberBot = level.rooms[3].get_node("BarberBot")
	if still:
		boss._started = true   # no opening charge
		boss.process_mode = Node.PROCESS_MODE_DISABLED
	return boss


func _aimed_burst() -> void:
	var boss := await _boss_room()
	for player in [p1, p2]: player.make_invincible(30)
	boss._enter(BarberBot.State.SHOOT)
	boss._aim_target = p1
	boss._t = 0.4
	p1.global_position += Vector2(0, -150)
	boss._shoot()
	check(boss._aim_point.is_equal_approx(p1.global_position), "burst follows an elevated player during the warning")
	boss._t = 0.19
	boss._shoot()
	var locked := boss._aim_point
	p1.global_position += Vector2(130, 0)
	boss._shoot()
	check(boss._aim_locked and boss._aim_point == locked, "aim freezes before release, leaving a dodge window")
	var before := get_nodes_in_group("scissors").size()
	boss._t = 0
	boss._shoot()
	await _ticks(2)
	var projectiles := get_nodes_in_group("scissors")
	check(projectiles.size() == before + 1, "one aimed scissor is released per warning")
	var shot: Scissor = projectiles[-1]
	var direction := shot.direction
	check(direction.y < -0.1, "aimed burst can shoot upward towards a shelf")
	check(not shot.restyles, "its scissors never change a haircut")
	p1.global_position += Vector2(200, 80)
	await _ticks(8)
	check(is_instance_valid(shot) and shot.direction == direction, "released scissors fly straight and never chase a dodge")
	if is_instance_valid(shot):
		shot.deflect()
		check(shot.deflected and shot.direction.is_equal_approx(-direction), "angled shots remain parryable")
	boss.velocity.x = 0
	boss.facing = 1
	boss._charge(1.0 / 60)
	check(boss.velocity.x > 0 and boss.velocity.x < boss.charge_speed, "charge accelerates into the run instead of instantly sliding at full speed")
	boss.daze(2)
	check(boss.velocity.x == 0, "a crash immediately stops the boss during the counterattack window")
	check(not BarberBot.State.keys().has("RAIN"), "no snips falling from above any more: only its aimed scissors")


## The fight opens with a charge away from the friends, into the gel by the right ledge.
func _opening_charge() -> void:
	var boss := await _boss_room(false)
	var gel: BreakableWall = level.rooms[3].get_node("GelRight")
	check(await wait_until(func(): return boss.state == BarberBot.State.WINDUP and boss.facing > 0.0, 30), "it opens by winding up to charge away from the friends")
	check(await wait_until(func(): return boss.state == BarberBot.State.DAZED, 180), "the opening charge ends in a crash")
	check(not gel.is_solid(), "it smashed the gel by the ledge")
	check(boss._teaching, "the first daze shows how to hurt it")
	await wait_until(func(): return boss.state != BarberBot.State.DAZED, 400)
	boss.daze(2.0)
	check(not boss._teaching, "only the first daze carries the words")


## Standing still but solid (a disabled body leaves the physics world): no walk, no attacks.
func _hold_still(boss: BarberBot) -> void:
	boss.walk_speed = 0.0
	boss.walk_time = 999.0
	boss._enter(BarberBot.State.WALK)
	boss.process_mode = Node.PROCESS_MODE_INHERIT


## Not dazed: hits clang off with a burst and throw the hitter back; no damage.
func _hits_when_not_dazed() -> void:
	var boss := await _boss_room()
	var room := level.rooms[3]
	_hold_still(boss)
	for p in [p1, p2]: p.make_invincible(60)
	boss.position = Vector2(712, 480)
	p2.global_position = room.global_position + Vector2(600, 458)
	await _ticks(5)
	_face(p2, boss.global_position.x)
	await tap(p2, "skill")
	await _ticks(3)
	check(boss.hp == 10, "a dash bounces off while it isn't dizzy")
	check(room.get_children().any(func(n): return n is ClangBurst), "a gold clang where the hit landed")
	check(p2.velocity.x < 0.0 or p2.global_position.x < room.global_position.x + 630, "and the dasher is thrown back")
	await _ticks(30)
	p1.global_position = room.global_position + Vector2(640, 458)
	await _ticks(5)
	_face(p1, boss.global_position.x)
	await tap(p1, "attack")
	await _ticks(3)
	check(boss.state != BarberBot.State.DAZED and boss.hp == 10, "a whip only clangs off too")


## Dazed: a dash takes 1 and keeps it dizzy, a whip keeps it dizzy longer, a stomp takes 2.
func _hits_when_dazed() -> void:
	var boss := await _boss_room()
	var room := level.rooms[3]
	for p in [p1, p2]: p.make_invincible(60)
	boss.position = Vector2(712, 480)
	_hold_still(boss)
	boss.daze(4.0)
	p2.global_position = room.global_position + Vector2(600, 458)
	await _ticks(5)
	_face(p2, boss.global_position.x)
	await tap(p2, "skill")
	await _ticks(10)
	check(boss.hp == 9 and boss.state == BarberBot.State.DAZED, "a dash into the dazed robot takes 1, and it stays dazed")
	await _ticks(30)
	_face(p2, boss.global_position.x)
	await tap(p2, "skill")
	await _ticks(10)
	check(boss.hp == 8, "each dash counts once (hp %d)" % boss.hp)
	var left := boss._t
	p1.global_position = room.global_position + Vector2(640, 458)
	await _ticks(2)
	_face(p1, boss.global_position.x)
	await tap(p1, "attack")
	await _ticks(3)
	check(boss._t > left + 0.5, "a whip keeps it dizzy longer")
	p1.global_position = boss.global_position + Vector2(0, -BarberBot.SIZE.y - 80)
	p1.velocity = Vector2.ZERO
	check(await wait_until(func(): return boss.hp == 6, 90), "then a stomp takes 2 more")


## A charge into gel sticks longer than into a bare wall; a pouring shower shorts it out.
func _gel_and_water() -> void:
	var boss := await _boss_room()
	var room := level.rooms[3]
	for p in [p1, p2]: p.make_invincible(60)
	p1.global_position = room.global_position + Vector2(860, 362)
	p2.global_position = room.global_position + Vector2(900, 362)
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	boss.position = Vector2(400, 480)
	boss.facing = -1
	boss._enter(BarberBot.State.CHARGE)
	check(await wait_until(func(): return boss.state == BarberBot.State.DAZED, 120), "a charge into the left gel stops it")
	check(boss._t > boss.crash_daze_time, "stuck in gel it stays dizzy longer than after a bare crash")
	check(not (room.get_node("GelLeft") as BreakableWall).is_solid(), "and the gel is smashed")
	await wait_until(func(): return boss.state == BarberBot.State.WALK, 400)
	# Water: the left lane's shower pours on it.
	var encounter = room.get_node("Encounter")
	boss.position = Vector2(240, 480)
	boss._enter(BarberBot.State.WALK)
	boss._water_proof = 0.0
	encounter.showers[0].pour(2.0)
	await _ticks(3)
	check(boss.state == BarberBot.State.DAZED, "water from a shower shorts it out")
	check(boss._water_proof > 0.0, "then it shrugs off water for a while")
