class_name HairClip
extends Area2D
## Optional golden hair clip on a harder path. Either friend picks it up by touching it;
## it only counts once the room is cleared (a restart puts it back). Clips found before
## are drawn as a faint outline and can be picked up again for fun.

const RADIUS := 18.0
var _taken := false
var _t := 0.0
var _found_before := false


func _ready() -> void:
	add_to_group("hair_clips")
	collision_layer = 0
	collision_mask = Layers.PLAYERS
	monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_found_before = Progress.has_clip(clip_key())


## "<chapter id>/<room node name>": one clip per room.
func clip_key() -> String:
	var level := _level()
	var chapter := Progress.index_of(level.scene_file_path) if level else -1
	var room := get_parent()
	return "%s/%s" % [Progress.LEVELS[chapter].id if chapter >= 0 else "?", room.name if room else "?"]


func _level() -> Level:
	var n := get_parent()
	while n and not (n is Level):
		n = n.get_parent()
	return n as Level


func _on_body_entered(body: Node) -> void:
	if _taken or not (body is Player) or not body.alive:
		return
	_taken = true
	Sound.play("tonic", 0.0, 2.0)
	var level := _level()
	if level:
		level.found_clip(self)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 40.0, 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(hide)


func is_taken() -> bool:
	return _taken


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_t * 3.0) * 3.0)
	var gold := Crayon.GOLD if not _found_before else Color(Crayon.GOLD, 0.45)
	# A barrette: a rounded gold bar with a clasp, and a glint that sweeps across.
	var bar := PackedVector2Array()
	for i in 17:
		var a := float(i) / 16.0 * TAU
		bar.append(bob + Vector2(cos(a) * 15.0, sin(a) * 6.0))
	draw_circle(bob, 19.0, Color(1, 1, 1, 0.7))
	draw_colored_polygon(bar, gold)
	for i in 16:
		Crayon.line(self, bar[i], bar[i + 1], Color("a8740f"), 1.6)
	Crayon.line(self, bob + Vector2(-9, 0), bob + Vector2(9, 0), Color("a8740f"), 1.4)
	draw_circle(bob + Vector2(10, 0), 2.6, Crayon.PINK)
	var glint := fmod(_t * 0.8, 1.6) - 0.3
	if glint >= 0.0 and glint <= 1.0:
		var gx := -14.0 + glint * 28.0
		Crayon.line(self, bob + Vector2(gx - 2, -5), bob + Vector2(gx + 2, 5), Color.WHITE, 2.0)
	for i in 3:
		var a := _t * 2.0 + i * TAU / 3.0
		var p := bob + Vector2(cos(a) * 24.0, sin(a) * 12.0)
		Crayon.line(self, p - Vector2(2.5, 0), p + Vector2(2.5, 0), gold, 1.6)
		Crayon.line(self, p - Vector2(0, 2.5), p + Vector2(0, 2.5), gold, 1.6)
