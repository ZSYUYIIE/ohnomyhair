extends PlayBot
## Bot playthrough of L1: drives both players with simulated input through all
## three rooms (R3: the sling-dash combo) and checks each puzzle step. Exits non-zero if any step fails.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_level_01.gd

const LevelScene := preload("res://scenes/levels/level_01.tscn")


func _run() -> void:
	await load_level(LevelScene)
	check(p1.is_on_floor() and p2.is_on_floor(), "both players spawn on the floor")

	await _room_1()
	if failed == 0:
		await _room_2()
	if failed == 0:
		await _room_3()
	if failed == 0:
		await _room_4()
	begin_counter_checks()  # the rest are counter-checks that die on purpose
	if failed == 0:
		await _carry_alone_fails()
	if failed == 0:
		await _death_respawns()

	finish()


func _room_1() -> void:
	var room := level.get_node("Rooms/Room1")
	await walk_to(p2, 11 * TILE - 20)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R1: pompadour dash smashes the gel wall")

	await walk_to(p1, 14 * TILE)
	check(await glide_jump(p1, 16 * TILE - 4, 26 * TILE + 16), "R1: twin-tails glides over the 10-tile pit")
	await walk_to(p1, 27 * TILE + 16)
	await tap(p1, "skill")
	check(room.get_node("Lever").is_on, "R1: twin-tails pulls the lever")
	await _ticks(60)

	await walk_to(p2, 28 * TILE)
	check(p2.global_position.y < 12 * TILE, "R1: pompadour crosses the lowered bridge")
	await enter_exit(room, 1)


func _room_2() -> void:
	var room := level.get_node("Rooms/Room2")
	var o: float = room.global_position.x
	await walk_to(p2, o + 7.3 * TILE)
	await walk_to(p1, o + 6 * TILE)
	check(await grab(p1, p2), "R2: twin-tails grabs pompadour")
	# Sloppy on purpose (real players did this): P1 only taps jump, P2 mashes jump while carried.
	hold(p2, "jump", true)
	check(await glide_jump(p1, o + 9 * TILE - 4, o + 18 * TILE, false, 6), "R2: sloppy carry (tap jump, P2 mashing jump) still crosses the dye")
	hold(p2, "jump", false)
	hold(p1, "skill", false)
	await _ticks(10)
	check(p2.alive and p2.global_position.x > o + 17 * TILE, "R2: pompadour lands safely")

	await walk_to(p2, o + 20 * TILE)
	check(await climb_onto_head(p1, p2), "R2: twin-tails stands on pompadour's head")
	await launch_onto(p1, p2, o + 24 * TILE + 16)
	check(p1.global_position.y < 7 * TILE, "R2: launch puts twin-tails on the cliff")
	await tap(p1, "skill")
	await _ticks(60)
	check(room.get_node("Lever").is_on, "R2: lever raises the step")
	await walk_to(p2, o + 25.5 * TILE)
	check(p2.global_position.y < 7 * TILE, "R2: pompadour climbs the step onto the cliff")
	await walk_to(p2, o + 27 * TILE - 20)
	await tap(p2, "skill")
	await _ticks(30)
	check(not is_instance_valid(room.get_node_or_null("GelWall")), "R2: his dash opens the gel on the cliff")
	await enter_exit(room, 2)


## Carry off a counter whose edge is at `edge_col` and fling P2 through the curtain 6 tiles
## out; P1, lighter now, glides through the hole. The landing starts at `land_col`.
func _sling_through(o: float, edge_col: int, land_col: int, label: String) -> void:
	await walk_to(p2, o + (edge_col - 2) * TILE)
	await walk_to(p1, o + (edge_col - 3) * TILE)
	check(await grab(p1, p2), label + ": twin-tails grabs pompadour on the counter")
	hold(p1, "right", true)
	await wait_until(func(): return p1.global_position.x >= o + (edge_col - 1) * TILE + 10, 120)
	hold(p1, "jump", true)
	await wait_until(func(): return p1.global_position.x >= o + (edge_col + 2.5) * TILE, 120)
	await tap(p2, "skill")
	check(p2.carried_by == null, label + ": P2 presses skill while hanging and gets flung")
	await wait_until(func(): return not p2.ability.is_slinging(), 60)
	check(p2.global_position.x > o + land_col * TILE, label + ": the sling dash punches through the gel curtain")
	await wait_until(func(): return p1.is_on_floor(), 240)
	for a in ["right", "jump", "skill"]:
		hold(p1, a, false)
	await _ticks(20)
	check(p1.alive and p2.alive and p1.global_position.x > o + land_col * TILE, label + ": twin-tails glides through the hole before it closes")


## Gel Curtain: the sling dash, then a launch to the gate lever under the ceiling.
func _room_3() -> void:
	var room := level.get_node("Rooms/Room3")
	var o: float = room.global_position.x
	var curtain: BreakableWall = room.get_node("GelCurtain")
	await walk_to(p2, o + 12 * TILE)
	await walk_to(p1, o + 11 * TILE)
	check(p1.global_position.y < 7 * TILE and p2.global_position.y < 7 * TILE, "R3: both climb the stairs onto the counter")
	await _sling_through(o, 14, 22, "R3")
	await _ticks(150)
	check(curtain.is_solid(), "R3: the curtain grows back behind them")

	if p1.global_position.y > 4 * TILE:  # the bob can carry her straight onto the shelf
		await walk_to(p2, o + 25.5 * TILE)
		check(await climb_onto_head(p1, p2), "R3: twin-tails stands on pompadour's head under the lever shelf")
		await tap(p2, "skill")
		await _ticks(10)
		await wait_until(func(): return p1.is_on_floor(), 180)
	check(p1.global_position.y < 4 * TILE, "R3: the launch lands her on the lever shelf")
	await walk_to(p1, o + 25.5 * TILE)
	await tap(p1, "skill")
	await _ticks(50)
	check(room.get_node("GateLever").is_on, "R3: her lever opens the gate")
	await enter_exit(room, 3)


## Split Ends: launch, a spring lever that only holds the step for a moment, a sling dash
## through a regrowing curtain, and a regrowing gel wall both must pass close together.
func _room_4() -> void:
	var room := level.get_node("Rooms/Room4")
	var o: float = room.global_position.x
	var lever: Lever = room.get_node("StepLever")
	await walk_to(p2, o + 3.6 * TILE)
	check(await climb_onto_head(p1, p2), "R4: twin-tails stands on pompadour's head")
	await launch_onto(p1, p2, o + 9 * TILE)
	check(p1.global_position.y < 7 * TILE, "R4: the launch puts twin-tails on the counter")
	await walk_to(p2, o + 5 * TILE)
	await walk_to(p1, o + 6 * TILE + 20)
	await tap(p1, "skill")
	check(lever.is_on, "R4: twin-tails pulls the spring lever")
	await walk_to(p1, o + 10.5 * TILE)
	await _ticks(40)
	await walk_to(p2, o + 9 * TILE)
	check(p2.global_position.y < 7 * TILE, "R4: pompadour rides the step and hops onto the counter in time")
	check(await wait_until(func(): return not lever.is_on, 300), "R4: the lever springs back by itself")
	await _sling_through(o, 12, 20, "R4")
	await walk_to(p1, o + 23 * TILE)
	await walk_to(p2, o + 25 * TILE - 20)
	_face(p2, o + 30 * TILE)
	await tap(p2, "skill")
	await _ticks(20)
	check(not room.get_node("GelWall").is_solid(), "R4: pompadour's dash opens the gel wall")
	walk_to(p2, o + 30.5 * TILE)
	await walk_to(p1, o + 29.5 * TILE)
	check(await wait_until(func(): return level.banner.text.contains("CLEAR!"), 120), "R4: both slip through before it regrows and clear L1")


## Without the fling: a plain carry flies into the curtain and drops both into the dye.
func _carry_alone_fails() -> void:
	await load_level(LevelScene, 2)
	var o: float = level.get_node("Rooms/Room3").global_position.x
	await walk_to(p2, o + 12 * TILE)
	await walk_to(p1, o + 11 * TILE)
	hold(p1, "skill", true)
	await _ticks(2)
	hold(p1, "right", true)
	await wait_until(func(): return p1.global_position.x >= o + 13 * TILE + 10, 120)
	hold(p1, "jump", true)
	await wait_until(func(): return not p1.alive or not p2.alive or p1.hp < p1.max_hp or p2.hp < p2.max_hp, 300)
	for a in ["right", "jump", "skill"]:
		hold(p1, a, false)
	check(p1.global_position.x < o + 20 * TILE, "R3: a carry without the fling can't get past the curtain")
	await _ticks(60)


## Hair dye costs one heart and puts the friend back where they came in; losing the last
## heart opens the popup, and "Restart room" rebuilds the room (props reset), keeps the
## room and counts the death.
func _death_respawns() -> void:
	await load_level(LevelScene, 1)
	var lever: Lever = level.get_node("Rooms/Room2/Lever")
	lever.interact(p1)
	check(lever.is_on, "setup: the room-2 lever is pulled")
	await _ticks(10)
	var dye: Node2D = level.get_node("Rooms/Room2/DyePool")
	var entry := p2.global_position
	var mate := p1.global_position
	# Standing on the take-off ledge first: that ledge must not become the return point.
	p2.global_position = level.rooms[1].global_position + Vector2(240, 11 * TILE - Player.HALF_SIZE.y)
	await _ticks(30)
	p2.global_position = dye.global_position + Vector2(100, 20)
	check(await wait_until(func(): return p2.hp == p2.max_hp - 1, 30), "dye costs exactly one heart")
	check(p2.alive and not level.menu.is_open() and not paused, "with hearts left, dye is not a restart")
	await _ticks(20)
	check(p2.is_on_floor() and p2.global_position.distance_to(entry) < 8.0, "the friend is back where they came into the room")
	check(p1.global_position.distance_to(mate) < 8.0 and lever.is_on, "the other friend and the pulled lever stay as they are")
	check(p2.hp == p2.max_hp - 1, "landing back at the entry costs nothing more")
	for i in 2:
		await _ticks(10)
		p2.global_position = dye.global_position + Vector2(100, 20)
		await wait_until(func(): return p2.hp == p2.max_hp - 2 - i, 30)
	check(not p2.alive and p2.hp == 0, "the last heart lost in dye ends the attempt")
	check(await choose_on_death("Restart room"), "a death opens the restart / main menu popup")
	check(not paused, "restarting unpauses the game")
	check(level.room_index == 1 and p1.alive and p2.alive, "restart keeps the room and both are back")
	check(not level.get_node("Rooms/Room2/Lever").is_on, "restart resets the room: the lever is back up")
	check(level.deaths == 1, "the death is counted across the restart")
	var spawn: Vector2 = level.rooms[1].spawn_point(2)
	check(p2.global_position.distance_to(spawn) < 4.0, "restart puts P2 back at the room spawn")
