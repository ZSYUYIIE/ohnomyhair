extends RefCounted
## The assistant, one painting per pose (assets/art/enemies/boss/, painted at 2x: feet on
## y 300, stomp knob centred on (128, 44) - exactly the physics target, 128 px up).
const POSES := {
	&"walk": preload("res://assets/art/enemies/boss/walk.png"),
	&"shoot": preload("res://assets/art/enemies/boss/shoot.png"),
	&"windup": preload("res://assets/art/enemies/boss/windup.png"),
	&"charge": preload("res://assets/art/enemies/boss/charge.png"),
	&"rain": preload("res://assets/art/enemies/boss/rain.png"),
	&"dazed": preload("res://assets/art/enemies/boss/dazed.png"),
	&"hurt": preload("res://assets/art/enemies/boss/hurt.png"),
	&"dead": preload("res://assets/art/enemies/boss/dead.png"),
}
static func paint(c: Node2D, pose: StringName, time: float, age: float, facing: float, moving: bool, _furious: bool, distance := 0.0) -> void:
	var bob := -absf(sin(distance/12.0))*2.0 if moving else 0.0
	var lean := sin(time*25)*0.025 if pose == &"windup" else sin(time*4)*0.04 if pose == &"dazed" else 0.0
	if pose == &"dead": lean = minf(age,1.0)*0.5
	c.draw_set_transform(Vector2(0,bob),lean,Vector2(facing,1))
	c.draw_texture_rect(POSES.get(pose, POSES[&"walk"]),Rect2(-64,-150,128,160),false)
	c.draw_set_transform(Vector2.ZERO)
	if pose == &"charge":
		for i in 3: Crayon.line(c,Vector2(-facing*55,-30-i*13),Vector2(-facing*75,-34-i*13),Crayon.INK,2.0)
