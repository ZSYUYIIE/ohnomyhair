@tool
class_name Hazard
extends Area2D
## Hair dye: a player overlapping it while active loses a heart and returns to safe ground.
## Position is the top-left corner.

@export var size := Vector2(128, 64):
	set(value):
		size = value
		queue_redraw()
@export var color := Color("8e44ad")


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	add_to_group("hazards")  # players never take a spot inside one as their safe ground
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
	$Shape.position = size / 2.0


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_active():
		return
	var me := Rect2(global_position, size)
	for body in get_overlapping_bodies():
		# The overlap list can lag a physics step behind a teleport: a player who just
		# respawned elsewhere would die twice. Trust only a real rect overlap.
		if body is Player and not me.intersects(Rect2(body.global_position - Player.HALF_SIZE, Player.HALF_SIZE * 2.0)):
			continue
		_touch(body)


## What touching it does: hair dye costs a heart and sends a player back to safe
## ground (the last heart ends the attempt). Hazards that only hurt override this.
func _touch(body: Node) -> void:
	if body is Player:
		body.dunk()
	elif body.has_method("die"):
		body.die()


func is_active() -> bool:
	return true


## The hazard's area in world space (position is the top-left corner).
func world_rect() -> Rect2:
	return Rect2(global_position, size)


## Three paintings of the pool, 480 px long; a shorter pool uses the left part.
const POOL := preload("res://assets/art/obstacles/dye_pool.png")
const POOL_FPS := 2.5
const POOL_FRAME := Vector2(960, 160)
var _frame := 0


func _process(_delta: float) -> void:
	var now := int(Time.get_ticks_msec() / 1000.0 * POOL_FPS) % 3
	if now != _frame:
		_frame = now
		queue_redraw()


func _draw() -> void:
	# The waves stand up to 12 px above the hazard's edge; the wax below fills it exactly.
	var lift := 12.0
	var x := 0.0
	while x < size.x:
		var w := minf(POOL_FRAME.x / 2.0, size.x - x)
		draw_texture_rect_region(POOL, Rect2(x, -lift, w, size.y + lift), Rect2(0, POOL_FRAME.y * _frame, w * 2.0, minf(POOL_FRAME.y, (size.y + lift) * 2.0)))
		x += w
