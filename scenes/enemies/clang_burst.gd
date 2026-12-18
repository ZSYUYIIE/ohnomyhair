class_name ClangBurst
extends Node2D
## A burst of wax rays that grows and fades: the "clang" where a hit bounces off the boss
## (gold), or a star where a stomp lands. Frees itself.

const LIFE := 0.4

var color := Crayon.GOLD
var size := 1.0
var _t := 0.0


static func at(parent: Node, global_pos: Vector2, scale_by := 1.0, tint := Crayon.GOLD) -> ClangBurst:
	var b := ClangBurst.new()
	b.size = scale_by
	b.color = tint
	parent.add_child(b)
	b.global_position = global_pos
	return b


func _ready() -> void:
	z_index = 15


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var ink := Color(color, 1.0 - k * k)
	for i in 9:
		var a := i * TAU / 9.0 + 0.2
		var long := i % 2 == 0
		var r0 := (10.0 if long else 14.0) * size * (1.0 + k * 0.6)
		var r1 := r0 + (26.0 if long else 16.0) * size
		Crayon.line(self, Vector2.from_angle(a) * r0, Vector2.from_angle(a) * r1, ink, 5.0)
