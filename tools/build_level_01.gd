extends LevelBuilder
## Generates the greybox L1 "Fresh Cut": res://scenes/levels/level_01.tscn.
## Teaches each haircut's skill, then the carry and launch, then twists the carry into
## the Sling Dash (docs/design/refinement.md), then a final exam room that chains
## launch, a timed lever, a carry and a regrowing gel wall. No enemies.
## Rerunning OVERWRITES the scene (see LevelBuilder).
## Run: godot --headless --path . --script res://tools/build_level_01.gd


const CURTAIN_REGROW := 1.7
const BG := "res://assets/art/l1/%s.png"


func _configure() -> void:
	level_name = "Level01"
	level_title = "LEVEL 1 - Fresh Cut"
	next_level = "res://scenes/levels/level_02.tscn"
	scene_path = "res://scenes/levels/level_01.tscn"
	tile_atlas = "res://assets/art/l1/tiles_poster.svg"
	tileset_path = "res://assets/art/l1/salon_tileset.tres"


func _rooms() -> Array:
	return [_room_1(), _room_2(), _room_3(), _room_4()]


## Room 1: each friend learns their own move, and needs the other once. Compact (34x17),
## so it is shown 1.3x closer than a full 40x23 room; gaps keep their full-size metrics.
func _room_1() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room1", "1 - Mirror, Mirror", Color("f3e3d3"), BG % "bg_l1_01_mirror"), 34, 17)
	rb.solid(0, 14, 7, 16)      # start floor
	rb.solid(8, 12, 15, 16)     # plateau
	rb.solid(16, 15, 17, 16)    # pit: step back up
	rb.solid(26, 12, 32, 16)    # far side (pit is 10 wide: glide yes, carry/jump no)
	rb.spawn(1, 4, 14)
	rb.spawn(2, 6, 14)
	rb.gel_wall("GelWall", 11, 7, 2, 5)
	var lever := rb.lever("Lever", 27, 11)
	rb.block("Bridge", 16, 6, 10, 1, Vector2i(0, 6), lever)
	rb.exit(30, 7, 3, 5)        # as tall as a friend, like the reference painting
	rb.hint("{pomp}: {pomp.skill} dashes through gel.", Vector2(340, 130), Vector2(300, 76))
	rb.hint("Glide across together.\n{tt}: {tt.skill} pulls the lever on the far side.", Vector2(540, 60), Vector2(370, 76))
	rb.gate("Gel wall", ["dash_gel"])
	rb.gate("10-wide pit to the lever", ["glide"], {"gap": 10, "drop": 0})
	rb.gate("Bridge lever", ["lever"])
	# Golden clip: high over the plateau - a launch the next room teaches, used early.
	rb.clip(9, 5)
	rb.decor("mirror", Vector2(112, 226), DecorPiece.Anchor.WALL)
	rb.decor("bottle_tall", Vector2(296, 12 * TILE))
	rb.decor("towels", Vector2(464, 12 * TILE))
	rb.decor("hair_pink", Vector2(620, 16 * TILE))
	rb.decor("salon_chair", Vector2(700, 16 * TILE))
	rb.decor("hair_blue", Vector2(772, 16 * TILE))
	rb.decor("big_shelf", Vector2(790, 108), DecorPiece.Anchor.WALL)
	rb.decor("clock", Vector2(440, 80), DecorPiece.Anchor.WALL)
	return rb


## Room 2: teach both combos - carry over the dye, launch up the cliff. Then everything
## meets on top: her lever lifts a step for him, and only his dash opens the gel.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - The Washing Basin", Color("d6eef2"), BG % "bg_l1_02_washing_basin"), W, H)
	rb.solid(0, 13, 4, 16)      # start floor
	rb.solid(5, 11, 8, 16)      # take-off ledge (2 up)
	rb.dye_pool("DyePool", 9, 14, 8, 2)
	rb.solid(17, 13, 21, 16)    # landing
	rb.solid(22, 7, 32, 16)     # cliff (6 up)
	rb.spawn(1, 1, 13)
	rb.spawn(2, 3, 13)
	var lever := rb.lever("Lever", 24, 6)
	rb.block("RisingStep", 20, 13, 2, 3, Vector2i(0, -3), lever, true)
	rb.gel_wall("GelWall", 27, 1, 2, 6)
	rb.exit(29, 2, DOOR.x, DOOR.y)
	rb.hint("{tt}: hold {tt.skill} beside your friend to carry.\nJump from the high ledge and keep gliding.", Vector2(40, 150), Vector2(350, 76))
	rb.hint("Ride on Pompadour's head; {pomp.skill} launches.\n{tt}: {tt.skill} pulls the lever above.", Vector2(430, 60), Vector2(420, 76))
	rb.gate("8-wide dye pool, both friends", ["carry"], {"gap": 8, "drop": 2})
	rb.gate("6-up cliff", ["launch"], {"rise": 6})
	rb.gate("Step lever", ["lever"])
	rb.gate("Gel wall on the cliff", ["dash_gel"])
	rb.decor("ch1_barber_pole", Vector2(64, 280), DecorPiece.Anchor.WALL)
	rb.decor("bottles_group", Vector2(216, 11 * TILE))
	rb.decor("lamp", Vector2(400, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("stool", Vector2(590, 13 * TILE))
	rb.decor("towels_pink", Vector2(836, 7 * TILE))
	rb.decor("big_shelf", Vector2(610, 128), DecorPiece.Anchor.WALL)
	return rb


## Room 3: twist - the Sling Dash. A gel curtain hangs from the ceiling into a wide dye
## pool and grows back soon after it's smashed. The pair's carry flight runs into it, so
## pompadour (hanging) must press skill to be flung through it; twin-tails, suddenly
## lighter, bobs up and glides through the hole before it closes.
## Metrics: carry from 6 up reaches ~16 tiles; the fling covers 7.1 tiles flat, so
## flinging anywhere from two tiles out lands on the far side (a ~0.5 s window).
## Then one more launch: the gate lever sits on a shelf 5 up, under the ceiling.
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - The Gel Curtain", Color("efe0f0"), BG % "bg_l1_03_gel_curtain"), W, H)
	rb.solid(0, 13, 5, 16)      # start floor
	rb.solid(6, 11, 7, 16)      # stairs up to the take-off counter
	rb.solid(8, 9, 9, 16)
	rb.solid(10, 7, 13, 16)     # take-off counter (6 up)
	rb.dye_pool("DyePool", 14, 14, 8, 2)
	rb.solid(22, 9, 32, 16)     # landing, right behind the curtain
	rb.spawn(1, 2, 13)
	rb.spawn(2, 4, 13)
	# Ceiling to the dye: no way over or under it.
	rb.gel_wall("GelCurtain", 20, 1, 2, 13, CURTAIN_REGROW)
	rb.one_way(24, 26, 4)       # lever shelf, 5 up: a launch, not a jump
	var lever := rb.lever("GateLever", 25, 3)
	rb.solid(28, 1, 28, 4)
	rb.block("Gate", 28, 5, 1, 4, Vector2i(0, -4), lever, true)
	rb.exit(29, 4, DOOR.x, DOOR.y)
	rb.gate("Regrowing gel curtain over dye", ["sling"])
	rb.gate("Lever shelf 5 up", ["launch"], {"rise": 5})
	rb.gate("Gate lever", ["lever"])
	rb.hint("Carry Pompadour, then {pomp.skill} for a sling dash.\nThe gel grows back: cross together.", Vector2(40, 130), Vector2(420, 76))
	var launch := rb.hint("That lever is too high to jump to!\n{tt}: ride on Pompadour's head;\n{pomp.skill} launches you up to it.", Vector2(724, 330))
	launch.name = "HintLaunch"
	rb.decor("mirror", Vector2(100, 290), DecorPiece.Anchor.WALL)
	rb.decor("bottle_tall", Vector2(336, 7 * TILE))
	rb.decor("lamp", Vector2(530, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("plant", Vector2(742, 9 * TILE))
	rb.decor("hair_blue", Vector2(850, 9 * TILE))
	rb.decor("ch1_barber_pole", Vector2(500, 290), DecorPiece.Anchor.WALL)
	return rb


## Room 4: the chapter's exam - every verb so far, in one chain, with three clocks.
##  1. Launch twin-tails onto the 6-up counter (pompadour can't follow by himself).
##  2. Her lever raises a step for him - but it springs back after a few seconds, so he
##     must already be waiting beside it (the step is 3 up, the counter 3 more).
##  3. Carry him off the counter and fling him through room 3's regrowing curtain; she
##     glides through the hole behind him.
##  4. His dash opens a gel wall that grows back too: she must be right behind him.
const SPLIT_ENDS_SPRING := 4.0
const SPLIT_ENDS_REGROW := 2.5
func _room_4() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room4", "4 - Split Ends", Color("f6e6d8"), BG % "bg_l1_02_washing_basin"), W, H)
	rb.solid(0, 13, 5, 16)      # start floor
	rb.solid(6, 7, 11, 16)      # counter, 6 up
	rb.dye_pool("DyePool", 12, 14, 8, 2)
	rb.solid(20, 9, 32, 16)     # far ledge, 2 below the counter
	rb.spawn(1, 1, 13)
	rb.spawn(2, 3, 13)
	# At the counter's left edge, away from the take-off: skill beside a lever pulls it
	# instead of grabbing a friend.
	var lever := rb.lever("StepLever", 6, 6, SPLIT_ENDS_SPRING)
	rb.block("SpringStep", 4, 13, 2, 3, Vector2i(0, -3), lever, true)
	rb.stripes("WaitHere", 4, 5, 13)
	rb.gel_wall("GelCurtain", 18, 1, 2, 13, CURTAIN_REGROW)
	rb.gel_wall("GelWall", 25, 1, 2, 8, SPLIT_ENDS_REGROW)
	rb.exit(29, 4, DOOR.x, DOOR.y)
	rb.gate("6-up counter", ["launch"], {"rise": 6})
	rb.gate("Spring lever step, timed", ["lever"])
	rb.gate("Regrowing gel curtain over dye", ["sling"])
	rb.gate("Regrowing gel wall", ["dash_gel"])
	rb.hint("Launch {tt} up. Her lever only holds\nthe step for a moment: wait on the stripes!", Vector2(40, 60))
	rb.hint("Sling through the curtain, then dash the wall -\nboth grow back, so stay close!", Vector2(400, 50))
	rb.decor("poster", Vector2(84, 262), DecorPiece.Anchor.WALL)
	rb.decor("clock", Vector2(160, 170), DecorPiece.Anchor.WALL)
	rb.decor("bottles_group", Vector2(296, 7 * TILE))
	rb.decor("plant", Vector2(745, 9 * TILE))
	rb.decor("hair_pink", Vector2(890, 9 * TILE))
	rb.decor("ch1_barber_pole", Vector2(470, 290), DecorPiece.Anchor.WALL)
	rb.decor("lamp", Vector2(440, TILE), DecorPiece.Anchor.CEILING)
	rb.decor("wall_shelf", Vector2(970, 110), DecorPiece.Anchor.WALL)
	return rb
