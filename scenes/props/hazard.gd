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


func _draw() -> void:
	Crayon.hatch(self,Rect2(Vector2.ZERO,size),Color("a02ac8"))
	# Explicit danger surface matches the original rectangular hazard.
	for x in range(0,int(size.x),18):
		Crayon.line(self,Vector2(x,3),Vector2(minf(x+9,size.x),0),Color("9222c7"),3.0)
		Crayon.line(self,Vector2(minf(x+9,size.x),0),Vector2(minf(x+18,size.x),3),Color("9222c7"),3.0)
