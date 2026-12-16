extends RefCounted
## Crayon pull frames now use the same packed canvas and baseline as every pose.
const SHEET := preload("res://assets/art/characters/twin_tails/pull.png")
const SCALE := 1.0
const MATERIAL: Material = null
static func get_frames() -> SpriteFrames:
	return preload("res://assets/art/characters/twin_tails/frames.tres")
