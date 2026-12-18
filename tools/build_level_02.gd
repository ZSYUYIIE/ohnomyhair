extends LevelBuilder
## Generates L2 "Return to Sender": res://scenes/levels/level_02.tscn.
## Teaches the Hair Catch combo (docs/design/refinement.md): pompadour parries a scissor
## (it turns blue), twin-tails waits in a trench under the scissor line holding skill, so
## her open pigtails catch the blue scissor; letting go tosses it straight up (golden)
## into a service bell on the ceiling. Only pompadour ever parries.
## Room 1 teaches parry, then the catch. Room 2 is the corridor: three bells, and all
## three open the door - a safe near trench, a far trench behind a clipper bot, and a loft only a
## launched friend still holding a caught scissor can toss from (docs/levels/level_02.md).
## Rerunning OVERWRITES the scene (see LevelBuilder).
## Run: godot --headless --path . --script res://tools/build_level_02.gd

const PINK := Color("ff5fa2")

## Room 2 terrain ('#' solid, '=' one-way); entities are placed by tile coords below.
## Row 10 is the scissor walkway (the dispenser fires along its body line). Its trenches
## at x=18-19 and x=26-27 are 2 deep, so a friend in one sits under the scissors.
## The loft at row 5 (x=3-8) is only reachable by a launch; its underside blocks tosses
## from the floor, so the loft bell can only be rung from on top of it.
## The staff door (x=13, rows 12-15) closes the exit pocket under the walkway's left end.
const CORRIDOR := [
	"##################################",
	"#................................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#..######........................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#............#####..######..######",
	"#............#####..######..######",
	"#.................################",
	"#.................################",
	"#.................################",
	"#.................################",
	"##################################",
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


## Room 1: a scissor dispenser fires along body height, behind a gel wall that keeps the
## start safe until pompadour dashes it. Parrying alone just jams it; the bell over the
## trench only rings for a caught-and-tossed scissor. Shelves lead up to the door.
func _room_1() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room1", "1 - Return to Sender", Color("e3dcef"), "res://assets/art/l2/bg_l2_01_reception.png"), W, H)
	rb.solid(0, 14, 15, 16)
	# Trench at x=16-17, 2 deep: scissors fly over a player in it. Two tiles wide: a
	# one-tile hole left a 28 px body 4 px to fall in (docs/difficulty/report.md).
	rb.solid(18, 14, 32, 16)
	_exit_counter(rb)
	rb.spawn(1, 2, 14)
	rb.spawn(2, 4, 14)
	rb.gel_wall("GelWall", 6, 8, 2, 6)
	rb.turret("Dispenser", 32, 13, Vector2.LEFT, 2.2, 2.0)
	var bell := rb.hit_switch("Bell", 16, 1, 16.0)
	var door := rb.door("StaffDoor", 26, 4, 1, 3)
	rb.link(bell, "activated", door, "open")
	rb.stripes("ParryStripes", 9, 14, 14)
	rb.stripes("CatchMark", 16, 17, 16, PINK)
	rb.gate("Gel wall shielding the start", ["dash_gel"])
	rb.gate("Dispenser on the body line", ["parry"])
	rb.gate("Ceiling bell", ["catch_toss"])
	rb.hint("{pomp}: {pomp.attack} parries scissors.\nSend the blue scissor to your friend.", Vector2(40, 130), Vector2(310, 76))
	rb.hint("{tt}: hold {tt.skill} to catch blue scissors;\nrelease to toss them into the bell.", Vector2(330, 130), Vector2(390, 76))
	rb.decor("mirror", Vector2(96, 320), DecorPiece.Anchor.WALL)
	rb.decor("ch2_coat_hooks", Vector2(330, 290), DecorPiece.Anchor.WALL)
	rb.decor("bottles_group", Vector2(690, 14 * TILE))
	rb.decor("big_shelf", Vector2(560, 240), DecorPiece.Anchor.WALL)
	rb.decor("plant", Vector2(890, 7 * TILE))
	return rb


## Rooms 1 and 3 end alike: shelves 2 tiles apart (a jump clears 3.56) up to an exit
## counter above the dispenser, closed by a staff door with a wall over it.
func _exit_counter(rb: RoomBuilder) -> void:
	rb.one_way(19, 22, 11)
	rb.one_way(22, 25, 9)
	rb.solid(26, 7, 32, 9)
	rb.solid(26, 1, 26, 3)
	rb.exit(29, 2, DOOR.x, DOOR.y)


## Room 2: three bells, ALL THREE open the staff door - each wants the catch played differently.
##   Near bell (over trench x=18): the safe catch lesson again - parry at the yellow stripes,
##     catch in the trench, toss.
##   Far bell (over trench x=26): the corridor bot patrols between the trenches and eats
##     parried scissors flying past it; twin-tails also has to cross the exposed walkway.
##     Clear it (dashes, two blue scissors) or stun it, and escort her (jam the dispenser).
##   Loft bell (over the loft, x=3-8): catch a scissor, KEEP holding skill, ride
##     pompadour's head and get launched onto the loft, then let go under the bell. No bot,
##     no walk along the walkway - but a longer chain where letting go early wastes the scissor.
##     Its own note by the loft spells that chain out; nothing has asked for it before.
## The door counts distinct bells (each latches), so a second hit on one is ignored.
## Exit pocket under the walkway's left end: the friends come back down to the start side.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - Scissor Corridor", Color("dfe7f2"), "res://assets/art/l2/bg_l2_02_corridor.png"), W, H)
	rb.ascii(CORRIDOR)
	# Shelves up to the walkway, 2 tiles apart (room 1's spacing); you walk under them.
	rb.one_way(7, 10, 14)
	rb.one_way(10, 12, 12)
	rb.spawn(1, 1, 16)
	rb.spawn(2, 2, 16)
	rb.clipper("ClipperBot", 8, 16, 3.0)
	rb.clipper("CorridorBot", 22, 10, 1.5)
	rb.turret("Dispenser", 32, 9, Vector2.LEFT)
	var door := rb.door("StaffDoor", 13, 12, 1, 4, 3)
	for spec in [["NearBell", 18], ["FarBell", 26], ["LoftBell", 5]]:
		var bell := rb.hit_switch(spec[0], spec[1], 1, 16.0)
		rb.link(bell, "activated", door, "open")
	for col in [18, 26]:
		rb.stripes("CatchMark%d" % col, col, col + 1, 12, PINK)
	rb.stripes("ParryStripes", 13, 17, 10)
	rb.exit(15, 12, 3, 4)
	rb.tonic("Tonic", 8, 13)    # on the lower shelf, for whoever paid for the first bell
	# The first is read at the start, the second from the walkway's left end, where she is launched.
	rb.hint("Ring all three bells\nto open the staff door.", Vector2(30, 330), Vector2(330, 52))
	rb.hint("Left bell: catch a scissor, keep holding\n{tt.skill} and launch {tt} onto the shelf.", Vector2(300, 100), Vector2(330, 52))
	rb.gate("All three ceiling bells", ["catch_toss"])
	rb.gate("Loft bell: launch while holding a caught scissor", ["catch_toss"])
	rb.gate("Clipper bots", ["whip", "parry", "jump"])
	rb.decor("poster", Vector2(90, 260), DecorPiece.Anchor.WALL)
	rb.decor("clock", Vector2(180, 250), DecorPiece.Anchor.WALL)
	rb.decor("towels", Vector2(150, 5 * TILE))
	rb.decor("lamp", Vector2(740, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("mirror", Vector2(420, 170), DecorPiece.Anchor.WALL)
	rb.decor("wall_shelf", Vector2(900, 210), DecorPiece.Anchor.WALL)
	return rb


## Room 3, the chapter's exam "Double Ding": BOTH bells must ring, each over its own trench,
## so the Hair Catch is played twice from two places - under room 1's quicker dispenser.
##   Bell A (trench x=8-9): parry from the start floor, catch, toss - room 1's lesson.
##   The middle: a clipper bot patrols between the trenches and would take the hit, so it
##     has to go first (dash breaks it). Bell B is also covered by a plate: its lever is on
##     a shelf 6 up, so pompadour launches twin-tails there, in the line of fire.
##   Bell B (trench x=17-18): he guards the walkway while she drops and crosses to the
##     second trench, and parries again from the near side.
const RUSH_INTERVAL := 2.2
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - Double Ding", Color("e8def0"), "res://assets/art/l2/bg_l2_01_reception.png"), W, H)
	rb.solid(0, 14, 7, 16)      # trench A at x=8-9, 2 deep: scissors fly over a friend in it
	rb.solid(10, 14, 16, 16)    # trench B at x=17-18
	rb.solid(19, 14, 32, 16)
	_exit_counter(rb)
	rb.one_way(12, 14, 8)       # lever shelf, 6 up: a launch from between the trenches
	rb.spawn(1, 1, 14)
	rb.spawn(2, 3, 14)
	rb.turret("Dispenser", 32, 13, Vector2.LEFT, RUSH_INTERVAL, 2.0)
	# Two catches under fire wear pompadour down: a tonic at the foot of the shelves.
	rb.tonic("Tonic", 19, 13)
	# A flimsy service robot: one dash breaks it, so a dash can't knock it, still
	# ticking, into the trench where twin-tails is waiting.
	var bot := rb.clipper("ClipperBot", 13, 14, 2.0)
	bot.hp = 1
	var door := rb.door("StaffDoor", 26, 4, 1, 3, 2)
	for spec in [["BellA", 8], ["BellB", 17]]:
		var bell := rb.hit_switch(spec[0], spec[1], 1, 16.0)
		rb.link(bell, "activated", door, "open")
	var lever := rb.lever("PlateLever", 13, 7)
	lever.one_shot = true
	rb.block("BellPlate", 17, 3, 2, 1, Vector2i(3, 0), lever)
	rb.stripes("ParryStripesA", 2, 6, 14)
	rb.stripes("ParryStripesB", 11, 16, 14)
	rb.stripes("CatchMarkA", 8, 9, 16, PINK)
	rb.stripes("CatchMarkB", 17, 18, 16, PINK)
	rb.gate("Dispenser on the body line, faster", ["parry"])
	rb.gate("Two ceiling bells, both needed", ["catch_toss"])
	rb.gate("Clipper bot between the trenches", ["whip", "parry", "jump"])
	rb.gate("Lever shelf 6 up", ["launch"], {"rise": 6})
	rb.gate("Lever that uncovers bell B", ["lever"])
	rb.hint("BOTH bells this time. A plate\ncovers the second: launch {tt}\nup to the lever to move it.", Vector2(30, 190))
	rb.decor("poster", Vector2(80, 340), DecorPiece.Anchor.WALL)
	rb.decor("ch2_coat_hooks", Vector2(400, 120), DecorPiece.Anchor.WALL)
	rb.decor("bottles_group", Vector2(760, 14 * TILE))
	rb.decor("big_shelf", Vector2(588, 240), DecorPiece.Anchor.WALL)
	rb.decor("plant", Vector2(890, 7 * TILE))
	return rb
