extends PlayBot
## Bot playthrough of L6 (the finale; it was L4): parry + carry under fire, the chapters' exam
## room (gel curtain, robot, hair catch, launch, timed lever), three waves of robots, and the
## barber-bot boss (with its phases).
## Exits non-zero if any step fails.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_level_06.gd

const LevelScene := preload("res://scenes/levels/level_06.tscn")


func _run() -> void:
	await load_level(LevelScene)
	await _room_1()
	if failed == 0:
		await _room_2()
	if failed == 0:
		await _room_3()
	if failed == 0:
		await _room_4()
	begin_counter_checks()  # unit checks put players in harm's way on purpose
	if failed == 0:
		await _rush_unit_checks()
	if failed == 0:
		await _boss_unit_checks()
	finish()


func _room_1() -> void:
	var room := level.get_node("Rooms/Room1")
	var o: float = room.global_position.x
	var turret: ScissorTurret = room.get_node("Turret")
	var iron: HotIron = room.get_node("FlatIron")
	# The flat iron covers x=4-5 of the start floor: cross it right after it cools.
	await _cross_when_cold(p2, iron, o + 7.9 * TILE)
	check(p2.alive, "R1: P2 crosses the flat iron between heats")
	check(await parry_next_scissor(p2, 400), "R1: P2 parries a turret scissor on the ledge")
	check(await wait_until(func(): return turret._jam > 0.0, 240), "R1: the parried scissor jams the turret")

	await _cross_when_cold(p1, iron, o + 6.8 * TILE)
	check(p1.alive, "R1: P1 crosses the flat iron too")
	check(await wait_for_clear_window(p2, turret, 1200), "R1: P2 keeps parrying until the turret is jammed and the air is clear")
	# Grab works from beside, never from on top of each other: step next to P2 first
	# (the hop onto the ledge can land P1 on P2's head).
	# (A scissor can shove him back to the ledge's left end: he steps to its lip first.)
	await walk_to(p2, o + 8.3 * TILE, 120, false)
	await walk_to(p1, p2.global_position.x - 30.0)
	check(p1.global_position.y < 11 * TILE, "R1: twin-tails is up on the 3-high take-off ledge")
	check(await grab(p1, p2), "R1: twin-tails grabs pompadour on the ledge")
	check(await glide_jump(p1, o + 9 * TILE - 4, o + 21.5 * TILE, false), "R1: carry over the 11-tile pool while the turret is jammed")
	hold(p1, "skill", false)
	await _ticks(10)
	check(p1.alive and p2.alive, "R1: both land alive")

	var bot: ClipperBot = room.get_node("ClipperBot")
	# Her whip stuns it first, so its blades can't shove him into the iron by the door:
	# she waits just outside its beat and whips as it comes; he dashes from behind her.
	await walk_to(p2, o + 20.4 * TILE, 120, false)
	await walk_to(p1, o + 21.6 * TILE, 120, false)
	for attempt in 8:
		if not is_instance_valid(bot): break
		_face(p1, o + 40 * TILE)
		if not await wait_until(func(): return not is_instance_valid(bot) or (bot.stun <= 0.0 and bot.global_position.x - p1.global_position.x < 56.0), 300): continue
		if not is_instance_valid(bot): break
		await tap(p1, "attack")
		await _ticks(2)
		if is_instance_valid(bot) and bot.stun > 0.0:
			_face(p2, bot.global_position.x)
			await tap(p2, "skill")
			await _ticks(30)
			await walk_to(p2, o + 20.4 * TILE, 60, false)
	check(not is_instance_valid(bot), "R1: twin-tails whips the clipper bot, pompadour's dash takes it out")
	# One more flat iron in front of the exit.
	var exit_iron: HotIron = room.get_node("ExitIron")
	await walk_to(p2, o + 25.5 * TILE)
	await _cross_when_cold(p2, exit_iron, o + 30.5 * TILE)
	await walk_to(p1, o + 25.5 * TILE)
	await _cross_when_cold(p1, exit_iron, o + 29.5 * TILE)
	check(p1.alive and p2.alive, "R1: both cross the iron by the door between heats")
	check(await wait_until(func(): return level.room_index == 1 and not level._busy, 240), "R1: both in the exit pans to the next room")


func _room_2() -> void:
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	check(not room.has_node("HairSwapChair") and p1.ability is TwinTails and p2.ability is Pompadour, "R2: no barber's chair, both keep their own haircuts")
	# The gel curtain grows back: P1 follows right behind P2's dash.
	var curtain: BreakableWall = room.get_node("GelCurtain")
	check(curtain.global_position.x + curtain.size.x <= o + 15 * TILE, "R2: two tiles of floor between the gel curtain and the parry spot")
	await walk_to(p2, o + 13 * TILE - 20)
	await walk_to(p1, o + 11 * TILE)
	await tap(p2, "skill")
	await _ticks(4)
	check(curtain._broken, "R2: pompadour's dash opens the gel curtain")
	await walk_to(p1, o + 15.5 * TILE)
	check(p1.global_position.x > o + 15 * TILE, "R2: twin-tails gets through before the gel grows back")
	await walk_to(p2, o + 17 * TILE)

	# Hair catch: P2 parries, P1 catches in the trench and tosses.
	var dispenser: ScissorTurret = room.get_node("Dispenser")
	var bell: HitSwitch = room.get_node("Bell")
	await walk_to(p2, o + 18 * TILE)
	await guard_until(p2, func(): return dispenser._jam > 2.0, 900)
	# She has to get past him: a running jump over his head, then down into the trench.
	await walk_to(p1, p2.global_position.x - 56.0, 240, false)
	hold(p1, "right", true)
	hold(p1, "jump", true)
	await wait_until(func(): return p1.global_position.x > p2.global_position.x + 24.0, 90)
	hold(p1, "jump", false)
	hold(p1, "right", false)
	await walk_to(p1, o + 20 * TILE)
	await wait_until(func(): return p1.is_on_floor(), 60)
	check(p1.global_position.y > 14 * TILE, "R2: twin-tails drops into the trench")
	for attempt in 8:
		if bell.pressed:
			break
		if await parry_next_scissor(p2, 600):
			await catch_and_toss(p1, 120)
			await wait_until(func(): return bell.pressed, 60)
	check(bell.pressed, "R2: hair catch (P2 parries, P1 catches) rings the bell")
	check(room.get_node("StaffDoor").is_open, "R2: the bell opens the staff door on the cliff")

	# Jam the dispenser, then launch from behind it (it only fires left).
	await guard_until(p2, func(): return dispenser._jam > 2.0, 900)
	await walk_to(p2, o + 23.5 * TILE)
	check(await climb_onto_head(p1, p2), "R2: P1 stands on P2's head")
	await launch_onto(p1, p2, o + 25.5 * TILE)
	check(p1.global_position.y < 8 * TILE, "R2: P2 launches P1 onto the cliff")
	await tap(p1, "skill")
	await _ticks(60)
	check(room.get_node("ChairLever").is_on, "R2: P1 pulls the spring lever")
	await walk_to(p2, o + 26 * TILE)
	check(p2.global_position.y < 8 * TILE, "R2: P2 climbs the risen step")
	# A clipper bot guards the exit door: pompadour dashes it apart.
	var bot: ClipperBot = room.get_node("ClipperBot")
	# Off his head first: riding him into the exit would leave the room with the bot alive.
	if p1.global_position.y < p2.global_position.y - 30.0:
		hold(p1, "jump", true)   # she hops straight up and he steps out from under her
		await _ticks(6)
		await walk_to(p2, p2.global_position.x + 60.0, 40, false)
		hold(p1, "jump", false)
	await wait_until(func(): return p1.is_on_floor(), 90)
	await walk_to(p1, o + 25.3 * TILE, 120, false)
	check(await smash_bot(p2, bot), "R2: pompadour's dash takes out the bot by the exit")
	await enter_exit(room, 2)


## Wait for the iron to cool down, then walk across it to x.
func _cross_when_cold(p: Player, iron: HotIron, x: float) -> void:
	await wait_until(func(): return iron._cycle_time() < 0.2, 300)
	await walk_to(p, x)


## Rush Hour: three waves of robots that hunt the friends down, over three tiers and a
## 4-wide dye pit. Both fight: P2 (pompadour) parries and dashes, P1 (twin-tails) whips the
## helmet bots of wave 3 so the dash can scrap them. The run itself is kept invincible
## (it tests the route and the arena, not the bot's dodging); the rules that make every
## spot unsafe are checked one by one in _rush_unit_checks().
func _room_3() -> void:
	var room := level.get_node("Rooms/Room3")
	var arena: WaveArena = room.get_node("Waves")
	var door: Door = room.get_node("ArenaDoor")
	var dispenser: ScissorTurret = room.get_node("Dispenser")
	var iron: HotIron = room.get_node("IronLeft")
	check(door.boards_left == 3 and iron.socket != Vector2.ZERO, "R3: three boards over the doorway, the irons' plugs out of their sockets")
	check(dispenser.process_mode == Node.PROCESS_MODE_DISABLED and not iron.active and not door.is_open,
			"R3: the dispenser and irons sleep and the door is shut before the waves")
	for player in [p1, p2]:
		player.make_invincible(600.0)
		for a in ["skill", "attack", "jump", "left", "right"]: hold(player, a, false)   # nothing left held from room 2
	for wave in 3:
		check(await wait_until(func(): return arena.wave == wave and arena.robots_left() > 0, 600),
				"R3: wave %d drops its robots through the vents" % (wave + 1))
		if wave == 0:
			check(level.get_node("UI").get_children().any(func(n): return n is Sprite2D and n.texture == Level.ALERT) and not level.banner.text.begins_with("WAVE"),
					"R3: a wave is announced by a red ! - no words")
		if wave == 0:
			check(dispenser.process_mode == Node.PROCESS_MODE_INHERIT and is_equal_approx(dispenser.interval, 4.0), "R3: wave 1 wakes the dispenser, slowly")
		if wave == 1:
			check(dispenser.process_mode == Node.PROCESS_MODE_INHERIT and is_equal_approx(dispenser.interval, 2.6), "R3: wave 2 speeds the dispenser up")
		if wave == 2:
			check(iron.active, "R3: wave 3 heats the flat irons")
			check(arena.robots.all(func(r): return not is_instance_valid(r) or r.armored), "R3: wave 3 robots wear helmets")
		check(arena.robots.all(func(r): return not is_instance_valid(r) or r.hunt), "R3: wave %d robots hunt" % (wave + 1))
		check(await _fight_rush(room, arena, 5400), "R3: wave %d is scrapped" % (wave + 1))
		if wave < 2:
			check(await wait_until(func(): return door.boards_left == 2 - wave, 30), "R3: a board falls off the doorway (%d left)" % (2 - wave))
	check(await wait_until(func(): return door.is_open, 120), "R3: clearing the last wave opens the door")
	check(arena._scrapped_waves == 3 and door.boards_left == 0, "R3: all three boards have fallen off the doorway")
	check(not iron.active and dispenser.process_mode == Node.PROCESS_MODE_DISABLED, "R3: then the hazards switch off")
	check(room.get_children().filter(func(n): return n is GrowthTonic).size() >= 2, "R3: growth tonics appear for the boss")
	# Both over to the right of the pit, then to the door.
	for p in [p2, p1]:
		await wait_until(func(): return p.is_on_floor(), 120)
		await _over_pit(room, p, 1.0)
	for player in [p1, p2]: player._invincible = 0.0
	await enter_exit(room, 3)


## Walk to the pit's edge on p's side and jump it toward dir (1 right, -1 left).
func _over_pit(room: Node2D, p: Player, dir: float) -> void:
	var o: float = room.global_position.x
	var edge := o + (14 if dir > 0.0 else 18) * TILE
	var far_edge := o + (18 if dir > 0.0 else 14) * TILE
	if (p.global_position.x - far_edge) * dir > 0.0: return   # already over there
	if (p.global_position.x - (o + 16 * TILE)) * dir > 0.0:
		# Teetering on the far rim: just step off it onto the floor.
		await walk_to(p, far_edge + dir * 40.0, 120, false)
		return
	# A running start from three tiles back, jumping right at the edge.
	await walk_to(p, edge - dir * 96.0, 240, false)
	hold(p, "right" if dir > 0.0 else "left", true)
	await wait_until(func(): return (p.global_position.x - (edge - dir * 10.0)) * dir >= 0.0, 120)
	hold(p, "jump", true)
	await _ticks(22)
	hold(p, "jump", false)
	await wait_until(func(): return p.is_on_floor(), 90)
	hold(p, "right" if dir > 0.0 else "left", false)
	await _ticks(4)


## P2 parries what flies at them and dashes the nearest robot on the floor; a helmet
## bot gets P1's whip first. Robots up on a shelf come down to the friends by themselves.
## Robots across the pit stop at its edge: then both jump over to them. True once scrapped.
func _fight_rush(room: Node2D, arena: WaveArena, max_ticks: int) -> bool:
	var o: float = room.global_position.x
	var pit := Vector2(o + 14 * TILE, o + 18 * TILE)
	var side := func(x: float) -> float: return -1.0 if x < pit.x else 1.0 if x > pit.y else 0.0
	# Never pick a spot over the pit: keep x on the same side as `of`.
	var keep := func(x: float, of: float) -> float:
		return minf(x, pit.x - 18.0) if of < pit.x + 64.0 else maxf(x, pit.y + 18.0)
	for i in max_ticks:
		if arena.robots_left() == 0 and arena._warning.is_empty():
			break
		var s := _incoming(p2)
		if s:
			_face(p2, s.global_position.x)
			await tap(p2, "attack")
			continue
		# Nearest robot on our side of the pit first; then any on the floor across it; the
		# ones on the top tier over the pit walk off it to us by themselves.
		var target: ClipperBot = null
		var score := func(r: ClipperBot) -> float:
			var far := absf(r.global_position.x - p2.global_position.x)
			if side.call(r.global_position.x) == 0.0: return far + 4000.0
			if side.call(r.global_position.x) != side.call(p2.global_position.x): return far + 2000.0
			return far
		for r in arena.robots:
			if is_instance_valid(r) and r.is_on_floor() and (target == null or score.call(r) < score.call(target)):
				target = r
		if target == null:
			await physics_frame
			continue
		var tx := target.global_position.x
		if side.call(tx) == 0.0:   # on the top tier over the pit: it walks off to us
			var mine: float = side.call(p2.global_position.x)
			await walk_to(p2, pit.x - 70.0 if mine < 0.0 else pit.y + 70.0, 30, false)
			continue
		if side.call(tx) != side.call(p2.global_position.x):
			await _over_pit(room, p2, side.call(tx))
			await _over_pit(room, p1, side.call(tx))
			continue
		if target.global_position.y < 13 * TILE:   # up on a shelf: stand near it, it comes down
			await walk_to(p2, clampf(tx + 70.0 * signf(p2.global_position.x - tx + 0.1), pit.y + 20.0 if tx > pit.y else o + 40.0, pit.x - 20.0 if tx < pit.x else o + 32 * TILE), 30, false)
			continue
		var away := signf(p2.global_position.x - tx)
		if away == 0.0: away = -1.0
		if target.armored and not target._dazed:
			if side.call(p1.global_position.x) != side.call(tx):
				await _over_pit(room, p1, side.call(tx))
				continue
			# From the far side of the robot, so she is never in the dash's way.
			await walk_to(p1, keep.call(tx - away * 40.0, tx), 60, false)
			if not is_instance_valid(target): continue
			_face(p1, target.global_position.x)
			await tap(p1, "attack")
			await _ticks(2)
		if not is_instance_valid(target): continue
		if absf(p1.global_position.x - p2.global_position.x) < 40.0:
			await walk_to(p1, keep.call(p2.global_position.x + away * 70.0, p2.global_position.x), 40, false)   # off his head
		await walk_to(p2, keep.call(target.global_position.x + away * 100.0, target.global_position.x), 40, false)
		if not is_instance_valid(target): continue
		if absf(target.global_position.y - (p2.global_position.y + Player.HALF_SIZE.y)) < 20.0 and (not target.armored or target._dazed) \
				and signf(target.global_position.x - p2.global_position.x) == -away:
			_face(p2, target.global_position.x)
			await tap(p2, "skill")
			await _ticks(16)
	for p in [p1, p2]:
		for a in ["right", "left", "jump"]:
			hold(p, a, false)
	return arena.robots_left() == 0


## Rush Hour's rules, each on a fresh copy of the room with its waves switched off.
func _rush_unit_checks() -> void:
	var setup := func() -> Node2D:
		await load_level(LevelScene, 2)
		var room: Node2D = level.get_node("Rooms/Room3")
		room.get_node("Waves").scrap_all()
		return room
	var bot_at := func(room: Node2D, col: float, armored := false) -> ClipperBot:
		var bot := ClipperBot.new()
		bot.hunt = true
		bot.armored = armored
		bot.hp = 1
		bot.position = Vector2(col * TILE, 14 * TILE)
		room.add_child(bot)
		return bot

	# No safe shelf: a hunter hops up onto the shelf a friend waits on and hurts them.
	var room: Node2D = await setup.call()
	var o: float = room.global_position.x
	p1.global_position = Vector2(o + 5 * TILE, 11 * TILE - Player.HALF_SIZE.y - 2)
	p2.global_position = Vector2(o + 1.5 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	var hunter: ClipperBot = bot_at.call(room, 10.0)
	check(await wait_until(func(): return p1.hp < 3, 400), "a hunting robot hops onto the shelf and reaches a friend waiting there")

	# It never walks into the dye after a friend across the pit.
	room = await setup.call()
	p1.global_position = Vector2(o + 26 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	p2.global_position = Vector2(o + 28 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	hunter = bot_at.call(room, 9.0)
	await _ticks(300)
	check(is_instance_valid(hunter) and hunter.global_position.x < o + 14 * TILE, "a hunter stops at the dye pit's edge")

	# Friends up on the top tier over the pit never lure hunters off the rim into the dye.
	room = await setup.call()
	for p in [p1, p2]: p.make_invincible(600.0)
	p1.global_position = Vector2(o + 15 * TILE, 8 * TILE - Player.HALF_SIZE.y - 2)
	p2.global_position = Vector2(o + 17 * TILE, 8 * TILE - Player.HALF_SIZE.y - 2)
	var lured: Array[ClipperBot] = []
	for col in [11.0, 12.5, 19.0, 20.5]:
		lured.append(bot_at.call(room, col))
	await _ticks(420)
	check(lured.all(func(b): return is_instance_valid(b)), "hunters under friends on the top tier stay out of the dye")

	# Camping out of reach: after a few seconds a robot drops from the vent above them.
	room = await setup.call()
	var arena: WaveArena = room.get_node("Waves")
	arena.is_cleared = false
	arena._started = true
	arena.wave = 0
	arena._wait = 0.0
	for p in [p1, p2]: p.make_invincible(600.0)
	p1.global_position = Vector2(o + 15 * TILE, 8 * TILE - Player.HALF_SIZE.y - 2)
	p2.global_position = Vector2(o + 17 * TILE, 8 * TILE - Player.HALF_SIZE.y - 2)
	var below: ClipperBot = bot_at.call(room, 3.0)
	arena.robots.append(below)
	check(await wait_until(func(): return arena.robots_left() >= 2, 360), "camping on the top tier brings a robot down from the vent above")
	check(arena.robots.any(func(r): return is_instance_valid(r) and absf(r.global_position.x - (o + 16 * TILE)) < 4 * TILE), "the extra robot drops right by the campers")

	# Helmets: a dash only shoves (here into the wall); whipped first, the dash scraps it.
	room = await setup.call()
	var helmet: ClipperBot = bot_at.call(room, 3.0, true)
	helmet.hunt = false
	helmet.speed = 0.0
	p1.global_position = Vector2(o + 10 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	p2.global_position = Vector2(o + 6.5 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	await _ticks(10)
	_face(p2, helmet.global_position.x)
	await tap(p2, "skill")
	await _ticks(40)
	check(is_instance_valid(helmet), "a dash bounces off a helmet")
	if not is_instance_valid(helmet): return
	p2.global_position.x = helmet.global_position.x + 110.0
	p1.global_position.x = helmet.global_position.x + 40.0
	await _ticks(10)
	_face(p1, helmet.global_position.x)
	await tap(p1, "attack")
	await _ticks(4)
	check(is_instance_valid(helmet) and helmet._dazed, "the hair whip knocks the helmet askew")
	p1.global_position.x = helmet.global_position.x + 200.0   # out of the dash's way
	_face(p2, helmet.global_position.x)
	await tap(p2, "skill")
	await _ticks(20)
	check(not is_instance_valid(helmet), "then the dash scraps it")

	# A helmet bot shoved off the edge falls in the dye and is scrapped.
	room = await setup.call()
	p2.global_position = Vector2(o + 10 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	p1.global_position = Vector2(o + 2 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	helmet = bot_at.call(room, 13.1, true)
	helmet.hunt = false
	helmet.speed = 0.0
	await _ticks(10)
	_face(p2, helmet.global_position.x)
	await tap(p2, "skill")
	check(await wait_until(func(): return not is_instance_valid(helmet), 120), "a helmet bot dashed into the dye is scrapped")

	# Twin-tails' own way to scrap one: whip it dazed, whip again, it flies into the dye.
	for armored in [false, true]:
		room = await setup.call()
		p2.global_position = Vector2(o + 2 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
		var bot: ClipperBot = bot_at.call(room, 12.0, armored)
		bot.hunt = false
		bot.speed = 0.0
		p1.global_position = Vector2(bot.global_position.x - 40.0, 14 * TILE - Player.HALF_SIZE.y - 2)
		await _ticks(10)
		_face(p1, bot.global_position.x)
		await tap(p1, "attack")
		await _ticks(4)
		check(is_instance_valid(bot) and bot.stun > 0.0 and absf(bot.global_position.x - (o + 12 * TILE)) < 8.0, "the first whip only stuns%s" % (" a helmet bot" if armored else ""))
		await _ticks(24)
		_face(p1, bot.global_position.x)
		await tap(p1, "attack")
		check(await wait_until(func(): return not is_instance_valid(bot), 120), "a second whip flings the dazed %s into the dye" % ("helmet bot" if armored else "robot"))

	# A robot that cuts a friend reels back dazed: no second cut as they land.
	room = await setup.call()
	p2.global_position = Vector2(o + 2 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	p1.global_position = Vector2(o + 8 * TILE, 14 * TILE - Player.HALF_SIZE.y - 2)
	hunter = bot_at.call(room, 11.0)
	check(await wait_until(func(): return p1.hp < 3, 300), "a hunter reaches a friend")
	check(hunter.stun > 0.5, "and reels back dazed after the cut")
	await _ticks(40)
	check(p1.hp == 2, "no second cut while it is dazed")


## The boss fight as rounds of its real chain: a parried scissor dazes the bot,
## P2 (pompadour) launches P1 (twin-tails) off their head, P1 steers and glides onto
## the knob (2 of its 10 health a stomp). Each round starts from a fixed setup next to the bot - a dodging,
## parrying bot strong enough to survive the whole fight on its own would test the
## bot more than the game. The rules themselves are unit-checked below.
func _room_4() -> void:
	var room := level.get_node("Rooms/Room4")
	var boss: BarberBot = room.get_node("BarberBot")
	var door: Door = room.get_node("BossDoor")
	var backup: WaveArena = room.get_node("Backup")
	var floor_y: float = 15 * TILE - Player.HALF_SIZE.y
	check(p2.ability is Pompadour and p1.ability is TwinTails, "R4: both keep their own haircuts in the boss room")
	# Ten real launch/stomp cycles isolate the route from survival AI. Arena damage,
	# wet/dry behavior and limited healing are covered separately in test_boss_encounter.
	for player in [p2, p1]: player.make_invincible(180)

	var saw_phase := [false, false, false, false]
	for round in 10:
		if not is_instance_valid(boss) or boss.hp <= 0:
			break
		await wait_until(func(): return boss.state == BarberBot.State.WALK, 300)
		var side := 1.0 if boss.global_position.x < room.global_position.x + 15 * TILE else -1.0
		p2.global_position = Vector2(boss.global_position.x + side * 140.0, floor_y)
		p1.global_position = p2.global_position + Vector2(0, -2 * Player.HALF_SIZE.y - 4)
		p2.velocity = Vector2.ZERO
		p1.velocity = Vector2.ZERO
		# A scissor P1 parried, flying back into the bot.
		var s := Scissor.new()
		s.direction = Vector2(-side, 0)
		room.add_child(s)
		s.global_position = p2.global_position + Vector2(-side * 40.0, -10.0)
		s.deflect()
		s.direction = Vector2(-side, 0)
		s.rotation = s.direction.angle()
		check(await wait_until(func(): return boss.state == BarberBot.State.DAZED, 90), "R4 round %d: a parried scissor dazes the bot" % (round + 1))
		await wait_until(func(): return p2.has_rider(p1), 30)
		var hp_before := boss.hp
		await launch_and_stomp(p1, p2, boss)
		check(not is_instance_valid(boss) or boss.hp < hp_before, "R4 round %d: launch + glide stomps its head" % (round + 1))
		if is_instance_valid(boss) and boss.hp > 0 and not saw_phase[boss.phase()]:
			saw_phase[boss.phase()] = true
			if boss.phase() == 2:
				check(level.banner.text.begins_with("PHASE 2"), "R4: health 6 starts phase 2 (banner)")
				check(await wait_until(func(): return backup.robots_left() == 3, 160), "R4: phase 2 calls three backup robots through the vents")
			elif boss.phase() == 3:
				check(boss.shots == 5 and level.banner.text.begins_with("PHASE 3"), "R4: health 3 makes it furious: phase 3, 5-scissor bursts")
		await _ticks(30)
	check(saw_phase[2] and saw_phase[3], "R4: the fight went through phases 2 and 3")
	check(not is_instance_valid(boss) or boss.hp <= 0, "R4: five stomps defeat the barber bot")
	check(await wait_until(func(): return door.is_open, 60), "R4: defeating the bot opens the door")
	await _ticks(2)
	check(backup.robots_left() == 0, "R4: its backup robots power down with it")

	var exit_x: float = room.get_node("Exit").global_position.x
	await walk_to(p1, exit_x + 48)
	await walk_to(p2, exit_x + 16)
	check(await wait_until(func(): return is_instance_valid(level.clear_scene), 300), "R4: both at the exit clear the finale")


## Direct checks of the boss rules, on a fresh copy started in the boss room.
func _boss_unit_checks() -> void:
	await load_level(LevelScene, 3)
	var boss: BarberBot = level.get_node("Rooms/Room4/BarberBot")
	check(p1.ability is TwinTails and p2.ability is Pompadour, "boss room start: both wear their own haircuts")
	await _ticks(2)
	var bars := boss.get_children().filter(func(n): return n is BarberBot.BossBar)
	check(bars.size() == 1 and bars[0].visible, "a boss bar shows its name, phase and hair left")

	# Corner ledge (one-way, row 12): down drops through it.
	var room_x: float = level.get_node("Rooms/Room4").global_position.x
	p1.global_position = Vector2(room_x + 2.5 * TILE, 12 * TILE - Player.HALF_SIZE.y - 4)
	check(await wait_until(func(): return p1.is_on_floor() and p1.alive, 60), "players can stand on a corner ledge")
	hold(p1, "down", true)
	check(await wait_until(func(): return p1.global_position.y > 13 * TILE, 60), "holding down drops through a one-way ledge")
	hold(p1, "down", false)
	boss.take_hit(1, 1.0)
	check(boss.state != BarberBot.State.DAZED, "boss ignores a whip-sized stun")
	boss.take_hit(1, 0.3, Vector2(300, 0))
	check(boss.hp == 10, "boss ignores dash damage")
	boss.take_hit(1, 3.0)
	check(boss.state == BarberBot.State.DAZED, "a parried scissor (3 s stun) dazes the boss")
	p2.global_position = boss.global_position + Vector2(0, -BarberBot.SIZE.y - 80)
	p2.velocity = Vector2.ZERO
	check(await wait_until(func(): return boss.hp == 8, 90), "falling onto the knob while dazed is a stomp: 2 of its 10")
	await wait_until(func(): return boss.state == BarberBot.State.WALK, 120)
	p2.global_position = boss.global_position + Vector2(0, -BarberBot.SIZE.y - 80)
	await _ticks(60)
	check(boss.hp == 8, "no stomp damage unless dazed")
	boss.state = BarberBot.State.CHARGE
	boss._t = 5.0
	check(await wait_until(func(): return boss.state == BarberBot.State.DAZED, 240), "a charge into the wall dazes the boss")

	# The charge ducks low (CHARGE_HEIGHT): a player at the top of a full jump clears it,
	# one standing on the floor doesn't.
	var top_of_jump := Vector2(boss.global_position.x, boss.global_position.y - p1.jump_height - Player.HALF_SIZE.y)
	p1.global_position = top_of_jump
	boss.state = BarberBot.State.CHARGE
	var hp_before := p1.hp
	p1.make_invincible(0.0)
	p1._invincible = 0.0
	boss._hurt_touching_players()
	check(p1.hp == hp_before, "a full jump clears the ducking charge")
	p1.global_position = Vector2(boss.global_position.x, boss.global_position.y - Player.HALF_SIZE.y)
	boss._hurt_touching_players()
	check(p1.hp < hp_before, "standing in its path still gets you hit")



# --- Helpers ------------------------------------------------------------------

## Base launches the rider; the rider steers over the boss and glides onto its knob.
func launch_and_stomp(rider: Player, base: Player, boss: Object) -> void:
	await tap(base, "skill")
	for i in 240:
		if not is_instance_valid(boss) or boss.state != BarberBot.State.DAZED or rider.is_on_floor() and i > 10:
			break
		var dx: float = boss.global_position.x - rider.global_position.x
		hold(rider, "right", dx > 16.0)
		hold(rider, "left", dx < -16.0)
		hold(rider, "skill", rider.velocity.y > 0.0)
		await physics_frame
	for a in ["right", "left", "skill"]:
		hold(rider, a, false)
	# Crashed into a corner, the boss sits under a shelf: a launch lands on the shelf
	# above it, so drop through (hold down) onto its head.
	if is_instance_valid(boss) and boss.state == BarberBot.State.DAZED and rider.is_on_floor() 			and rider.global_position.y < boss.global_position.y - BarberBot.SIZE.y 			and absf(rider.global_position.x - boss.global_position.x) < BarberBot.SIZE.x / 2.0:
		hold(rider, "down", true)
		await _ticks(15)
		hold(rider, "down", false)
	await _ticks(20)
