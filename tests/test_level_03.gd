extends PlayBot
## Bot playthrough of L3 "Wash & Blow-Dry": hair dryers (lift, carry lift; some blow in
## spells), shampoo showers (wet = no glide / no gel smash / heavy hair; dries by itself
## or at a dryer's nozzle; a shower pouring on a dryer stops its air), and room 4's
## dispenser sweeping the top.
## Room 3 is played both ways: direct (dryer climb + one long carry) and prepared
## (launch to the service shelf, lever raises the drying cart, two-stage carry).
## Counter-checks: pompadour alone can't cross either dye pool (her best jump + dash),
## wet hair dries without a restart, and a carry caught by a shower falls.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_level_03.gd

const LevelScene := preload("res://scenes/levels/level_03.tscn")


func _run() -> void:
	await load_level(LevelScene)
	await _room_1()
	if failed == 0:
		await _room_2()
	if failed == 0:
		await _room_3()
	if failed == 0:
		await _room_4()
	if failed == 0:
		await _room_3_prepared()
	begin_counter_checks()  # the rest are counter-checks that fall in the dye on purpose
	await _soaked_hair_dries_by_itself()
	await _pompadour_cant_cross_alone(1, 6, 9, 24)
	await _pompadour_cant_cross_alone(2, 4, 9, 27)
	await _pompadour_cant_leave_cart_alone()
	await _tails_alone_comes_back()
	await _restart_resets_cart()
	await _shower_drops_a_carry_mid_flight()
	finish()


## Dryer lifts P1 alone to the lever; then the big dryer lifts P1 carrying P2.
func _room_1() -> void:
	var room := level.get_node("Rooms/Room1")
	var o: float = room.global_position.x
	await walk_to(p1, o + 6.5 * TILE)
	hold(p1, "jump", true)
	hold(p1, "skill", true)
	check(await wait_until(func(): return p1.global_position.y < 5 * TILE, 240), "R1: the dryer lifts gliding twin-tails")
	# Steer right over the shelf (x=9-12), then let go of the direction and drift down onto it.
	hold(p1, "right", true)
	await wait_until(func(): return p1.global_position.x > o + 10 * TILE, 120)
	hold(p1, "right", false)
	await wait_until(func(): return p1.is_on_floor(), 180)
	for a in ["jump", "skill"]:
		hold(p1, a, false)
	check(p1.global_position.y < 6 * TILE, "R1: she glides onto the lever shelf")
	await walk_to(p1, o + 11 * TILE)
	await tap(p1, "skill")
	await _ticks(45)
	check(room.get_node("GateLever").is_on, "R1: the lever raises the gate")

	await walk_to(p1, o + 18.5 * TILE)
	await walk_to(p2, o + 17.6 * TILE)
	check(p1.global_position.y > 15 * TILE, "R1: P1 dropped off the shelf and went through the gate")
	var big: HairDryer = room.get_node("BigDryer")
	check(await wait_until(func(): return big.resting(), 400), "R1: the big dryer rests between spells")
	await wait_until(func(): return big.blowing(), 300)
	check(await _carry_up(o + 22 * TILE, 6), "R1: P1 carries P2 up the big dryer, as it comes on, to the 10-up exit ledge")
	await walk_to(p1, o + 23 * TILE)
	await walk_to(p2, o + 26 * TILE - 20)
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R1: his dash opens the gel on the ledge")
	if level.room_index == 0:
		await enter_exit(room, 1)
	else:
		await wait_until(func(): return not level._busy, 120)


## Shower timing on the counter for the carry; rinse curtain soaks P2, dryer, then the gel.
func _room_2() -> void:
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var shower: ShowerHead = room.get_node("TakeOffShower")
	# P2 waits at the counter's far end (getting wet doesn't matter to the one who hangs);
	# P1 waits on the top stair, outside the spray, and hops up when it stops.
	await walk_to(p2, o + 8.4 * TILE)
	await walk_to(p1, o + 4.6 * TILE)
	var rain: ShowerHead = room.get_node("PoolRain")
	# Go as the counter shower stops - when the pool rain will be off as they fly under it.
	check(await wait_until(func(): return not shower.is_active() and shower._cycle_time() < 0.15 and _dry_between(rain, 0.9, 2.0), 1800), "R2: a moment comes when both showers leave a gap")
	await walk_to(p1, o + 6.8 * TILE)
	check(not p1.is_wet(), "R2: P1 steps onto the counter between sprays, dry")
	check(await grab(p1, p2), "R2: P1 grabs P2 on the counter")
	check(await glide_jump(p1, o + 9 * TILE - 4, o + 24 * TILE, false), "R2: carry over the 15-wide dye between sprays")
	hold(p1, "skill", false)
	await _ticks(10)
	check(p1.alive and p2.alive, "R2: both land")

	var gel: BreakableWall = room.get_node("GelWall")
	var rinse: ShowerHead = room.get_node("RinseCurtain")
	# The careless way first: walk through while it sprays.
	await wait_until(func(): return rinse.is_active(), 300)
	await walk_to(p2, o + 28 * TILE - 20)
	check(p2.is_wet(), "R2: the rinse shower soaked P2")
	_face(p2, o + 40 * TILE)  # dash at the gel, not back toward the dye
	await tap(p2, "skill")
	await _ticks(30)
	check(is_instance_valid(gel) and gel.is_solid(), "R2: soggy pompadour bounces off the gel")
	# Back to the dryer (before the shower), then cross between sprays.
	await walk_to(p2, o + 25 * TILE)
	await _ticks(20)
	check(p2.is_wet(), "R2: drying takes a moment")
	check(await wait_until(func(): return not p2.is_wet(), 120), "R2: a second and a half at the dryer's nozzle dries P2")
	await wait_until(func(): return not rinse.is_active() and rinse._cycle_time() < 0.15, 400)
	await walk_to(p2, o + 28 * TILE - 20)
	check(not p2.is_wet(), "R2: crossing between sprays keeps P2 dry")
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R2: dry pompadour smashes the gel")
	await enter_exit(room, 2)


## Direct route: up the lift dryer through the column shower, then ONE carry over the
## basin from the take-off ledge, timed to the pool shower (the cart stays down).
func _room_3() -> void:
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var t0: float = level.level_time
	# Go whenever: if the spray catches them they drop back into the warm air, dry off
	# under it, and rise again once it stops ("wait for a gap" happens by itself). Soaked
	# just as they leave the column, they fall short of the ledge into the passage under
	# it - safe - and walk back for another go, like a person would.
	var up := false
	for attempt in 3:
		await walk_to(p2, o + 3.0 * TILE)
		await walk_to(p1, o + 4.0 * TILE)
		up = await _carry_up(o + 6.5 * TILE, 4, 900)
		if up or not (p1.alive and p2.alive):
			break
		print("  (direct climb: soaked off the column on try %d, back to the dryer)" % (attempt + 1))
	check(up, "R3 direct: P1 carries P2 up through the column shower onto the ledge")
	check(not (room.get_node("CartLever") as Lever).is_on, "R3 direct: the cart was never raised")
	await _long_carry(room, o)
	print("  ROUTE direct: cleared %.1f s into the room" % (level.level_time - t0))


## Spin Cycle: dash dry through the rinse curtain, ride the solo dryer to the power lever,
## then the hair-copter carry up the big dryer under the top shower.
func _room_4() -> void:
	await wait_until(func(): return level.room_index == 3 and not level._busy, 300)
	var room := level.get_node("Rooms/Room4")
	var o: float = room.global_position.x
	var rinse: ShowerHead = room.get_node("RinseCurtain")
	var big: HairDryer = room.get_node("BigDryer")
	check(not big.active, "R4: the big dryer starts switched off")
	check(rinse.is_active(), "R4: the rinse curtain never stops")
	var drying: HairDryer = room.get_node("DryingDryer")
	check(drying.blowing(), "R4: the curtain beside the drying dryer doesn't stop its air")
	await walk_to(p2, o + 6 * TILE)
	check(p2.is_wet(), "R4: nobody gets through the rinse curtain dry")
	check(await wait_until(func(): return not p2.is_wet(), 240), "R4: the drying dryer dries pompadour at its nozzle")
	await walk_to(p2, o + 7 * TILE - 20)
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R4: dry pompadour smashes the gel")
	await walk_to(p2, o + 17 * TILE)  # clear of the solo dryer: beside her he would be grabbed
	await walk_to(p1, o + 6 * TILE)
	check(await wait_until(func(): return not p1.is_wet(), 240), "R4: twin-tails dries off too")
	await walk_to(p1, o + 9.0 * TILE)
	# Ride up right behind a scissor (it sweeps the top) and while the dryer blows.
	var solo: HairDryer = room.get_node("SoloDryer")
	check(await wait_until(func(): return solo.blowing() and solo.cycle_on - fmod(solo._t + solo.cycle_phase, solo.cycle_on + solo.cycle_off) > 1.6 \
			and get_nodes_in_group("scissors").any(func(x): return not x.deflected and x.global_position.x > o + 12.5 * TILE and x.global_position.x < o + 15 * TILE), 1800),
			"R4: a moment comes with the solo dryer blowing and a scissor just past")
	await walk_to(p1, o + 10.5 * TILE, 60, false)
	hold(p1, "jump", true)
	hold(p1, "skill", true)
	check(await wait_until(func(): return p1.global_position.y < 5 * TILE, 240), "R4: the solo dryer lifts twin-tails")
	hold(p1, "right", true)
	await wait_until(func(): return p1.global_position.x > o + 14.3 * TILE, 120)
	hold(p1, "right", false)
	await wait_until(func(): return p1.is_on_floor(), 180)
	for a in ["jump", "skill"]:
		hold(p1, a, false)
	check(p1.global_position.y < 6 * TILE, "R4: she glides onto the lever shelf")
	await walk_to(p1, o + 15 * TILE, 120, false)
	await tap(p1, "skill")
	await _ticks(10)
	check(big.active, "R4: the power lever switches the big dryer on")
	var disp: ScissorTurret = room.get_node("Dispenser")
	var up := false
	for attempt in 4:
		# Wait beside the column, out of the spray; when it stops (the big dryer's air comes
		# back), grab him, step into the warm air and go up - behind a scissor.
		await walk_to(p1, o + 18.4 * TILE, 300, false)
		await walk_to(p2, o + 17.4 * TILE, 300, false)
		var top: ShowerHead = room.get_node("TopShower")
		await wait_until(func(): return not p1.is_wet() and not top.is_active() and top._cycle_time() < 0.3 \
				and not get_nodes_in_group("scissors").any(func(x): return not x.deflected and x.global_position.x < o + 21 * TILE), 1200)
		if not await grab(p1, p2): continue
		await walk_to(p1, o + 19.6 * TILE, 60, false)
		up = await _carry_up(o + 23 * TILE, 6, 900)
		if up or not (p1.alive and p2.alive):
			break
		print("  (spin cycle: soaked at the top on try %d, back into the warm air)" % (attempt + 1))
	check(up, "R4: the hair-copter carry reaches the 10-up exit ledge under the shower")
	# Soaked on the way up? Pompadour has to drip dry before his dash breaks the gel -
	# parrying the dispenser's scissors meanwhile (a parried one flies back and jams it).
	await walk_to(p1, o + 25 * TILE)
	await walk_to(p2, o + 23.6 * TILE, 120, false)
	check(await guard_until(p2, func(): return not p2.is_wet(), 600), "R4: pompadour's hair dries on the ledge while he parries")
	check(disp != null, "R4: the dispenser sweeps the top")
	await walk_to(p2, o + 26 * TILE - 20)
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("TopGel")), "R4: one more dry dash opens the top gel")
	walk_to(p2, o + 30.5 * TILE)
	await walk_to(p1, o + 29.5 * TILE)
	check(await wait_until(func(): return is_instance_valid(level.clear_scene), 300), "R4: both at the exit clear L3")


## From the ledge's lip to the cabinet in the basin, then on past the pool shower.
func _long_carry(room: Node, o: float) -> void:
	await walk_to(p2, o + 8.2 * TILE)
	await walk_to(p1, o + 7.4 * TILE)
	# Soaked in the column on the way up? Drip dry on the ledge first.
	check(await wait_until(func(): return not p1.is_wet(), 480), "R3: her hair is dry before the long carry")
	check(await grab(p1, p2), "R3: P1 grabs P2 at the ledge's edge")
	check(await glide_jump(p1, o + 9 * TILE - 4, o + 18 * TILE - 8, false), "R3: the long carry reaches the cabinet in the basin")
	await _on_from_cabinet(room, o)
	await _walk_into_exit(room)


## Both rest on the cabinet (P1 still holding P2): the last carry, right as the spray stops.
func _on_from_cabinet(room: Node, o: float) -> void:
	var pool_shower: ShowerHead = room.get_node("PoolShower")
	check(p1.carrying == p2 and p1.is_on_floor() and p1.global_position.y < 9 * TILE, "R3: the cabinet is a safe stop for both")
	await wait_until(func(): return not pool_shower.is_active() and pool_shower._cycle_time() < 0.15, 400)
	var landed := await glide_jump(p1, o + 20 * TILE - 4, o + 27 * TILE, false)
	# Gliding on into the exit door clears the room mid-air, which is a win too.
	var cleared_in_flight: bool = level.room_index == 3 or level._busy
	check(landed or cleared_in_flight, "R3: one more carry past the pool shower")
	hold(p1, "skill", false)
	await _ticks(10)
	check(p1.alive and p2.alive and (cleared_in_flight or p2.global_position.x > o + 26 * TILE), "R3: both make it across")


func _walk_into_exit(room: Node) -> void:
	if level.room_index == 2 and not level._busy:
		var exit_x: float = room.get_node("Exit").global_position.x
		walk_to(p2, exit_x + 48)
		await walk_to(p1, exit_x + 16)
	check(await wait_until(func(): return level.room_index == 3, 300), "R3: both at the exit move on to room 4")


## Prepared route: pompadour launches twin-tails onto the service shelf, she pulls the
## lever (the drying cart rises, its hood blows), drops back to the rim, carries
## pompadour onto the cart, rests, rides its warm air up, hovers, and glides over once
## the pool shower has stopped.
func _room_3_prepared() -> void:
	await load_level(LevelScene, 2)
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var t0: float = level.level_time
	var lever: Lever = room.get_node("CartLever")
	var cart: MovingBlock = room.get_node("DryingCart")
	var hood: HairDryer = room.get_node("DryingCart/CartDryer")
	check(not hood.active and cart.position.y > 14 * TILE, "R3 prepared: the cart starts sunk, its dryer off")
	await walk_to(p2, o + 10.8 * TILE)
	check(await climb_onto_head(p1, p2), "R3 prepared: P1 hops onto P2's head at the rim, under the shelf")
	await tap(p2, "skill")
	await wait_until(func(): return p1.velocity.y > 0.0, 90)
	await wait_until(func(): return p1.is_on_floor(), 120)
	check(p1.global_position.y < 5 * TILE and p1.global_position.y > 3 * TILE, "R3 prepared: the launch lands P1 on the service shelf")
	await walk_to(p1, o + 11.0 * TILE)
	await tap(p1, "skill")
	await _ticks(50)
	check(lever.is_on and hood.active and cart.position.y < 13 * TILE + 1, "R3 prepared: the lever raises the drying cart and switches its dryer on")
	# Safe way back: drop through the shelf to the rim (P2 steps out from under it).
	await walk_to(p2, o + 8.5 * TILE)
	hold(p1, "down", true)
	await _ticks(20)
	hold(p1, "down", false)
	await wait_until(func(): return p1.is_on_floor(), 120)
	check(p1.global_position.y > 12 * TILE and p1.alive, "R3 prepared: P1 drops back through the shelf to the rim")
	# Segment 1: both hop onto the cart (a carry boarding it would rise straight away).
	await walk_to(p2, o + 13.4 * TILE)
	await walk_to(p1, o + 12.6 * TILE)
	check(p1.is_on_floor() and p2.is_on_floor() and p1.global_position.y < 13 * TILE and p2.global_position.y < 13 * TILE, "R3 prepared: segment 1 - both board the cart (a safe stop)")
	await _ticks(60)   # rest and watch: nothing on the cart can hurt them
	check(await grab(p1, p2), "R3 prepared: P1 grabs P2 on the cart")
	check(p1.alive and p2.alive and not p1.is_wet(), "R3 prepared: resting on the cart is safe")
	# Segment 2: up the hood's warm air and over the basin.
	hold(p1, "jump", true)
	var high := await wait_until(func(): return p1.global_position.y < 4 * TILE, 300)
	hold(p1, "jump", false)
	check(high and p1.carrying == p2, "R3 prepared: the cart's warm air lifts the carry")
	# From this high they clear the whole basin, so leave between sprays.
	var pool_shower: ShowerHead = room.get_node("PoolShower")
	await wait_until(func(): return not pool_shower.is_active() and pool_shower._cycle_time() < 0.15, 400)
	hold(p1, "right", true)
	await wait_until(func(): return level.room_index == 3 or level._busy or p1.is_on_floor() and p1.global_position.x > o + 18 * TILE - 8, 300)
	for act in ["right", "skill"]:
		if act == "right" or p1.global_position.x > o + 26 * TILE:
			hold(p1, act, false)
	await _ticks(10)
	if level.room_index == 2 and not level._busy and p1.global_position.x < o + 26 * TILE:
		await _on_from_cabinet(room, o)   # a lower start stops over on the cabinet
	check(p1.alive and p2.alive and p1.hp == p1.max_hp and p2.hp == p2.max_hp, "R3 prepared: segment 2 - over the basin without a scratch")
	await _walk_into_exit(room)
	print("  ROUTE prepared: cleared %.1f s into the room" % (level.level_time - t0))


## Twin-tails glides over alone and leaves her friend behind: the exit's return dryer
## takes her back up and she glides home to the rim - no restart needed.
func _tails_alone_comes_back() -> void:
	await load_level(LevelScene, 2)
	var o: float = level.rooms[2].global_position.x
	# Out of her reach: holding skill next to him would take him along.
	await walk_to(p2, o + 0.8 * TILE, 600, false)
	await walk_to(p1, o + 4.0 * TILE)
	hold(p1, "skill", true)
	hold(p1, "jump", true)
	await wait_until(func(): return p1.global_position.y < 2.6 * TILE, 300)
	hold(p1, "jump", false)
	# Stop on the take-off ledge and leave when the pool shower stops: a dip in the dye
	# would mean starting over from the entry.
	await walk_to(p1, o + 8.0 * TILE)
	await wait_until(func(): return p1.is_on_floor(), 120)
	check(p1.carrying == null, "setup: twin-tails really is alone")
	var shower: ShowerHead = level.rooms[2].get_node("PoolShower")
	await wait_until(func(): return not shower.is_active() and shower._cycle_time() < 0.15, 400)
	hold(p1, "skill", false)
	await glide_jump(p1, o + 8.4 * TILE, o + 27 * TILE)
	check(p1.alive and p1.hp == p1.max_hp and p1.global_position.x > o + 27 * TILE and not level._busy, "alone: twin-tails can glide over without her friend (the exit waits for both)")
	await walk_to(p1, o + 31.5 * TILE)
	hold(p1, "skill", true)
	hold(p1, "jump", true)
	await wait_until(func(): return p1.global_position.y < 1.8 * TILE, 300)
	hold(p1, "jump", false)
	# Like on the way over: leave when the pool shower stops.
	await wait_until(func(): return not shower.is_active() and shower._cycle_time() < 0.15, 400)
	hold(p1, "left", true)
	await wait_until(func(): return p1.is_on_floor() or not p1.alive, 600)
	hold(p1, "left", false)
	hold(p1, "skill", false)
	await _ticks(5)
	check(p1.alive and p1.hp == p1.max_hp and p1.global_position.x < o + 12 * TILE, "alone: the return dryer lifts her back over to the start side (x=%.1f tiles)" % ((p1.global_position.x - o) / TILE))


## Restart after the lever: the cart sinks again, its dryer is off, the lever is back up.
func _restart_resets_cart() -> void:
	await load_level(LevelScene, 2)
	var lever: Lever = level.get_node("Rooms/Room3/CartLever")
	lever.interact(p1)   # rule check: the state under test is the reset, not the pull
	await _ticks(60)
	await press_action("restart")
	await _ticks(10)
	var room := level.get_node("Rooms/Room3")
	var hood: HairDryer = room.get_node("DryingCart/CartDryer")
	check(not (room.get_node("CartLever") as Lever).is_on and not hood.active and (room.get_node("DryingCart") as Node2D).position.y > 14 * TILE, "restart: the cart sinks back, lever and dryer reset")


## Counter-check: with the cart up, pompadour alone can't leave it for the landing: the cabinet
## floating over the basin stops his low line.
func _pompadour_cant_leave_cart_alone() -> void:
	var best := 0.0
	for air_dash_at in [19, 25, 31, 37]:
		for dash_first in [true, false]:
			await load_level(LevelScene, 2)
			var room := level.rooms[2]
			var o: float = room.global_position.x
			(room.get_node("CartLever") as Lever).interact(p1)  # rule check: cart up
			await _ticks(60)
			p2.global_position = Vector2(o + 12.5 * TILE, 13 * TILE - Player.HALF_SIZE.y)
			p2.velocity = Vector2.ZERO
			await _ticks(5)
			hold(p2, "right", true)
			if dash_first:
				await tap(p2, "skill")
				await wait_until(func(): return p2.ability._dash_left <= 0.0, 30)
			else:
				await wait_until(func(): return p2.global_position.x > o + 13.6 * TILE, 60)
			hold(p2, "jump", true)
			# Reach = how far her front is when her feet sink to the landing's top.
			var reach := 0.0
			for i in air_dash_at:
				await physics_frame
			await tap(p2, "skill")
			for i in 240:
				if not p2.alive or p2.is_on_floor():
					break
				if reach == 0.0 and p2.velocity.y > 0.0 and p2.global_position.y + Player.HALF_SIZE.y >= 13 * TILE:
					reach = p2.global_position.x + Player.HALF_SIZE.x - o
				await physics_frame
			for a in ["right", "jump"]:
				hold(p2, a, false)
			if p2.alive and p2.global_position.x > o + 27 * TILE:
				reach = 99 * TILE   # she made it
			best = maxf(best, reach)
	check(best < 27 * TILE - 16, "solo (cart): pompadour's best jump + dashes from the cart falls short of the landing (front at x=%.2f tiles when level with it, landing 27)" % (best / TILE))


## No restart needed: P1 soaked on R2's counter dries by herself a few seconds later.
func _soaked_hair_dries_by_itself() -> void:
	await load_level(LevelScene, 1)
	var o: float = level.rooms[1].global_position.x
	var shower: ShowerHead = level.rooms[1].get_node("TakeOffShower")
	await walk_to(p1, o + 7.5 * TILE)
	await wait_until(func(): return shower.is_active(), 300)
	await _ticks(5)
	check(p1.is_wet(), "wet: the counter shower soaks P1")
	hold(p1, "skill", true)
	hold(p1, "jump", true)
	await _ticks(20)
	check(not p1.ability.is_gliding(), "wet: soaked twin-tails can't glide")
	hold(p1, "skill", false)
	hold(p1, "jump", false)
	await walk_to(p1, o + 4.4 * TILE)
	check(await wait_until(func(): return not p1.is_wet(), int(7.5 * 60)), "wet: off the counter, her hair dries by itself within 7.5 s")


## Counter-check for room index `room`: P2 alone, from the take-off ledge whose edge is at
## `edge_col` (top row `top_row`), tries the best measured jump-dash (ground dash to the
## lip, jump as it ends, one air dash later); she must not reach the landing at `land_col`.
func _pompadour_cant_cross_alone(room: int, top_row: int, edge_col: int, land_col: int) -> void:
	var best := 0.0
	for air_dash_at in [20, 26, 30, 35, 40]:
		await load_level(LevelScene, room)
		var o: float = level.rooms[room].global_position.x
		p2.global_position = Vector2(o + (edge_col - 3) * TILE, top_row * TILE - Player.HALF_SIZE.y)
		p2.velocity = Vector2.ZERO
		await _ticks(5)
		hold(p2, "right", true)
		await wait_until(func(): return p2.global_position.x + Player.HALF_SIZE.x >= o + edge_col * TILE - 120.0, 120)
		await tap(p2, "skill")
		await wait_until(func(): return p2.ability._dash_left <= 0.0, 30)
		hold(p2, "jump", true)
		await _ticks(air_dash_at)
		await tap(p2, "skill")
		await wait_until(func(): return not p2.alive or p2.is_on_floor(), 240)
		for a in ["right", "jump"]:
			hold(p2, a, false)
		best = maxf(best, p2.global_position.x - o if p2.alive else 0.0)
	check(best < land_col * TILE, "solo (room %d): pompadour's best jump + air dash falls short of the landing (best x=%.1f tiles, landing %d)" % [room + 1, best / TILE, land_col])


## R3's pool shower turns on while the carry is under it: wet tails stop gliding, both fall.
func _shower_drops_a_carry_mid_flight() -> void:
	await load_level(LevelScene, 2)
	var o: float = level.rooms[2].global_position.x
	var pool_shower: ShowerHead = level.rooms[2].get_node("PoolShower")
	p1.global_position = Vector2(o + 7.0 * TILE, 4 * TILE - Player.HALF_SIZE.y)
	p2.global_position = Vector2(o + 7.8 * TILE, 4 * TILE - Player.HALF_SIZE.y)
	await _ticks(5)
	hold(p1, "skill", true)
	await _ticks(2)
	# Take off 0.9 s before the spray starts: it's pouring by the time they get there.
	await wait_until(func(): return absf(pool_shower._cycle_time() - (pool_shower.off_time - 0.9)) < 0.02, 400)
	await glide_jump(p1, o + 9 * TILE - 4, o + 27 * TILE, false)
	hold(p1, "skill", false)
	check(p1.hp < p1.max_hp or p2.hp < p2.max_hp, "flying into the running shower soaks P1 and drops the carry into the dye")


## True if `shower` will be off for the whole window [now + from, now + to] seconds.
func _dry_between(shower: ShowerHead, from: float, to: float) -> bool:
	var t := from
	while t <= to:
		if fmod(shower._t + t + shower.phase, shower.off_time + shower.on_time) >= shower.off_time:
			return false
		t += 0.1
	return true


## Carry P2 (standing beside P1) up the dryer P1 is in, then glide right onto the ledge
## at ledge_x (top row ledge_row). Returns true once both stand on it.
func _carry_up(ledge_x: float, ledge_row: int, max_ticks := 600) -> bool:
	var ledge_top := ledge_row * TILE
	var room_at_start := level.room_index
	hold(p1, "skill", true)
	await _ticks(2)
	if p1.carrying != p2:
		return false
	hold(p1, "jump", true)
	# Rise until P1's feet are well above the ledge (dropping back under a shower is fine).
	var high := await wait_until(func(): return p1.global_position.y + Player.HALF_SIZE.y < ledge_top - 1.5 * TILE, max_ticks)
	hold(p1, "right", true)
	for i in 300:
		if p1.is_on_floor() and p1.global_position.x > ledge_x + 16.0:
			break
		if level.room_index != room_at_start:
			break
		await physics_frame
	for a in ["jump", "skill", "right"]:
		hold(p1, a, false)
	await _ticks(10)
	if level.room_index != room_at_start:
		return true
	return high and p1.alive and p2.alive and p1.global_position.y < ledge_top and p2.global_position.y < ledge_top
