extends PlayBot
## Bot playthrough of L3 "Wash & Blow-Dry": hair dryers (lift, carry lift; some blow in
## spells), shampoo showers (wet = no glide / no gel smash / heavy hair; dries by itself
## or at a dryer's nozzle; a shower pouring on a dryer stops its air), and room 4's
## dispenser sweeping the top.
## Pompadour's props: water valves (a dash shuts their showers for a few seconds) and a
## dryer on wheels (a dash rolls it). Room 3 is played both ways: the valve route (dryer
## climb + long carries) and the cart route (roll the dryer out to the rim, ride it up).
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


## The valve lesson: pompadour shuts both showers over the flight, then the carry; on
## the far side a soaked dash bounces off the gel, and a dry one through the shut rinse breaks it.
func _room_2() -> void:
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	var counter: ShowerHead = room.get_node("TakeOffShower")
	var rain: ShowerHead = room.get_node("PoolRain")
	var valve: WaterValve = room.get_node("FlightValve")
	check(counter.is_active() and rain.is_active(), "R2: both showers over the flight pour until the valve is shut")
	await walk_to(p1, o + 4.6 * TILE)   # the top stair, outside the spray
	await walk_to(p2, o + 3.4 * TILE)   # the first stair, under the valve
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(4)
	check(valve.is_shut() and not counter.is_active() and not rain.is_active(), "R2: pompadour's dash turns the valve: both showers stop")
	await walk_to(p2, o + 8.4 * TILE)
	await walk_to(p1, o + 6.8 * TILE)
	check(not p1.is_wet(), "R2: P1 steps onto the counter dry")
	check(await grab(p1, p2), "R2: P1 grabs P2 on the counter")
	check(await glide_jump(p1, o + 9 * TILE - 4, o + 24 * TILE, false), "R2: carry over the 15-wide dye while the water is off")
	hold(p1, "skill", false)
	await _ticks(10)
	check(p1.alive and p2.alive, "R2: both land")

	var gel: BreakableWall = room.get_node("GelWall")
	var rinse: ShowerHead = room.get_node("RinseCurtain")
	# The careless way first: through the rinse while it pours.
	await wait_until(func(): return rinse.is_active(), 300)
	await walk_to(p2, o + 28 * TILE - 20)
	check(p2.is_wet(), "R2: the rinse curtain soaked P2")
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(is_instance_valid(gel) and gel.is_solid(), "R2: soggy pompadour bounces off the gel")
	# Out of the water, dry off; a dash at the valve stops there (never off the landing
	# into the dye), then through the shut rinse to the gel.
	await walk_to(p2, o + 25.2 * TILE)   # just right of the wheel, clear of the rinse
	check(await wait_until(func(): return not p2.is_wet(), 480), "R2: his hair dries by itself out of the water")
	_face(p2, o + 20 * TILE)
	await tap(p2, "skill")
	await _ticks(20)
	check((room.get_node("RinseValve") as WaterValve).is_shut(), "R2: a dash at the rinse valve turns it")
	check(p2.alive and p2.global_position.x > o + 24 * TILE and p2.is_on_floor(), "R2: and stops him at the wheel, still on the landing")
	await walk_to(p2, o + 28 * TILE - 20, 120, false)
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R2: dry pompadour smashes the gel")
	await enter_exit(room, 2)


## Valve route: pompadour shuts the column shower, the carry rides the lift dryer onto the
## take-off ledge, a long carry to the cabinet, one more past the pool shower.
func _room_3() -> void:
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var t0: float = level.level_time
	# Go whenever: if the spray catches them they drop back into the warm air, dry off
	# under it, and rise again once it stops ("wait for a gap" happens by itself). Soaked
	# just as they leave the column, they fall short of the ledge into the passage under
	# it - safe - and walk back for another go, like a person would.
	var column: ShowerHead = room.get_node("ColumnShower")
	var cart: RollingDryer = room.get_node("DryerCart")
	var cart_x := cart.position.x
	var up := false
	for attempt in 3:
		await walk_to(p2, o + 2.3 * TILE)
		_face(p2, o - 40)
		await tap(p2, "skill")
		await _ticks(4)
		check(not column.is_active(), "R3 valve: the dash at the valve stops the column shower")
		await walk_to(p2, o + 3.0 * TILE)
		await walk_to(p1, o + 4.0 * TILE)
		up = await _carry_up(o + 6.5 * TILE, 4, 900)
		if up or not (p1.alive and p2.alive):
			break
		print("  (valve climb: soaked off the column on try %d, back to the valve)" % (attempt + 1))
	check(up, "R3 valve: P1 carries P2 up the lift dryer onto the ledge while the water is off")
	check(is_equal_approx(cart.position.x, cart_x), "R3 valve: the dryer cart was never moved")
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
	var gel: BreakableWall = room.get_node("GelWall")
	var valve: WaterValve = room.get_node("HighValve")
	check(gel.size.y >= 15 * TILE, "R4: the gel reaches the ceiling - no flying over it")
	# Up the lift dryer at the start, carrying him; at the top he sling-dashes the valve.
	await walk_to(p2, o + 2.4 * TILE, 120, false)
	await walk_to(p1, o + 1.4 * TILE, 120, false)
	check(await grab(p1, p2), "R4: P1 grabs P2 in the lift dryer")
	hold(p1, "jump", true)
	check(await wait_until(func(): return p1.global_position.y < 4.6 * TILE, 360), "R4: the lift dryer carries them up to the valve's height")
	await _ticks(20)
	_face(p1, o + 40 * TILE)
	await tap(p2, "skill")
	await _ticks(30)
	hold(p1, "jump", false)
	hold(p1, "skill", false)
	check(valve.is_shut() and not rinse.is_active(), "R4: the sling dash turns the high valve: the rinse stops")
	await wait_until(func(): return p2.is_on_floor(), 180)
	if is_instance_valid(room.get_node_or_null("GelWall")) and gel.is_solid():
		# The fling didn't reach the gel: down on the floor he dashes it while the water is off.
		await walk_to(p2, o + 7 * TILE - 20, 120, false)
		_face(p2, o + 40 * TILE)
		await tap(p2, "skill")
		await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")) or not gel.is_solid(), "R4: dry pompadour gets through the gel")
	await walk_to(p2, o + 17 * TILE)  # clear of the solo dryer: beside her he would be grabbed
	await wait_until(func(): return p1.is_on_floor(), 240)
	# Through the rinse (maybe pouring again), then dry off at the solo dryer's nozzle.
	await walk_to(p1, o + 10.5 * TILE)
	check(await wait_until(func(): return not p1.is_wet(), 600), "R4: twin-tails is dry before the solo dryer")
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


## Cart route: pompadour rams the dryer cart out from under the ledge to the wedge at the
## rim; its warm air now reaches the ceiling, the carry rides it up and glides out over the
## basin onto the cabinet, then on past the pool shower.
func _room_3_prepared() -> void:
	await load_level(LevelScene, 2)
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var t0: float = level.level_time
	var cart: RollingDryer = room.get_node("DryerCart")
	await _ticks(5)
	check(cart.dryer.size.y < 6 * TILE, "R3 cart: parked under the ledge, its warm air stops at the ledge")
	await walk_to(p2, o + 5.0 * TILE)
	_face(p2, o + 40 * TILE)
	await tap(p2, "skill")
	await wait_until(func(): return cart.rolling, 30)
	check(cart.rolling, "R3 cart: pompadour's dash sets the cart rolling")
	await wait_until(func(): return not cart.rolling, 120)
	check(cart.position.x > 9.5 * TILE and cart.position.x < 11.5 * TILE, "R3 cart: the wedge stops it at the rim (x=%.1f tiles)" % (cart.position.x / TILE))
	check(cart.dryer.size.y > 10 * TILE, "R3 cart: out from under the ledge its warm air reaches the ceiling")
	var cx: float = cart.global_position.x
	await walk_to(p2, cx - 18.0, 120, false)
	await walk_to(p1, cx + 14.0, 120, false)
	# On the way she walked under the column shower: the cart's nozzle dries her first.
	check(await wait_until(func(): return not p1.is_wet(), 240), "R3 cart: soaked on the way, she dries at the cart's nozzle")
	check(await grab(p1, p2), "R3 cart: P1 grabs P2 in the cart's warm air")
	hold(p1, "skill", true)
	hold(p1, "jump", true)
	var high := await wait_until(func(): return p1.global_position.y < 3.5 * TILE, 360)
	hold(p1, "jump", false)
	check(high and p1.carrying == p2, "R3 cart: the cart's warm air lifts the carry to the top")
	# Out over the basin, then steer onto the cabinet (2 tiles wide) on the way down.
	hold(p1, "right", true)
	await wait_until(func(): return p1.global_position.x > o + 16.5 * TILE or not p1.alive, 300)
	hold(p1, "right", false)
	for i in 300:
		if p1.is_on_floor() or not p1.alive: break
		var x := p1.global_position.x - o
		hold(p1, "left", x > 19.1 * TILE)
		hold(p1, "right", x < 18.5 * TILE)
		await physics_frame
	for a in ["left", "right"]: hold(p1, a, false)
	await _ticks(10)
	if level.room_index == 2 and not level._busy and p1.global_position.x < o + 26 * TILE:
		await _on_from_cabinet(room, o)
	check(p1.alive and p2.alive and p1.hp == p1.max_hp and p2.hp == p2.max_hp, "R3 cart: over the basin without a scratch")
	await _walk_into_exit(room)
	print("  ROUTE cart: cleared %.1f s into the room" % (level.level_time - t0))


## Twin-tails glides over alone and leaves her friend behind: the exit's return dryer
## takes her back up and she glides home to the rim - no restart needed.
func _tails_alone_comes_back() -> void:
	await load_level(LevelScene, 2)
	var o: float = level.rooms[2].global_position.x
	# He shuts the column shower for her, then stays out of her reach (holding skill next
	# to him would take him along).
	await walk_to(p2, o + 2.3 * TILE, 600, false)
	_face(p2, o - 40)
	await tap(p2, "skill")
	await _ticks(10)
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


## Restart after rolling the cart out: it's back under the ledge.
func _restart_resets_cart() -> void:
	await load_level(LevelScene, 2)
	var cart: RollingDryer = level.get_node("Rooms/Room3/DryerCart")
	var start_x := cart.position.x
	cart.push(1.0)   # rule check: the state under test is the reset, not the push
	await _ticks(90)
	check(cart.position.x > start_x + TILE, "restart setup: the cart rolled out")
	await press_action("restart")
	await _ticks(10)
	cart = level.get_node("Rooms/Room3/DryerCart")
	check(is_equal_approx(cart.position.x, start_x) and not cart.rolling, "restart: the dryer cart is back under the ledge")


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
