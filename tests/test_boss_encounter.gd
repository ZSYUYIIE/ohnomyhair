extends PlayBot
## The finale's arena, phase by phase: what each phase switches on (valves, the bell,
## backup robots), the tonic pair each phase opens with, the valve water shorting the
## robot out, the bell stopping it, backup robots and the dye gutters, victory and retry.
const Finale := preload("res://scenes/levels/level_06.tscn")

func _run() -> void:
	await load_level(Finale, 3)
	var room := level.rooms[3]
	var boss: BarberBot = room.get_node("BarberBot")
	var arena: WaveArena = room.get_node("Backup")
	var encounter = room.get_node("Encounter")
	boss._started = true
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	for p in [p1, p2]: p.make_invincible(240)
	var valves: Array = encounter.valves
	var bell: HitSwitch = room.get_node("CeilingBell")
	check(boss.hp == 10 and boss.phase() == 1, "boss starts with ten health in phase 1")
	check(arena.robots_left() == 0 and encounter.showers.all(func(s): return not s.is_active()), "phase 1 has neither backup nor running showers")
	check(valves.size() == 2 and valves.all(func(v): return not v.enabled), "phase 1: the valves on the ledges are off")
	check(not bell.visible, "phase 1: no bell yet")
	check(room.get_node("Hint7").text.contains("head"), "phase 1's hint says how to hurt it")
	var phases: Array[int] = []
	boss.phase_changed.connect(func(number): phases.append(number))
	_hit(boss)
	check(boss.hp == 8 and boss.phase() == 1 and phases.is_empty(), "a stomp takes 2, still phase 1")
	_hit(boss)
	check(boss.hp == 6 and boss.phase() == 2 and phases == [2], "health 6 triggers phase 2 exactly once")
	check(valves.all(func(v): return v.enabled), "phase 2 switches the valves on")
	check(encounter.tonics.size() == 2, "phase 2 opens with a pair of tonics")
	check(arena._warning.size() == 3 and arena.robots_left() == 0, "all three backup slots warn before robots fall")
	await _ticks(56)
	check(arena.robots_left() == 3, "three phase-2 reinforcements arrive after the warning")
	var left: ClipperBot = arena.robots[0]
	check(await wait_until(func(): return left.is_on_floor() and left.position.y < 422, 90), "left minion physically lands on the corner ledge")
	# Patrols turn at the gutters' edges instead of walking into the dye.
	await _ticks(400)
	check(arena.robots_left() == 3, "backup robots on patrol never walk into the dye gutters")
	p1.global_position = left.global_position + Vector2(0, -22)
	p1.hp = 3
	p1._invincible = 0
	await _ticks(2)
	check(p1.hp == 2, "a roaming minion damages a player through real contact")
	p1.make_invincible(240)
	p1.hp = 3
	p1.global_position = room.global_position + Vector2(330, 458)

	# A valve: pompadour's dash on the left ledge pours the left lane's shower.
	for bot in arena.robots: bot.queue_free()
	await _ticks(2)
	p2.global_position = room.global_position + Vector2(110, 362)
	await _ticks(5)
	_face(p2, room.global_position.x)
	await tap(p2, "skill")
	await _ticks(3)
	check(encounter.showers[0].is_active() and not encounter.showers[1].is_active(), "dashing the left valve pours the left lane's shower")
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	boss.position = Vector2(240, 480)
	boss._enter(BarberBot.State.WALK)
	await _ticks(3)
	check(boss.state == BarberBot.State.DAZED, "the water shorts the robot out")
	await _ticks(200)
	check(not encounter.showers[0].is_active(), "the shower stops after a couple of seconds")
	await tap(p2, "skill")
	await _ticks(3)
	check(not encounter.showers[0].is_active(), "the valve rests a while before it turns again")
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	boss._enter(BarberBot.State.WALK)

	_hit(boss)
	check(boss.hp == 4 and boss.phase() == 2 and phases == [2], "phase 2 lasts down to four health")
	_hit(boss)
	check(boss.hp == 2 and boss.phase() == 3 and phases == [2, 3] and boss.shots == 5, "health 3 or less starts the furious phase exactly once")
	check(arena.wave == 1, "phase 3 requests the larger wave")
	check(encounter.tonics.filter(func(t): return is_instance_valid(t)).size() == 4, "phase 3 opens with two more tonics")
	check(bell.visible and not bell.pressed, "phase 3 hangs the bell up")
	# The bell: a tossed scissor rings it and the robot stops to listen.
	boss._enter(BarberBot.State.WALK)
	var s := Scissor.new()
	room.add_child(s)
	s.global_position = bell.global_position + Vector2(0, 60)
	s.deflect()
	s.toss(bell.global_position.x)   # what twin-tails does with a caught scissor
	await _ticks(20)
	check(bell.pressed and boss.state == BarberBot.State.DAZED, "ringing the bell stops the robot dead")
	await _ticks(int(encounter.BELL_REARM * 60) + 10)
	check(not bell.pressed, "the bell hangs up again a while later")

	# Tonics: one heart each, left for whoever needs it.
	var tonic: GrowthTonic = encounter.tonics.filter(func(t): return is_instance_valid(t))[0]
	p1.hp = 2
	p2.global_position = tonic.global_position
	await _ticks(4)
	check(is_instance_valid(tonic), "a full-health friend leaves the tonic for the hurt player")
	p1.global_position = tonic.global_position
	await _ticks(4)
	check(p1.hp == 3 and not is_instance_valid(tonic), "collecting a tonic restores exactly one heart and consumes it")

	await _ticks(60)
	for hit in 2: _hit(boss)
	await _ticks(3)
	check(room.get_node("BossDoor").is_open and arena.robots_left() == 0 and arena._warning.is_empty(), "victory opens the door and scraps living/pending reinforcements")
	check(encounter.showers.all(func(sh): return not sh.is_active()) and encounter._stopped and valves.all(func(v): return not v.enabled), "victory shuts the water and the valves off")
	level.restart_room()
	await _ticks(5)
	var fresh_boss: BarberBot = level.rooms[3].get_node("BarberBot")
	var fresh_encounter = level.rooms[3].get_node("Encounter")
	check(fresh_boss.hp == 10 and fresh_encounter.tonics.is_empty() and not fresh_encounter._stopped, "room retry restores ten boss health and the arena")
	finish()

func _hit(boss: BarberBot) -> void:
	boss._stomped_by(p2)
	# Direct unit hits should not stack real-time hit-stop timers in fixed-fps trials.
	Engine.time_scale = 1.0
