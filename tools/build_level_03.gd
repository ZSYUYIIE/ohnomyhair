extends LevelBuilder
## Generates L3 "Wash & Blow-Dry": res://scenes/levels/level_03.tscn.
## New salon mechanics (docs/levels/level_03.md):
##   hair dryers - warm air lifts a gliding twin-tails, slower when she carries a friend
##                 (pompadour riding on her head goes up at full speed: "Hair-copter");
##   shampoo showers - soak you for a few seconds: wet twin-tails can't glide (so can't
##                 carry), wet pompadour can't smash gel; a hair dryer dries you at once.
## Room 1 teaches the dryer, room 2 the shower, room 3 tests both together, and room 4
## chains all of it with a powered dryer under a shower.
## Measured reach (one air dash per jump): from 6 up, pompadour alone clears 13.0 tiles and
## a carry 15.7; from 12 up, 15.0 vs 23.4. The dye pools sit between those numbers.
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
## Then the exit ledge is 11 up: P1 grabs P2 and the big dryer lifts them both, slowly.
func _room_1() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room1", "1 - Blow-Dry Bar", Color("fbe9de"), "res://assets/art/l3/bg_l3_01_blow_dry.png"))
	rb.solid(0, 19, 38, 22)
	rb.spawn(1, 2, 19)
	rb.spawn(2, 4, 19)
	rb.dryer("SoloDryer", 6, 7, 2, 18)
	rb.solid(9, 9, 13, 10)        # lever shelf, 10 up: only the warm air gets you there
	var lever := rb.lever("GateLever", 12, 8)
	rb.solid(16, 1, 16, 12)       # wall above the gate
	var gate := rb.block("Gate", 16, 13, 1, 6, Vector2i(0, -5), lever)
	gate.color = Color("8e6e53")
	rb.dryer("BigDryer", 22, 5, 2, 18)
	rb.solid(26, 8, 38, 18)       # exit ledge, 11 up
	rb.exit(35, 5)
	rb.gate("Lever shelf 10 up", ["glide"])
	rb.gate("Gate lever", ["lever"])
	rb.gate("Exit ledge 11 up, both friends", ["hair_copter"], {"rise": 11})
	rb.hint("{tt}: jump and hold {tt.skill}\nin warm air to rise.", Vector2(40, 270), Vector2(340, 76))
	rb.hint("Carry your friend into the warm air.\nRiding on your head rises faster.", Vector2(550, 220), Vector2(360, 76))
	# Golden clip: a launch from the exit ledge up to the ceiling.
	rb.clip(30, 2)
	return rb


## Room 2: the shower lesson. A timed shower soaks the 9-up take-off counter: wet tails
## can't glide, so the carry over the 17-wide dye (too wide for pompadour alone) has to go
## between sprays. Soaked? Step down - hair dries by itself in a few seconds.
## Far side: a soggy pompadour bounces off gel. The dryer before the rinse shower dries
## you at once; cross between sprays and smash the gel.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - Shampoo Station", Color("e2f1f4"), "res://assets/art/l3/bg_l3_02_shampoo.png"))
	rb.solid(0, 19, 3, 22)        # start floor
	rb.solid(4, 17, 5, 22)        # stairs up to the counter
	rb.solid(6, 15, 7, 22)
	rb.solid(8, 13, 9, 22)
	rb.solid(10, 10, 12, 22)      # take-off counter, 9 up
	rb.dye_pool("DyePool", 13, 20, 17, 2)
	rb.solid(13, 22, 29, 22)
	rb.solid(30, 19, 38, 22)      # landing
	rb.spawn(1, 1, 19)
	rb.spawn(2, 3, 19)
	rb.shower("TakeOffShower", 9, 1, 4, 9, 2.3, 1.3)
	rb.dryer("DryingDryer", 30, 15, 2, 18)
	rb.shower("RinseCurtain", 32, 1, 3, 18, 2.6, 1.2, 0.9)
	rb.gel_wall("GelWall", 35, 13, 2, 6)
	rb.exit(37, 16)
	rb.gate("17-wide dye pool from 9 up, both friends", ["carry"], {"gap": 17, "drop": 9})
	rb.gate("Shower over the take-off counter", ["walk"])
	rb.gate("Gel wall behind a shower", ["dash_gel"])
	# Hints sit on plain wall, clear of the painted bottle shelves (they used to cross them).
	rb.hint("Wet tails cannot glide or carry.\nCross between sprays.", Vector2(450, 245), Vector2(330, 52))
	rb.hint("Wet Pompadour cannot break gel.\nUse the dryer first.", Vector2(845, 250), Vector2(300, 52))
	# Golden clip: a launch from the take-off counter, under the shower.
	rb.clip(11, 2)
	return rb


## Room 3: two complete ways across the dye basin (docs/levels/level_03.md).
##  Direct: carry pompadour up the lift dryer through the column shower onto the 13-up
##    take-off ledge, then ONE long carry over the basin, timed to the pool shower.
##    Fewest steps, two timing checks; soaked over the basin, you fall in.
##  Prepared: pompadour launches twin-tails onto the service shelf (one-way, 8 up, only
##    a launch reaches it from the floor); she pulls the lever and the drying cart rises
##    out of the basin's near end with its hood dryer on. She drops back down to the rim
##    (safe), grabs pompadour, boards the cart (solid: rest, watch the shower), rides its
##    warm air up and hovers, then glides over once the spray stops. More steps, but every
##    stop is safe, and a soaked flier over the cart lands on it or is dried by its air.
## Pompadour alone: can't climb either dryer, and from the 2-wide cart the landing is
## 16 tiles away (her best measured jump-dash reaches ~14.4, 1.6 short). Twin-tails alone
## can glide over - the exit's return dryer
## lets her come back instead of stranding her friend.
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - Rinse & Repeat", Color("f3e6f4"), "res://assets/art/l3/bg_l3_03_rinse.png"))
	rb.solid(0, 19, 16, 22)       # start floor, the passage under the ledge and the basin rim
	rb.spawn(1, 2, 19)
	rb.spawn(2, 3, 19)
	rb.dryer("LiftDryer", 5, 3, 2, 18)
	rb.shower("ColumnShower", 4, 1, 4, 12, 3.6, 1.2)
	rb.solid(8, 6, 12, 14)        # take-off ledge, 13 up, with a walk-through passage under it;
	                              # a tile of air between it and the shelf, so a launch never clips it
	rb.one_way(14, 15, 11)        # service shelf, 8 up: a launch from the rim lands on it
	var lever := rb.lever("CartLever", 15, 10)
	lever.one_shot = true
	rb.dye_pool("DyePool", 17, 20, 18, 2)
	rb.solid(17, 22, 34, 22)
	# Drying cart: hidden in the dye (behind it) until the lever lifts it 3 tiles (top 1 above
	# the rim); its hood dryer rides on it. 2 wide, so pompadour has no run-up on it.
	# dryer rides on it and switches on with the lever.
	var cart := rb.block("DryingCart", 17, 21, 2, 3, Vector2i(0, -3), lever, true)
	var hood := rb.dryer("CartDryer", 0, 0, 2, 11)
	hood.active = false
	rb.node.remove_child(hood)
	cart.add_child(hood)
	hood.position = Vector2(0, -12 * TILE)
	rb.link(lever, "toggled", hood, "set_active")
	rb.shower("PoolShower", 23, 1, 3, 19, 3.4, 1.0, 1.0)
	rb.solid(35, 19, 38, 22)      # landing
	rb.dryer("ReturnDryer", 37, 6, 2, 18)
	rb.exit(35, 16)
	rb.gate("Dryer column under a timed shower, both friends", ["hair_copter"])
	rb.gate("18-wide dye basin from 13 up under a shower, both friends", ["carry"], {"gap": 22, "drop": 13})
	rb.gate("Service shelf 8 up", ["launch"], {"rise": 8})
	rb.gate("Cart lever", ["lever"])
	rb.gate("16 tiles from the cart, both friends", ["hair_copter"])
	rb.hint("Ride the warm air up - or pull the service\nlever to raise a drying cart from the basin.", Vector2(560, 120), Vector2(420, 52))
	rb.hint("Showers soak tails:\ncross when it stops.", Vector2(880, 250), Vector2(240, 52))
	# Golden clip: on the service shelf - the prepared route.
	rb.clip(14, 10)
	return rb


## Room 4, the chapter's exam "Spin Cycle": three proven pieces in one chain.
##  1. Room 2's far side, first: a rinse curtain in front of a gel wall, a drying dryer
##     behind you. Pompadour has to dash through dry, between sprays.
##  2. Room 1's lever shelf: twin-tails rides the solo dryer up to the lever - which here
##     powers the big dryer instead of opening a gate.
##  3. Room 1's hair-copter carry to the 11-up exit ledge, now under room 3's column
##     shower: soaked near the top, the carry drops back into the warm air and dries.
func _room_4() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room4", "4 - Spin Cycle", Color("f1e8f6"), "res://assets/art/l3/bg_l3_01_blow_dry.png"))
	rb.solid(0, 19, 38, 22)
	rb.spawn(1, 1, 19)
	rb.spawn(2, 2, 19)
	rb.dryer("DryingDryer", 2, 15, 2, 18)
	rb.shower("RinseCurtain", 4, 1, 3, 18, 2.6, 1.2, 0.9)
	rb.gel_wall("GelWall", 7, 13, 2, 6)
	rb.dryer("SoloDryer", 12, 7, 2, 18)
	rb.solid(15, 9, 19, 10)       # lever shelf, 10 up: only the warm air gets you there
	var lever := rb.lever("PowerLever", 18, 8)
	lever.one_shot = true
	var big := rb.dryer("BigDryer", 22, 5, 2, 18)
	big.active = false
	rb.link(lever, "toggled", big, "set_active")
	rb.shower("TopShower", 21, 1, 4, 7, 3.0, 1.2)
	rb.solid(26, 8, 38, 18)       # exit ledge, 11 up
	rb.exit(35, 5)
	rb.gate("Gel wall behind a rinse curtain", ["dash_gel"])
	rb.gate("Lever shelf 10 up", ["glide"])
	rb.gate("Power lever for the big dryer", ["lever"])
	rb.gate("Exit ledge 11 up under a shower, both friends", ["hair_copter"], {"rise": 11})
	rb.hint("Dry off, then dash between sprays.", Vector2(40, 200))
	rb.hint("The lever up there powers the big dryer.\nMind the shower at the top!", Vector2(420, 360))
	# Golden clip: a launch just past the gel wall.
	rb.clip(9, 10)
	return rb
