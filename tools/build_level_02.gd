extends LevelBuilder
## Generates L2 "Return to Sender": res://scenes/levels/level_02.tscn.
## Teaches the Hair Catch combo (docs/design/refinement.md): pompadour parries a scissor
## (it turns blue), twin-tails waits in a trench under the scissor line holding skill, so
## her open pigtails catch the blue scissor; letting go tosses it straight up (golden)
## into a service bell on the ceiling. Only pompadour ever parries.
## Room 1 teaches parry, then the catch. Room 2 is the corridor: three bells, any two open
## the door - a safe near trench, a far trench behind a clipper bot, and a loft only a
## launched friend still holding a caught scissor can toss from (docs/levels/level_02.md).
## Rerunning OVERWRITES the scene (see LevelBuilder).
## Run: godot --headless --path . --script res://tools/build_level_02.gd

const PINK := Color("ff5fa2")

## Room 2 terrain ('#' solid, '=' one-way); entities are placed by tile coords below.
## Row 15 is the scissor walkway (the dispenser fires along its body line). Its trenches
## at x=22-23 and x=30-31 are 2 deep, so a friend in one sits under the scissors.
## The loft at row 9 (x=7-12) is only reachable by a launch; its underside blocks tosses
## from the floor, so the loft bell can only be rung from on top of it.
## The staff door (x=17, rows 17-20) closes the exit pocket under the walkway's left end.
const CORRIDOR := [
	"########################################",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......######..........................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#......................................#",
	"#................#####..######..########",
	"#................#####..######..########",
	"#.....................##################",
	"#.....................##################",
	"#.....................##################",
	"#.....................##################",
	"########################################",
]


func _configure() -> void:
	level_name = "Level02"
	level_title = "LEVEL 2 - Return to Sender"
	next_level = "res://scenes/levels/level_03.tscn"
	scene_path = "res://scenes/levels/level_02.tscn"
	tile_atlas = "res://assets/art/l2/tiles_poster.svg"
	tileset_path = "res://assets/art/l2/salon_tileset.tres"


func _rooms() -> Array:
	return [_room_1(), _room_2(), _room_3()]


## Room 1: a scissor dispenser fires along body height. Parrying alone just jams it;
## the bell over the trench only rings for a caught-and-tossed scissor. Shelves lead up to the door.
func _room_1() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room1", "1 - Return to Sender", Color("e3dcef"), "res://assets/art/l2/bg_l2_01_reception.png"))
	rb.solid(0, 19, 19, 22)
	rb.solid(22, 19, 38, 22)
	# Trench at x=20-21, 2 deep: scissors fly over a player in it. Two tiles wide: a
	# one-tile hole left a 28 px body 4 px to fall in (docs/difficulty/report.md).
	rb.solid(20, 21, 21, 22)
	# Shelves up to the exit, 2 tiles apart: a jump clears 3.56, so 3-tile steps left half a
	# tile to spare and a slightly short hop missed (docs/difficulty/report.md).
	rb.one_way(23, 26, 16)
	rb.one_way(25, 28, 14)
	rb.one_way(27, 30, 12)
	rb.solid(32, 10, 38, 12)    # exit counter, above the dispenser
	rb.solid(32, 1, 32, 6)      # wall above the staff door: no jumping over it
	rb.spawn(1, 3, 19)
	rb.spawn(2, 5, 19)
	rb.turret("Dispenser", 38, 18, Vector2.LEFT, 2.2, 2.0)
	var bell := rb.hit_switch("Bell", 20, 2, 16.0)
	var door := rb.door("StaffDoor", 32, 7, 1, 3)
	rb.link(bell, "activated", door, "open")
	rb.stripes("ParryStripes", 8, 18, 19)
	rb.stripes("CatchMark", 20, 21, 21, PINK)
	rb.gate("Dispenser on the body line", ["parry"])
	rb.gate("Ceiling bell", ["catch_toss"])
	rb.exit(35, 7)
	rb.hint("{pomp}: {pomp.attack} parries scissors.\nSend the blue scissor to your friend.", Vector2(40, 300), Vector2(310, 76))
	rb.hint("{tt}: hold {tt.skill} to catch blue scissors;\nrelease to toss them into the bell.", Vector2(440, 220), Vector2(390, 76))
	# Golden clip: a launch on the parry floor, with scissors flying.
	rb.clip(6, 10)
	return rb


## Room 2: three bells, ANY TWO open the staff door - three ways to spend the effort.
##   Near bell (over trench x=22): the safe catch lesson again - parry at the yellow stripes,
##     catch in the trench, toss.
##   Far bell (over trench x=30): the corridor bot patrols between the trenches and eats
##     parried scissors flying past it; twin-tails also has to cross the exposed walkway.
##     Clear it (dashes, two blue scissors) or stun it, and escort her (jam the dispenser).
##   Loft bell (over the loft, x=7-12): catch a scissor, KEEP holding skill, ride
##     pompadour's head and get launched onto the loft, then let go under the bell. No bot,
##     no walk along the walkway - but a longer chain where letting go early wastes the scissor.
## The door counts distinct bells (each latches), so a second hit or a third bell is ignored.
## Exit pocket under the walkway's left end: the friends come back down to the start side.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - Scissor Corridor", Color("dfe7f2"), "res://assets/art/l2/bg_l2_02_corridor.png"))
	rb.ascii(CORRIDOR)
	# Shelves up to the walkway, 2 tiles apart (room 1's spacing); you walk under them.
	rb.one_way(11, 14, 19)
	rb.one_way(14, 16, 17)
	rb.spawn(1, 2, 21)
	rb.spawn(2, 3, 21)
	rb.clipper("ClipperBot", 8, 21, 3.0)
	rb.clipper("CorridorBot", 26, 15, 1.5)
	rb.turret("Dispenser", 38, 14, Vector2.LEFT)
	var door := rb.door("StaffDoor", 17, 17, 1, 4, 2)
	for spec in [["NearBell", 22], ["FarBell", 30], ["LoftBell", 9]]:
		var bell := rb.hit_switch(spec[0], spec[1], 1, 16.0)
		rb.link(bell, "activated", door, "open")
	for col in [22, 30]:
		rb.stripes("CatchMark%d" % col, col, col + 1, 17, PINK)
	rb.stripes("ParryStripes", 17, 21, 15)
	rb.exit(19, 18)
	rb.hint("Ring any 2 of the 3 bells\nto open the staff door.", Vector2(500, 210), Vector2(330, 52))
	rb.gate("Any two of three ceiling bells", ["catch_toss"])
	rb.gate("Loft bell: launch while holding a caught scissor", ["catch_toss"])
	rb.gate("Clipper bots", ["whip", "parry", "jump"])
	# Golden clip: on the loft - the bell route only a launch reaches.
	rb.clip(8, 8)
	return rb


## Room 3, the chapter's exam "Double Ding": BOTH bells must ring, each over its own trench,
## so the Hair Catch is played twice from two places - under room 1's quicker dispenser.
##   Bell A (trench x=12-13): parry from the start floor, catch, toss - room 1's lesson.
##   Bell B (trench x=21-22): a clipper bot patrols between the trenches and would take the
##     hit, so it has to go first (dash breaks it); then pompadour guards the walkway while
##     twin-tails crosses to trench B, and parries again from the near side.
## Shelves and the exit counter are room 1's (2 tiles apart, a 3.56 jump clears them).
const RUSH_INTERVAL := 2.2
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - Double Ding", Color("e8def0"), "res://assets/art/l2/bg_l2_01_reception.png"))
	rb.solid(0, 19, 11, 22)
	rb.solid(12, 21, 13, 22)    # trench A, 2 deep: scissors fly over a friend in it
	rb.solid(14, 19, 20, 22)
	rb.solid(21, 21, 22, 22)    # trench B
	rb.solid(23, 19, 38, 22)
	rb.one_way(23, 26, 16)
	rb.one_way(25, 28, 14)
	rb.one_way(27, 30, 12)
	rb.solid(32, 10, 38, 12)    # exit counter, above the dispenser
	rb.solid(32, 1, 32, 6)      # wall above the staff door
	rb.spawn(1, 2, 19)
	rb.spawn(2, 4, 19)
	rb.turret("Dispenser", 38, 18, Vector2.LEFT, RUSH_INTERVAL, 2.0)
	# Two catches under fire wear pompadour down: a tonic at the foot of the shelves.
	rb.tonic("Tonic", 23, 18)
	# A flimsy service robot: one dash breaks it, so a dash can't knock it, still
	# ticking, into the trench where twin-tails is waiting.
	var bot := rb.clipper("ClipperBot", 17, 19, 2.0)
	bot.hp = 1
	var door := rb.door("StaffDoor", 32, 7, 1, 3, 2)
	for spec in [["BellA", 12], ["BellB", 21]]:
		var bell := rb.hit_switch(spec[0], spec[1], 2, 16.0)
		rb.link(bell, "activated", door, "open")
	rb.stripes("ParryStripesA", 3, 10, 19)
	rb.stripes("ParryStripesB", 15, 20, 19)
	rb.stripes("CatchMarkA", 12, 13, 21, PINK)
	rb.stripes("CatchMarkB", 21, 22, 21, PINK)
	rb.exit(35, 7)
	rb.gate("Dispenser on the body line, faster", ["parry"])
	rb.gate("Two ceiling bells, both needed", ["catch_toss"])
	rb.gate("Clipper bot between the trenches", ["whip", "parry", "jump"])
	rb.hint("BOTH bells this time.\nBreak the robot before the second catch.", Vector2(40, 250))
	# Golden clip: a launch between the trenches, in the dispenser's line of fire.
	rb.clip(18, 9)
	return rb
