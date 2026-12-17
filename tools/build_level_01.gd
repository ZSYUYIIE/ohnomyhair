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
	rb.decor("stool", Vector2(700, 16 * TILE), DecorPiece.Anchor.FLOOR, true)
	rb.decor("hair_blue", Vector2(772, 16 * TILE))
	return rb


## Room 2: teach both combos - carry over the dye, launch up the cliff.
func _room_2() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room2", "2 - The Washing Basin", Color("d6eef2"), BG % "bg_l1_02_washing_basin"))
	rb.solid(0, 19, 6, 22)      # start floor
	rb.solid(7, 17, 11, 22)     # take-off ledge (2 up)
	rb.solid(20, 19, 26, 22)    # landing
	rb.solid(27, 13, 38, 22)    # cliff (6 up)
	rb.dye_pool("DyePool", 12, 20, 8, 2)
	rb.spawn(1, 2, 19)
	rb.spawn(2, 4, 19)
	var lever := rb.lever("Lever", 30, 12)
	rb.block("RisingStep", 25, 19, 2, 3, Vector2i(0, -3), lever, true)
	rb.exit(36, 10)
	rb.hint("{tt}: hold {tt.skill} beside your friend to carry.\nJump from the high ledge and keep gliding.", Vector2(40, 270), Vector2(350, 76))
	rb.hint("Ride on Pompadour's head; {pomp.skill} launches.\n{tt}: {tt.skill} pulls the lever above.", Vector2(740, 260), Vector2(420, 76))
	rb.gate("8-wide dye pool, both friends", ["carry"], {"gap": 8, "drop": 2})
	rb.gate("6-up cliff", ["launch"], {"rise": 6})
	rb.gate("Step lever", ["lever"])
	# Golden clip: one more launch, from the top of the cliff.
	rb.clip(31, 4)
	return rb


## Room 3: twist - the Sling Dash. A gel curtain hangs from the ceiling into a wide dye
## pool and grows back 2 s after it's smashed. The pair's carry flight runs into it, so
## pompadour (hanging) must press skill to be flung through it; twin-tails, suddenly
## lighter, bobs up and glides through the hole before it closes.
## Metrics: carry from 6 up reaches ~16 tiles; the fling covers 7.1 tiles flat, so
## flinging anywhere from x=18 to the curtain lands on the far side (a ~0.5 s window).
func _room_3() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room3", "3 - The Gel Curtain", Color("efe0f0"), BG % "bg_l1_03_gel_curtain"))
	rb.solid(0, 19, 8, 22)      # start floor
	rb.solid(9, 17, 10, 22)     # stairs up to the take-off counter
	rb.solid(11, 15, 12, 22)
	rb.solid(13, 13, 16, 22)    # take-off counter (6 up)
	rb.solid(25, 15, 38, 22)    # landing, right behind the curtain
	rb.dye_pool("DyePool", 17, 20, 8, 2)
	rb.spawn(1, 2, 19)
	rb.spawn(2, 4, 19)
	# Ceiling to the dye: no way over or under it.
	rb.gel_wall("GelCurtain", 23, 1, 2, 19, CURTAIN_REGROW)
	rb.exit(36, 12)
	rb.gate("Regrowing gel curtain over dye", ["sling"])
	rb.hint("Carry Pompadour, then {pomp.skill} for a sling dash.\nThe gel grows back: cross together.", Vector2(40, 270), Vector2(420, 76))
	# Golden clip: a launch up from the take-off counter.
	rb.clip(14, 4)
	return rb


## Room 4: the chapter's exam - every verb so far, in one chain, with two clocks.
##  1. Launch twin-tails onto the 6-up counter (pompadour can't follow by himself).
##  2. Her lever raises a step for him - but it springs back after a few seconds, so he
##     must already be waiting beside it (the step is 3 up, the counter 3 more: L1 R2's).
##  3. Carry him over the 10-wide dye from 2 higher (carry reaches 11.4; his jump 7.0).
##  4. His dash opens a gel wall that grows back: she must be right behind him.
## Twin-tails can glide the dye alone, but only his dash opens the way to the exit.
const SPLIT_ENDS_SPRING := 4.0
const SPLIT_ENDS_REGROW := 2.5
func _room_4() -> RoomBuilder:
	var rb := RoomBuilder.new(self, room_node("Room4", "4 - Split Ends", Color("f6e6d8"), BG % "bg_l1_02_washing_basin"))
	rb.solid(0, 19, 8, 22)      # start floor
	rb.solid(9, 13, 14, 22)     # counter, 6 up
	rb.dye_pool("DyePool", 15, 20, 10, 2)
	rb.solid(15, 22, 24, 22)
	rb.solid(25, 15, 38, 22)    # far ledge, 2 below the counter
	rb.spawn(1, 2, 19)
	rb.spawn(2, 4, 19)
	# At the counter's left edge, away from the take-off: skill beside a lever pulls it
	# instead of grabbing a friend.
	var lever := rb.lever("StepLever", 9, 12, SPLIT_ENDS_SPRING)
	rb.block("SpringStep", 7, 19, 2, 3, Vector2i(0, -3), lever, true)
	rb.stripes("WaitHere", 7, 8, 19)
	rb.gel_wall("GelWall", 31, 10, 2, 5, SPLIT_ENDS_REGROW)
	rb.exit(35, 12)
	rb.gate("6-up counter", ["launch"], {"rise": 6})
	rb.gate("Spring lever step, timed", ["lever"])
	rb.gate("10-wide dye pool from 2 up, both friends", ["carry"], {"gap": 10, "drop": 2})
	rb.gate("Regrowing gel wall", ["dash_gel"])
	rb.hint("Launch {tt} up. Her lever only holds\nthe step for a moment: wait on the stripes!", Vector2(40, 250))
	rb.hint("Carry across, then {pomp.skill} through the gel -\nit grows back, so stay close!", Vector2(560, 150))
	# Golden clip: a launch up from the far ledge, before the gel grows back.
	rb.clip(28, 6)
	return rb
