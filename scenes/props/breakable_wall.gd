@tool
class_name BreakableWall
extends StaticBody2D
## Hair-gel wall. Position is the top-left corner. A pompadour dash calls smash().
## regrow_time > 0: the gel oozes back after that many seconds (once nobody is inside),
## so one friend can't smash it and leave it open for the other.

@export var size := Vector2(64, 160):
	set(value):
		size = value
		queue_redraw()

@export var regrow_time := 0.0
## Reinforced salon gel needs the Afro + Pompadour cannonball combo.
@export var requires_cannonball := false

const TOP := preload("res://assets/art/props/gel_top.png")
const MIDDLE := preload("res://assets/art/props/gel_middle.png")
const BOTTOM := preload("res://assets/art/props/gel_bottom.png")

var _broken := false
var _regrow_left := 0.0


func _ready() -> void:
	queue_redraw()
	if Engine.is_editor_hint():
		return
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
	$Shape.position = size / 2.0


func smash(powered := false) -> void:
	if _broken or (requires_cannonball and not powered):
		return
	_broken = true
	Sound.play("gel_smash")
	$Shape.set_deferred("disabled", true)
	var tween := create_tween()
	if regrow_time > 0.0:
		_regrow_left = regrow_time
		tween.tween_property(self, "modulate:a", 0.15, 0.2)
	else:
		tween.tween_property(self, "modulate:a", 0.0, 0.25)
		tween.tween_callback(queue_free)


func is_solid() -> bool:
	return not _broken


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not _broken or regrow_time <= 0.0:
		return
	_regrow_left -= delta
	if _regrow_left > 0.0 or _player_inside():
		return
	_broken = false
	Sound.play("gel_regrow", 0.05, -4.0)
	$Shape.set_deferred("disabled", false)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _player_inside() -> bool:
	var me := Rect2(global_position, size)
	for p: Player in get_tree().get_nodes_in_group("players"):
		if me.intersects(Rect2(p.global_position - Player.HALF_SIZE, Player.HALF_SIZE * 2.0)):
			return true
	return false


func _draw() -> void:
	# Painted at 2x: caps, and a middle that repeats down the wall.
	var cap := size.x * TOP.get_height() / TOP.get_width()
	var tile := size.x * MIDDLE.get_height() / MIDDLE.get_width()
	var y := cap
	while y < size.y - cap:
		var h := minf(tile, size.y - cap - y)
		draw_texture_rect_region(MIDDLE, Rect2(0, y, size.x, h), Rect2(0, 0, MIDDLE.get_width(), MIDDLE.get_height() * h / tile))
		y += h
	draw_texture_rect(TOP, Rect2(0, 0, size.x, cap), false)
	draw_texture_rect(BOTTOM, Rect2(0, size.y - cap, size.x, cap), false)
