extends LevelBuilder
## Generates L3 "Wash & Blow-Dry": res://scenes/levels/level_03.tscn.
## New salon mechanics (docs/levels/level_03.md):
##   hair dryers - warm air lifts a gliding twin-tails, slower when she carries a friend
##                 (pompadour riding on her head goes up at full speed: "Hair-copter");
##   shampoo showers - soak you for a few seconds: wet twin-tails can't glide (so can't
##                 carry), wet pompadour can't smash gel, and wet hair is heavy (lower
##                 jumps). A dryer's nozzle dries you in a second and a half; a shower
##                 pouring on a dryer stops its warm air.
## Room 1 teaches the dryer, room 2 the shower, room 3 tests both together, and room 4
## chains all of it with a powered dryer under a shower.
## Measured reach (one air dash per jump): from 6 up, pompadour alone clears 13.0 tiles and
## a carry 15.7; from 12 up, 15.0 vs 23.4. The dye pools sit between those numbers.
## A launch tops out 9.4 tiles up, so ledges only warm air may reach are 10 up.
## Rerunning OVERWRITES the scene (see LevelBuilder).
## Run: godot --headless --path . --script res://tools/build_level_03.gd


func _configure() -> void:
	level_name = "Level03"
	level_title = "LEVEL 3 - Wash & Blow-Dry"
	next_level = "res://scenes/levels/level_06.tscn"
	scene_path = "res://scenes/levels/level_03.tscn"
	tile_atlas = "res://assets/art/l3/tiles_poster.svg"
	tileset_path = "res://assets/art/l3/salon_tileset.tres"


func _rooms() -> Array:
	return [_room_1(), _room_2(), _room_3(), _room_4()]


## Room 1: a dryer lifts P1 alone to a lever shelf (the gate opens for both).
## Then the exit ledge is 10 up: P1 grabs P2 and the big dryer lifts them both, slowly -
## and the big dryer blows in spells: start the carry as it comes on.
## Up there only pompadour's dash opens the last gel wall.
func _room_1() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room1", "1 - Blow-Dry Bar", Color("fbe9de"), "res://assets/art/l3/bg_l3_01_blow_dry.png"), W, H)
	rb.spawn(1, 2, 16)
	rb.spawn(2, 4, 16)
	rb.dryer("SoloDryer", 6, 4, 2, 15)
	rb.solid(9, 6, 12, 7)         # lever shelf, 10 up: only the warm air gets you there
	var lever := rb.lever("GateLever", 11, 5)
	rb.solid(14, 1, 14, 9)        # wall above the gate
	rb.block("Gate", 14, 10, 1, 6, Vector2i(0, -5), lever, true)
	var big1 := rb.dryer("BigDryer", 18, 3, 2, 15)
	big1.cycle_on = 3.6          # a carry needs about 2.6 s to the top
	big1.cycle_off = 1.8
	rb.solid(22, 6, 32, 15)       # exit ledge, 10 up
	rb.gel_wall("GelWall", 26, 1, 2, 5)
	rb.exit(29, 1, DOOR.x, DOOR.y)
	rb.gate("Lever shelf 10 up", ["glide"])
	rb.gate("Gate lever", ["lever"])
	rb.gate("Exit ledge 10 up, both friends", ["hair_copter"], {"rise": 10})
	rb.gate("Gel wall on the exit ledge", ["dash_gel"])
	rb.hint("{tt}: jump and hold {tt.skill}\nin warm air to rise.", Vector2(30, 230), Vector2(340, 76))
	rb.hint("Carry your friend up while it blows.\nRiding on your head rises faster.", Vector2(480, 40), Vector2(360, 76))
	rb.decor("mirror", Vector2(96, 140), DecorPiece.Anchor.WALL)
	rb.decor("ch3_wash_basin", Vector2(364, 16 * TILE))
	rb.decor("stool", Vector2(520, 16 * TILE))
	rb.decor("hair_pink", Vector2(670, 16 * TILE))
	rb.decor("lamp", Vector2(760, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("wall_shelf", Vector2(596, 220), DecorPiece.Anchor.WALL)
	rb.decor("clock", Vector2(560, 100), DecorPiece.Anchor.WALL)
	return rb


## Room 2: the shower lesson. A timed shower soaks the 7-up take-off counter: wet tails
## can't glide, so the carry over the 15-wide dye (too wide for pompadour alone) has to go
## between sprays - and a second shower rains on the middle of the pool on the same beat,
## a moment later: take off as the counter dries and it stops before you reach it. Soaked? Step down - hair dries by itself.
## Far side: a soggy pompadour bounces off gel. The dryer before the rinse shower dries
## you at once; cross between sprays and smash the gel.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - Shampoo Station", Color("e2f1f4"), "res://assets/art/l3/bg_l3_02_shampoo.png"), W, H)
	rb.solid(0, 13, 2, 16)        # start floor
	rb.solid(3, 11, 3, 16)        # stairs up to the counter
	rb.solid(4, 9, 5, 16)
	rb.solid(6, 6, 8, 16)         # take-off counter, 7 up
	rb.dye_pool("DyePool", 9, 14, 15, 2)
	rb.solid(24, 13, 32, 16)      # landing
	rb.spawn(1, 1, 13)
	rb.spawn(2, 2, 13)
	rb.shower("TakeOffShower", 6, 1, 3, 5, 2.3, 1.3)
	# Same 3.6 s beat as the counter, a relay: it still pours 0.8 s after the counter stops,
	# then stays off just as a carry launched from the counter flies through.
	rb.shower("PoolRain", 16, 1, 2, 13, 2.6, 1.0, 2.8)
	rb.dryer("DryingDryer", 24, 9, 2, 12)
	rb.shower("RinseCurtain", 26, 1, 2, 12, 2.6, 1.2, 0.9)
	rb.gel_wall("GelWall", 28, 7, 2, 6)
	rb.exit(30, 8, DOOR.x, DOOR.y)
	rb.gate("15-wide dye pool from 7 up, both friends", ["carry"], {"gap": 15, "drop": 7})
	rb.gate("Shower over the take-off counter", ["walk"])
	rb.gate("Shower over the middle of the pool", ["carry"])
	rb.gate("Gel wall behind a shower", ["dash_gel"])
	rb.hint("Wet tails cannot glide or carry.\nFly when both showers are off.", Vector2(300, 60), Vector2(330, 52))
	rb.hint("Wet Pompadour cannot break gel.\nUse the dryer first.", Vector2(560, 180), Vector2(300, 52))
	rb.decor("poster", Vector2(780, 110), DecorPiece.Anchor.WALL)
	rb.decor("lamp", Vector2(500, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("big_shelf", Vector2(600, 310), DecorPiece.Anchor.WALL)
	rb.decor("mirror", Vector2(400, 180), DecorPiece.Anchor.WALL)
	return rb


## Room 3: two complete ways across the dye basin (docs/levels/level_03.md).
##  Direct: carry pompadour up the lift dryer through the column shower onto the 9-up
##    take-off ledge, drip dry, then a long carry that just reaches the cabinet floating
##    in the basin. From its top, one more carry past the pool shower, between sprays.
##  Prepared: pompadour launches twin-tails onto the service shelf (one-way, 8 up, only
##    a launch reaches it from the floor); she pulls the lever and the drying cart rises
##    out of the basin's near end with its hood dryer on. She drops back down to the rim
##    (safe), grabs pompadour, boards the cart (solid: rest, watch the shower), rides its
##    warm air up and, from that high, clears the whole basin between sprays. More steps, but every
##    stop is safe, and a soaked flier over the cart lands on it or is dried by its air.
## The cabinet also closes the low line: pompadour's jump and dash off the cart runs into
## its side, so he always needs a lift. Twin-tails alone can glide over - the
## exit's return dryer lets her come back instead of stranding her friend.
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - Rinse & Repeat", Color("f3e6f4"), "res://assets/art/l3/bg_l3_03_rinse.png"), W, H)
	rb.solid(0, 13, 11, 16)       # start floor, the passage under the ledge and the basin rim
	rb.spawn(1, 1, 13)
	rb.spawn(2, 2, 13)
	rb.dryer("LiftDryer", 3, 2, 2, 12)
	rb.shower("ColumnShower", 3, 1, 2, 12, 3.6, 1.2)  # over the lift column, down to the floor
	rb.solid(6, 4, 8, 8)          # take-off ledge, 9 up, with a walk-through passage under it;
	                              # a tile of air between it and the shelf, so a launch never clips it
	rb.one_way(10, 11, 5)         # service shelf, 8 up: a launch from the rim lands on it
	var lever := rb.lever("CartLever", 11, 4)
	lever.one_shot = true
	rb.dye_pool("DyePool", 12, 14, 15, 2)
	rb.solid(18, 9, 19, 12)       # cabinet: the stop in the middle of the basin
	# Drying cart: hidden in the dye (behind it) until the lever lifts it 2 tiles, level with
	# the rim: from there his best jump stays just below the cabinet top. Its hood dryer rides on it and switches on with the lever.
	var cart := rb.block("DryingCart", 12, 15, 2, 3, Vector2i(0, -2), lever, true)
	var hood := rb.dryer("CartDryer", 0, 0, 2, 10)
	hood.active = false
	rb.node.remove_child(hood)
	cart.add_child(hood)
	hood.position = Vector2(0, -11 * TILE)
	rb.link(lever, "toggled", hood, "set_active")
	rb.shower("PoolShower", 21, 1, 3, 13, 3.4, 1.0, 1.0)
	rb.solid(27, 13, 32, 16)      # landing
	rb.dryer("ReturnDryer", 31, 1, 2, 12)
	rb.exit(28, 8, DOOR.x, DOOR.y)
	rb.gate("Dryer column under a timed shower, both friends", ["hair_copter"])
	rb.gate("From the ledge to the cabinet, both friends", ["carry"], {"gap": 9, "drop": 5})
	rb.gate("From the cabinet past the pool shower, both friends", ["carry"], {"gap": 7, "drop": 4})
	rb.gate("Service shelf 8 up", ["launch"], {"rise": 8})
	rb.gate("Cart lever", ["lever"])
	rb.gate("From the cart over the basin, both friends", ["hair_copter"])
	rb.hint("Ride the warm air up - or launch {tt}\nto the lever: it raises a drying cart.", Vector2(400, 36), Vector2(420, 52))
	rb.hint("Showers soak tails:\ncross when it stops.", Vector2(720, 130), Vector2(240, 52))
	rb.decor("towels", Vector2(325, 13 * TILE))
	rb.decor("bottle_tall", Vector2(608, 9 * TILE))
	rb.decor("big_shelf", Vector2(800, 330), DecorPiece.Anchor.WALL)
	rb.decor("mirror", Vector2(470, 320), DecorPiece.Anchor.WALL)
	return rb


## Room 4, the chapter's exam "Spin Cycle": four proven pieces in one chain.
##  1. A rinse curtain that never stops, then a drying dryer, then a gel wall: everyone
##     walks through soaked, and pompadour has to dry off at the nozzle before his dash
##     breaks the gel (twin-tails dries there too, or her tails won't glide).
##  2. Room 1's lever shelf: twin-tails rides the solo dryer up to the lever - which here
##     powers the big dryer instead of opening a gate.
##  3. Room 1's hair-copter carry to the 10-up exit ledge, now under a shower that
##     stops the big dryer's air while it pours: go up between sprays.
##  4. One more gel wall up there: arrive soaked and pompadour has to drip dry first.
## The solo dryer blows in spells, and a dispenser high on the left wall sweeps the
## lever shelf, both columns and the exit ledge with scissors.
func _room_4() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room4", "4 - Spin Cycle", Color("f1e8f6"), "res://assets/art/l3/bg_l3_01_blow_dry.png"), W, H)
	rb.spawn(1, 1, 16)
	rb.spawn(2, 2, 16)
	rb.shower("RinseCurtain", 3, 1, 2, 15, 0.0)   # always on: no slipping through dry
	rb.dryer("DryingDryer", 5, 12, 2, 15)
	rb.gel_wall("GelWall", 7, 10, 2, 6)
	var solo := rb.dryer("SoloDryer", 10, 4, 2, 15)
	solo.cycle_on = 2.6
	solo.cycle_off = 1.6
	rb.solid(1, 6, 2, 6)          # the dispenser's perch, high on the left wall
	rb.turret("Dispenser", 1, 5, Vector2.RIGHT, 2.8, 2.5)
	rb.solid(13, 6, 16, 7)        # lever shelf, 10 up: only the warm air gets you there
	var lever := rb.lever("PowerLever", 15, 5)
	lever.one_shot = true
	var big := rb.dryer("BigDryer", 19, 3, 2, 15)
	big.active = false
	rb.link(lever, "toggled", big, "set_active")
	rb.shower("TopShower", 19, 1, 2, 15, 4.0, 1.2)  # over the big dryer, down to the floor: a carry up needs ~2.6 s
	rb.solid(23, 6, 32, 15)       # exit ledge, 10 up
	rb.gel_wall("TopGel", 26, 1, 2, 5)
	rb.exit(29, 1, DOOR.x, DOOR.y)
	rb.gate("Gel wall behind a rinse curtain and a drying dryer", ["dash_gel"])
	rb.gate("Lever shelf 10 up", ["glide"])
	rb.gate("Power lever for the big dryer", ["lever"])
	rb.gate("Exit ledge 10 up under a shower, both friends", ["hair_copter"], {"rise": 10})
	rb.gate("Gel wall on the exit ledge, arrive dry", ["dash_gel"])
	rb.gate("Dispenser sweeping the top", ["parry", "walk"])
	rb.hint("Soaked! Dry off at the dryer,\nthen dash the gel.", Vector2(30, 240))
	rb.hint("The lever up there powers the big dryer.\nRide up while the shower is off.", Vector2(290, 290))
	rb.decor("wall_shelf", Vector2(290, 110), DecorPiece.Anchor.WALL)
	rb.decor("bottles_group", Vector2(470, 16 * TILE))
	rb.decor("hair_blue", Vector2(764, 16 * TILE))
	rb.decor("mirror", Vector2(790, 380), DecorPiece.Anchor.WALL)
	rb.decor("poster", Vector2(522, 330), DecorPiece.Anchor.WALL)
	return rb
