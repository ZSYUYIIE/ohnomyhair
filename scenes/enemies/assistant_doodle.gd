extends RefCounted
## Generated crayon puppet; the stomp knob remains exactly at the physics target.
const ROBOT := preload("res://assets/art/crayon/barber_bot.png")
static func paint(c: Node2D, pose: StringName, time: float, age: float, facing: float, moving: bool, furious: bool, distance := 0.0) -> void:
	var bob := -absf(sin(distance/12.0))*2.0 if moving else 0.0
	var lean := sin(time*25)*0.025 if pose == &"windup" else 0.0
	if pose == &"dead": lean = minf(age,1.0)*0.5
	c.draw_set_transform(Vector2(0,bob),lean,Vector2(facing,1))
	c.draw_texture_rect(ROBOT,Rect2(-43,-119,86,119),false)
	for side in [-1.0,1.0]:
		var at := Vector2(side*49,-76)
		if pose in [&"windup",&"rain"]: at.y = -110
		if pose in [&"hurt",&"dazed",&"dead"]: at.y = -43
		Crayon.line(c,Vector2(side*31,-74),at,Color("50b590"),4.0)
		# Blades up in the hand; snipping while winding up or raining scissors.
		var snip := 0.12 + (0.22 * absf(sin(time * 12.0)) if pose in [&"windup", &"rain"] else 0.1)
		var body := Transform2D(lean, Vector2(facing,1), 0.0, Vector2(0,bob))
		c.draw_set_transform_matrix(body * Transform2D(-PI/2.0, at))
		Crayon.scissors(c, Vector2.ZERO, 40.0, snip)
		c.draw_set_transform_matrix(body)
	c.draw_set_transform(Vector2.ZERO)
	Crayon.line(c,Vector2(0,-113),Vector2(0,-128),Crayon.INK,2.0)
	c.draw_circle(Vector2(0,-128),8,Crayon.GOLD if pose == &"dazed" else Color("e77869"))
	if pose == &"dazed":
		for i in 3:
			var at := Vector2(cos(time*3+i*TAU/3)*24,-145+sin(time*3+i*TAU/3)*5)
			Crayon.line(c,at-Vector2(3,0),at+Vector2(3,0),Crayon.GOLD,2.0)
	if pose == &"windup": c.draw_string(UiTheme.heading_font(),Vector2(-5,-145),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Crayon.INK)
	if pose == &"charge":
		for i in 3: Crayon.line(c,Vector2(-facing*55,-30-i*13),Vector2(-facing*75,-34-i*13),Crayon.INK,2.0)
