extends PlayBot
## Bot playthrough of L2 "Return to Sender": parry + Hair Catch rings the service bells.
## Room 1 teaches it with one bell. Room 2 has three bells and any two open the door:
## every pair is played end to end (near+far, near+loft, far+loft), plus a repeat toss into
## a rung bell, the third bell after opening, and counter-checks on the loft.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_level_02.gd

const LevelScene := preload("res://scenes/levels/level_02.tscn")

var _p1_max_x := 0.0


func _run() -> void:
	await load_level(LevelScene)
	await _room_1()
	if failed == 0:
		await _room_2()
	if failed == 0:
		await _room_3()
	if failed == 0:
		await _room_2_near_loft()
	if failed == 0:
		await _room_2_far_loft()
	begin_counter_checks()  # the rest kills P1 on purpose to test the popup
	await _loft_counter_checks()
	if failed == 0:
		await _restart_and_pause()
	finish()


func _room_1() -> void:
	var room := level.get_node("Rooms/Room1")
	var o: float = room.global_position.x
	var bell: HitSwitch = room.get_node("Bell")
	var door: Door = room.get_node("StaffDoor")
	var dispenser: ScissorTurret = room.get_node("Dispenser")

	# Parry alone: the scissor flies home and jams the dispenser, the bell stays quiet.
	await walk_to(p2, o + 6 * TILE - 20)
	_face(p2, o + 30 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R1: pompadour's dash opens the firing range")
	await walk_to(p2, o + 11 * TILE)
	check(await parry_next_scissor(p2, 600), "R1: P2 parries a scissor")
	check(await wait_until(func(): return dispenser._jam > 0.0, 240), "R1: a lone parry just jams the dispenser")
	check(not bell.pressed, "R1: the bell needs more than a parry")

	check(await wait_for_clear_window(p2, dispenser, 900), "R1: P2 keeps parrying until the air is clear")
	await walk_to(p1, o + 17 * TILE)
	check(p1.global_position.y > 14 * TILE, "R1: twin-tails drops into the trench")
	var hp_before := p1.hp
	var rung := false
	for attempt in 6:
		if not await parry_next_scissor(p2, 600):
			continue
		if await catch_and_toss(p1, 120) and await wait_until(func(): return bell.pressed, 60):
			rung = true
			break
	check(rung, "R1: parry + hair catch rings the bell")
	check(p1.hp == hp_before, "R1: enemy scissors fly over twin-tails in the trench")
	check(door.is_open, "R1: the bell opens the staff door")

	check(await _both_climb(o, 14.5), "R1: both climb the shelves to the door")
	await enter_exit(room, 1)


## Room 3 "Double Ding": both bells, a faster dispenser and a robot between the trenches.
func _room_3() -> void:
	await wait_until(func(): return level.room_index == 2 and not level._busy, 240)
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var bell_a: HitSwitch = room.get_node("BellA")
	var bell_b: HitSwitch = room.get_node("BellB")
	var door: Door = room.get_node("StaffDoor")
	var lever: Lever = room.get_node("PlateLever")
	var plate: MovingBlock = room.get_node("BellPlate")
	var dispenser: ScissorTurret = room.get_node("Dispenser")
	await walk_to(p2, o + 5 * TILE)
	await walk_to(p1, o + 9 * TILE)
	check(p1.global_position.y > 14 * TILE, "R3: twin-tails drops into trench A")
	check(await _ring(bell_a), "R3: parry + catch rings bell A")
	check(door.progress == 1 and not door.is_open, "R3: one bell is not enough")
	# The robot stands between the trenches: pompadour breaks it first.
	await wait_for_clear_window(p2, dispenser, 900)
	await walk_to(p2, o + 7 * TILE)
	check(await smash_bot(p2, room.get_node_or_null("ClipperBot")), "R3: pompadour dashes the clipper bot apart")
	# Between volleys: jam the dispenser, then launch her to the lever shelf.
	var shelved := false
	for attempt in 4:
		await walk_to(p2, o + 13.4 * TILE)
		await wait_for_clear_window(p2, dispenser, 900)
		if not await climb_onto_head(p1, p2):
			continue
		await tap(p2, "skill")
		await _ticks(10)
		await guard_until(p2, func(): return p1.is_on_floor(), 180)
		if p1.global_position.y < 8 * TILE:
			shelved = true
			break
	check(shelved, "R3: a launch lands twin-tails on the lever shelf")
	await walk_to(p1, o + 13.5 * TILE)
	await tap(p1, "skill")
	await guard_until(p2, func(): return false, 50)
	check(lever.is_on and plate.position.x > 19 * TILE, "R3: her lever slides the plate off bell B")
	# She glides down into trench B while pompadour guards the walkway.
	var crossing := func(): return p1.global_position.x > o + 17 * TILE and p1.global_position.y > 14 * TILE and p1.is_on_floor()
	walk_to(p1, o + 18 * TILE)
	check(await guard_until(p2, crossing, 600), "R3: guarded, twin-tails crosses into trench B")
	check(await _ring(bell_b), "R3: parry + catch rings bell B")
	check(door.is_open, "R3: both bells open the staff door")
	check(await _both_climb(o, 15.5), "R3: both climb the shelves to the door")
	walk_to(p2, o + 30.5 * TILE)
	await walk_to(p1, o + 29.5 * TILE)
	check(await wait_until(func(): return level.banner.text.contains("CLEAR!"), 300), "R3: both at the exit clear L2")
	await _ticks(70)  # let the walks above finish before the next level replaces this one


## Pompadour parries until twin-tails catches one and tosses it into `bell`.
func _ring(bell: HitSwitch) -> bool:
	for attempt in 8:
		if not await parry_next_scissor(p2, 600):
			continue
		if await catch_and_toss(p1, 120) and await wait_until(func(): return bell.pressed, 60):
			return true
	return false


## Room 2, first pass (straight from room 1): near + far bell, the classic way.
func _room_2() -> void:
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var door: Door = room.get_node("StaffDoor")
	var t0: float = level.level_time
	check(await _smash_from_safety(room.get_node("ClipperBot"), o + 3.75 * TILE), "R2: P2 dashes the clipper bot from outside its patrol")
	check(p2.alive and p2.hp >= 2, "R2: ...and P2 is still in good shape")
	await _both_to_walkway(o)
	check(p1.global_position.y < 10 * TILE and p2.global_position.y < 10 * TILE, "R2: both climb the shelves to the walkway")
	await _near_bell(room, o)
	check(door.progress == 1 and not door.is_open, "R2 near+far: one bell is 1/2, door still shut")
	await _far_bell(room, o)
	check(door.is_open and door.progress == 2, "R2 near+far: near + far bells open the staff door (2/2)")
	print("  ROUTE %s: door open %.1f s into the room" % ["near+far", level.level_time - t0])
	await _exit_room(room, o)


## Fresh room 2: near bell + loft bell (no corridor bot, no walk along the walkway).
func _room_2_near_loft() -> void:
	await load_level(LevelScene, 1)
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var door: Door = room.get_node("StaffDoor")
	var t0: float = level.level_time
	await _clear_floor_bot(room, o)
	_p1_max_x = 0.0
	physics_frame.connect(_track_p1)
	await _both_to_walkway(o)
	await _near_bell(room, o)
	# Same bell again: a second toss into a rung bell must not count twice.
	await walk_to(p2, o + 16.5 * TILE)
	await walk_to(p1, o + 19 * TILE)
	await _parry_and_catch()
	hold(p1, "skill", false)
	await _ticks(40)
	check(door.progress == 1 and not door.is_open, "R2 near+loft: a second toss into the rung near bell doesn't count")
	check(await _loft_bell(room, o), "R2 near+loft: catch, launch while holding, toss from the loft rings the loft bell")
	physics_frame.disconnect(_track_p1)
	check(_p1_max_x < o + 20 * TILE, "R2 near+loft: P1 never had to cross the walkway past trench 1 (max x=%.1f tiles)" % ((_p1_max_x - o) / TILE))
	check(door.is_open and door.progress == 2, "R2 near+loft: near + loft bells open the door")
	print("  ROUTE %s: door open %.1f s into the room" % ["near+loft", level.level_time - t0])
	await _exit_room(room, o)


## Fresh room 2: far bell + loft bell, then the third (near) bell after the door opened.
func _room_2_far_loft() -> void:
	await load_level(LevelScene, 1)
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var door: Door = room.get_node("StaffDoor")
	var t0: float = level.level_time
	await _clear_floor_bot(room, o)
	await _both_to_walkway(o)
	await walk_to(p2, o + 16.5 * TILE)
	walk_to(p1, o + 14 * TILE)
	await guard_until(p2, func(): return p1.global_position.x > o + 13.5 * TILE and p1.global_position.y < 10 * TILE and p1.is_on_floor(), 900)
	await _far_bell(room, o)
	check(door.progress == 1, "R2 far+loft: far bell alone is 1/2")
	check(await _loft_bell(room, o), "R2 far+loft: the loft bell from the far side of the room")
	check(door.is_open and door.progress == 2, "R2 far+loft: far + loft bells open the door")
	# The third bell after the door is open: still rings, changes nothing, no errors.
	await walk_to(p2, o + 16.5 * TILE)
	var climbing := [true]
	guard_until(p2, func(): return not climbing[0], 1500)
	await _to_walkway(p1, o)
	climbing[0] = false
	await _near_bell(room, o)
	check((room.get_node("NearBell") as HitSwitch).pressed and door.is_open and door.progress == 2, "R2 far+loft: the third bell rings after the door opened, nothing breaks")
	print("  ROUTE %s: door open %.1f s into the room" % ["far+loft", level.level_time - t0])
	await _exit_room(room, o)


## Counter-checks: the loft bell can't be rung from below, and the loft is out of a
## plain jump's reach (it takes a launch).
func _loft_counter_checks() -> void:
	await load_level(LevelScene, 1)
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var loft_bell: HitSwitch = room.get_node("LoftBell")
	room.get_node("ClipperBot").free()
	# Rule checks, not a playthrough: no dispenser knocking the jumper around.
	room.get_node("Dispenser").process_mode = Node.PROCESS_MODE_DISABLED
	# A golden scissor tossed straight up from the floor under the bell hits the loft's underside.
	var s := Scissor.new()
	s.position = Vector2(loft_bell.position.x, 15 * TILE)
	room.add_child(s)
	await physics_frame
	s.deflected = true
	s.collision_mask = Layers.WORLD | Layers.ENEMIES | Layers.INTERACTABLES
	s.toss(loft_bell.global_position.x)
	await _ticks(60)
	check(not loft_bell.pressed, "loft: a toss from the floor under the loft bell hits the loft, not the bell")
	# Twin-tails' best jump from the walkway's left end tops out under the loft.
	await _to_walkway(p1, o)
	await walk_to(p1, o + 13.5 * TILE)
	hold(p1, "left", true)
	hold(p1, "jump", true)
	var best := INF
	for i in 90:
		await physics_frame
		best = minf(best, p1.global_position.y + Player.HALF_SIZE.y)
	hold(p1, "left", false)
	hold(p1, "jump", false)
	await wait_until(func(): return p1.is_on_floor(), 120)
	check(best > 6 * TILE and p1.global_position.y > 6 * TILE, "loft: a plain jump from the walkway can't reach the loft (feet peaked at row %.1f)" % (best / TILE))


## P2 climbs first, then guards the walkway (parrying) while P1 climbs up behind her.
func _both_to_walkway(o: float) -> void:
	await _to_walkway(p2, o)
	var climbing := [true]
	guard_until(p2, func(): return not climbing[0], 1500)
	await _to_walkway(p1, o)
	climbing[0] = false
	await _ticks(2)


## Up the two shelves onto the walkway. P2 goes on to the parry stripes' front (x=16.5),
## P1 stops at the walkway's left end, so nobody lands on the other's head.
func _to_walkway(p: Player, o: float) -> void:
	for attempt in 4:
		if p.global_position.y < 10 * TILE:
			break
		await walk_to(p, o + 8.5 * TILE)
		await jump_up(p)
		await walk_to(p, o + 10.6 * TILE)
		await _gap_in_fire(p)   # the top of this jump reaches the line of fire too
		await jump_up(p)
		# The hop onto the walkway crosses the line of fire: let a scissor pass first.
		await _gap_in_fire(p)
		await walk_to(p, o + (16.5 if p == p2 else 14.0) * TILE, 120)


## Watch the line of fire and go right after a scissor has passed (or while none is near).
func _gap_in_fire(p: Player) -> void:
	await wait_until(func(): return not get_nodes_in_group("scissors").any(func(s):
		return not s.deflected and s.global_position.x > p.global_position.x - 40.0 and s.global_position.x < p.global_position.x + 260.0), 300)


## Near bell: P2 parries at the stripes, P1 catches in trench 1.
func _near_bell(room: Node, o: float) -> void:
	var bell: HitSwitch = room.get_node("NearBell")
	await walk_to(p2, o + 16.5 * TILE)
	walk_to(p1, o + 14 * TILE)
	await guard_until(p2, func(): return p1.global_position.x > o + 13.5 * TILE and p1.global_position.y < 10 * TILE and p1.is_on_floor(), 900)
	await _jam(room.get_node("Dispenser"))
	await walk_to(p1, o + 19 * TILE)
	await wait_until(func(): return p1.is_on_floor(), 60)
	check(await _volley_until(bell), "R2: hair catch from trench 1 rings the near bell")


## Far bell: the corridor bot soaks up parried scissors until it breaks; then jam the
## dispenser and walk P1 to trench 2 while P2 keeps parrying.
func _far_bell(room: Node, o: float) -> void:
	var bell: HitSwitch = room.get_node("FarBell")
	var corridor_bot = room.get_node_or_null("CorridorBot")
	var dispenser: ScissorTurret = room.get_node("Dispenser")
	await walk_to(p2, o + 16.5 * TILE)
	for i in 10:
		if not is_instance_valid(corridor_bot):
			break
		await parry_next_scissor(p2, 600)
		await guard_until(p2, func(): return false, 60)
	check(not is_instance_valid(corridor_bot), "R2: parried scissors take out the corridor bot")
	await _jam(dispenser)
	var moving := [true]
	guard_until(p2, func(): return not moving[0], 900)
	await walk_to(p1, o + 27 * TILE)
	moving[0] = false
	await wait_until(func(): return p1.is_on_floor(), 60)
	check(p1.global_position.y > 10 * TILE and p1.alive, "R2: P1 reaches the far trench while the dispenser is jammed")
	check(await _volley_until(bell), "R2: hair catch from trench 2 rings the far bell")


## Loft bell: catch in trench 1 and KEEP holding; jam, walk back to P2 at the walkway's
## left end, hop onto her head, get launched, steer onto the loft, let go under the bell.
func _loft_bell(room: Node, o: float) -> bool:
	var bell: HitSwitch = room.get_node("LoftBell")
	var dispenser: ScissorTurret = room.get_node("Dispenser")
	for attempt in 3:
		await walk_to(p2, o + 16.5 * TILE)
		await _jam(dispenser)   # wherever she is, her way to trench 1 crosses the line of fire
		await walk_to(p1, o + 19 * TILE)
		await wait_until(func(): return p1.is_on_floor(), 60)
		if not await _parry_and_catch():
			hold(p1, "skill", false)
			continue
		await _jam(dispenser)
		var base_x := o + 13.6 * TILE
		var moving := [true]
		guard_until(p2, func(): return not moving[0], 1200)
		await walk_to(p2, base_x)
		await walk_to(p1, base_x + 70.0)
		hold(p1, "left", true)
		hold(p1, "jump", true)
		await wait_until(func(): return p1.global_position.x <= base_x + 12.0, 60)
		hold(p1, "left", false)
		hold(p1, "jump", false)
		await wait_until(func(): return p1.is_on_floor(), 90)
		await _ticks(4)
		var on_head: bool = p1.global_position.y < p2.global_position.y - 30.0 and p1.ability.is_holding_scissor()
		check(on_head, "R2 loft: P1 stands on P2's head still holding the caught scissor")
		await tap(p2, "skill")
		hold(p1, "left", true)
		await wait_until(func(): return p1.global_position.x <= bell.global_position.x + 40.0, 150)
		hold(p1, "left", false)
		await wait_until(func(): return p1.is_on_floor(), 180)
		moving[0] = false
		var on_loft: bool = p1.global_position.y < 5 * TILE and p1.ability.is_holding_scissor()
		check(on_loft, "R2 loft: the launch lands P1 on the loft with the scissor")
		if on_loft:
			await walk_to(p1, bell.global_position.x)
			hold(p1, "skill", false)
			await wait_until(func(): return bell.pressed, 60)
			# Back down to the safe floor.
			await walk_to(p1, o + 2 * TILE)
			await wait_until(func(): return p1.is_on_floor() and p1.global_position.y > 14 * TILE, 240)
		hold(p1, "skill", false)
		if bell.pressed:
			return true
	return bell.pressed


## Parry the next scissor and catch it in P1's pigtails; leaves skill held.
func _parry_and_catch() -> bool:
	for attempt in 4:
		if not await parry_next_scissor(p2, 600):
			continue
		hold(p1, "skill", true)
		var catching := [true]
		guard_until(p2, func(): return not catching[0], 400)
		var caught := await wait_until(func(): return p1.ability.is_holding_scissor(), 120)
		catching[0] = false
		if caught:
			return true
		hold(p1, "skill", false)
	return false


func _track_p1() -> void:
	if is_instance_valid(p1):
		_p1_max_x = maxf(_p1_max_x, p1.global_position.x)


func _clear_floor_bot(room: Node, o: float) -> void:
	var bot = room.get_node_or_null("ClipperBot")
	if bot:
		await _smash_from_safety(bot, o + 3.75 * TILE)


## Door open: both drop off the walkway to the floor and walk into the exit pocket.
func _exit_room(room: Node, o: float) -> void:
	await _ticks(20)
	for p in [p2, p1]:
		if p.global_position.y < 15 * TILE:
			await walk_to(p, o + 11.5 * TILE)
			if p.global_position.y < 15 * TILE:
				hold(p, "down", true)
				await _ticks(20)
				hold(p, "down", false)
			await wait_until(func(): return p.is_on_floor() and p.global_position.y > 15 * TILE, 120)
	walk_to(p2, o + 16.5 * TILE)
	await walk_to(p1, o + 15.5 * TILE)
	check(await wait_until(func(): return level.room_index == 2 or level.banner.text.contains("CLEAR!") or level.menu.is_open(), 300), "R2: both in the exit pocket clears the room")
	await _ticks(70)


## Restart (R, or the death popup) rebuilds the room: the bot and the bells come back.
## Esc pauses; Resume carries on.
func _restart_and_pause() -> void:
	await load_level(LevelScene, 1)
	var bot: ClipperBot = level.get_node("Rooms/Room2/CorridorBot")
	bot.take_hit(5)
	var bell: HitSwitch = level.get_node("Rooms/Room2/NearBell")
	bell.activated.emit()
	bell.pressed = true
	await _ticks(5)
	await press_action("restart")
	await _ticks(10)
	check(level.room_index == 1, "R restarts the same room")
	check(is_instance_valid(level.get_node_or_null("Rooms/Room2/CorridorBot")), "restart brings the clipper bot back")
	check(not level.get_node("Rooms/Room2/NearBell").pressed, "restart un-rings the bells")
	var fresh_door: Door = level.get_node("Rooms/Room2/StaffDoor")
	check(fresh_door.locks == 2 and fresh_door.progress == 0 and not fresh_door.is_open, "restart re-locks the door (0/2)")
	p1.die()
	check(await choose_on_death("Restart room"), "death popup appears")
	check(level.deaths == 1 and is_instance_valid(level.get_node_or_null("Rooms/Room2/CorridorBot")), "death restart counts the death, room fresh")

	await press_action("pause")
	check(paused and level.menu.is_open(), "Esc pauses and shows the pause menu")
	check(level.menu.button_labels() == ["Resume", "How to play & combos", "Restart room", "Chapter map", "Main menu"], "pause menu has Resume / help / Restart room / Chapter map / Main menu")
	var t: float = level.level_time
	await _ticks(30)
	check(is_equal_approx(level.level_time, t), "the level timer stops while paused")
	level.menu.press("Resume")
	await _ticks(5)
	check(not paused and not level.menu.is_open(), "Resume closes the menu and unpauses")


## The clipper bot patrols a fixed stretch: wait just outside it, and dash whenever it
## comes close on its way back (it has 2 HP, each dash knocks it away).
func _smash_from_safety(bot: ClipperBot, safe_x: float) -> bool:
	await walk_to(p2, safe_x)
	for i in 1200:
		if not is_instance_valid(bot):
			return true
		var dx := bot.global_position.x - p2.global_position.x
		if bot.stun <= 0.0 and absf(dx) < 110.0 and signf(bot.direction) == -signf(dx):
			_face(p2, bot.global_position.x)
			await tap(p2, "skill")
			await _ticks(10)
			await walk_to(p2, safe_x)
		await physics_frame
	return not is_instance_valid(bot)


## P2 parries until the dispenser is jammed for a while (parried scissors fly home) and
## nothing it fired earlier is still on its way.
func _jam(dispenser: ScissorTurret) -> void:
	await wait_for_clear_window(p2, dispenser, 900)


## Parry, then hair-catch from wherever P1 stands, until `bell` rings.
func _volley_until(bell: HitSwitch) -> bool:
	for attempt in 8:
		if bell.pressed:
			return true
		if not await parry_next_scissor(p2, 600):
			continue
		# P2 keeps guarding while P1 waits for the catch, like a person would: otherwise the
		# next scissor arrives while P2 just stands there.
		var catching := [true]
		guard_until(p2, func(): return not catching[0], 400)
		var tossed := await catch_and_toss(p1, 120)
		catching[0] = false
		if tossed:
			await wait_until(func(): return bell.pressed, 60)
	return bell.pressed


## Pompadour stands guard at `guard_col` while twin-tails climbs to the staff door, then
## follows. Knocked off by a scissor? Climb again, like a person would.
func _both_climb(o: float, guard_col: float) -> bool:
	var dispenser: ScissorTurret = level.rooms[level.room_index].get_node("Dispenser")
	await wait_for_clear_window(p2, dispenser, 900)
	await walk_to(p2, o + guard_col * TILE)
	for attempt in 3:
		var climbing := [true]
		guard_until(p2, func(): return not climbing[0], 1500)
		await _climb_shelves(p1, o)
		climbing[0] = false
		await _ticks(2)
		if p1.global_position.y < 7 * TILE:
			break
		print("  (P1 knocked off the shelves, climbing again)")
	for attempt in 3:
		# Alone in the line of fire: jam the dispenser, then run for the shelves.
		await wait_for_clear_window(p2, dispenser, 900)
		await _climb_shelves(p2, o)
		if p2.global_position.y < 7 * TILE:
			break
		print("  (P2 knocked off the shelves, climbing again; %d hearts)" % p2.hp)
	return p1.global_position.y < 7 * TILE and p2.global_position.y < 7 * TILE


## The exit shelves of rooms 1 and 3: two one-way planks, then the counter by the staff door.
func _climb_shelves(p: Player, o: float) -> void:
	await walk_to(p, o + 20.5 * TILE)
	await jump_up(p)
	await walk_to(p, o + 22.6 * TILE)
	await jump_up(p)
	await walk_to(p, o + 27 * TILE)  # hops up onto the counter from the top shelf
