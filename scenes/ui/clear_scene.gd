class_name ClearScene
extends Control
## A chapter is cleared: the friends run in, celebrate beside what the chapter was about and
## leave through the door - four seconds, any key moves on. Replaying a single room ends on
## the same sheet, with the friends hopping over three words instead.

signal finished
signal chosen(action: String)  # "replay", "rooms", "map" (room replays only)
const DESIGN := Vector2(1672, 941)
const SECONDS := 4.0
## Keys still held or mashed from the level don't skip it at once.
const INPUT_GRACE := 1.0
const PICTURES := [preload("res://assets/art/ui/map/chapter1.png"), preload("res://assets/art/ui/map/chapter2.png"),
	preload("res://assets/art/ui/map/chapter3.png"), preload("res://assets/art/enemies/boss/dazed.png")]
const DOOR := preload("res://assets/art/props/exit_door_open.png")
const ComboDemo := preload("res://scenes/ui/combo_demo.gd")
const PINK := Color("ee3f9c")
const BLUE := Color("2f66e0")
const MIDDLE := 836.0
const DOOR_X := 1450.0
## Where she and he stop to celebrate.
const SPOTS := [548.0, 1124.0]
const SIZE := 0.8

var chapter := 0
var time_text := ""
var new_best := false
var replay := false
var words: Array[Button] = []
var _t := 0.0
var _done := false
var _cheered := false
var _canvas: Control
var _friends: Node2D
var _front: Node2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	var paper := TextureRect.new()
	paper.texture = GroundArt.PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	_canvas = Control.new()
	_canvas.size = DESIGN
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	_friends = Node2D.new()
	_friends.material = Player.paper_face()
	_friends.draw.connect(_paint_friends)
	_canvas.add_child(_friends)
	_front = Node2D.new()
	_front.draw.connect(_paint_front)
	_canvas.add_child(_front)
	if replay: _add_words()
	resized.connect(_fit)
	_fit()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _add_words() -> void:
	for entry in [["Again", "replay"], ["Rooms", "rooms"], ["Map", "map"]]:
		var word := UiTheme.word(entry[0], 70)
		word.position = Vector2(336 + words.size() * 344, 800)
		word.size = Vector2(312, 110)
		word.pressed.connect(func(): chosen.emit(entry[1]))
		_canvas.add_child(word)
		words.append(word)
	UiTheme.focus_loop(words)
	UiTheme.focus_if_visible.call_deferred(words[0])


## Presses the word with this label (used by tests).
func press(label: String) -> void:
	for word in words:
		if word.text == label:
			word.pressed.emit()
			return
	push_error("ClearScene has no word '%s'" % label)


func _fit() -> void:
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - DESIGN * factor) * 0.5


func _process(delta: float) -> void:
	_t += delta
	if not _cheered and _t > SECONDS * 0.26:
		_cheered = true
		Sound.play("bell" if chapter == 1 and not replay else "jump")
	for layer: CanvasItem in [_canvas, _friends, _front]: layer.queue_redraw()
	if not replay and _t >= SECONDS: _finish()


func _input(event: InputEvent) -> void:
	UiTheme.note_input(event)
	if replay:
		for word in words: word.queue_redraw()
		return
	var pressed: bool = event is InputEventKey and event.pressed and not event.echo or event is InputEventJoypadButton and event.pressed or event is InputEventMouseButton and event.pressed
	if pressed:
		get_viewport().set_input_as_handled()
		if _t >= INPUT_GRACE: _finish()


func _finish() -> void:
	if _done: return
	_done = true
	finished.emit()


## How far a stretch of the scene has got (0..1), in shares of SECONDS.
func _part(from: float, to: float) -> float:
	return clampf((_t / SECONDS - from) / (to - from), 0.0, 1.0)


static func _ground(x: float) -> float:
	return 742.0 + 8.0 * sin(x / 190.0) + 4.0 * sin(x / 71.0)


func _paint() -> void:
	var line := PackedVector2Array()
	for x in range(18, 1660, 16): line.append(Vector2(x, _ground(x)))
	Crayon.stroke(_canvas.get_canvas_item(), line, Crayon.INK, 11.0)
	_canvas.draw_texture_rect(DOOR, Rect2(DOOR_X - 60, _ground(DOOR_X) - 290, 201, 302), false)
	var pop := ease(clampf(_t / 0.35, 0.0, 1.0), 0.3)
	_say("Clear!", Vector2(MIDDLE, 196), int(170 * (0.6 + 0.4 * pop)))
	_say(time_text, Vector2(MIDDLE, 290), 58, UiTheme.MUTED)
	if new_best: _star(Vector2(MIDDLE + 130, 270))
	if replay: return
	var art: Texture2D = PICTURES[chapter]
	var at := Vector2(MIDDLE - art.get_width() * 0.5, _ground(MIDDLE) - art.get_height() + 8)
	if chapter == 3:  # the assistant, seeing stars and swaying
		_canvas.draw_set_transform(Vector2(MIDDLE, _ground(MIDDLE)), sin(_t * 5.0) * 0.06)
		_canvas.draw_texture_rect(art, Rect2(-154, -372, 307, 384), false)
		_canvas.draw_set_transform(Vector2.ZERO)
	else:
		_canvas.draw_texture(art, at)


func _say(text: String, at: Vector2, font_size: int, color := Crayon.INK) -> void:
	var wide := UiTheme.heading_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	Crayon.letters(_canvas, text, at - Vector2(wide * 0.5, 0), font_size, color)


## A new best time.
func _star(at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 6: points.append(at + Vector2.from_angle(-PI * 0.5 + i * TAU * 0.4) * (27.0 + 3.0 * sin(i * 2.1)))
	Crayon.stroke(_canvas.get_canvas_item(), points, Crayon.GOLD, 9.0)


func _paint_friends() -> void:
	var frame := int(_t * 12.0) % 6
	if replay:
		for i in 2:
			var up := maxf(0.0, sin(_t * 5.0 + i * 1.1)) * 70.0
			var x: float = [700.0, 960.0][i]
			ComboDemo.friend(_friends, i, "jump" if up > 6.0 else "idle", 2 if up > 6.0 else int(_t * 6.0) % 6, Vector2(x, _ground(x) - 3 - up), SIZE)
		return
	var arrive := _part(0.0, 0.24)
	var cheer := _part(0.24, 0.64)
	for i in 2:
		# He is ahead on the way in and on the way out.
		var leave := _part(0.64, 0.95 if i == 0 else 0.86)
		var x: float = lerpf(-170.0 + i * 130.0, SPOTS[i], arrive) if leave == 0.0 else lerpf(SPOTS[i], DOOR_X, leave)
		var up := 0.0
		var anim := "run"
		if arrive >= 1.0 and leave == 0.0:
			up = absf(sin(cheer * TAU + i * 0.5)) * 105.0
			anim = "jump" if up > 8.0 else "idle"
			if chapter == 2 and i == 0:  # the warm air holds her up
				anim = "glide"
				up = sin(cheer * PI) * 120.0
		if leave >= 1.0: continue
		ComboDemo.friend(_friends, i, anim, 2 if anim == "jump" else frame, Vector2(x, _ground(x) - 3 - up), SIZE)


func _paint_front() -> void:
	var cheer := _part(0.24, 0.72)
	if replay or cheer <= 0.0 or cheer >= 1.0: return
	var fade := minf(1.0, (1.0 - cheer) * 5.0)
	match chapter:
		0:  # snipped hair
			for i in 18:
				var fall := fposmod(cheer * 1.5 + i * 0.137, 1.0)
				var at := Vector2(520 + i * 37 + sin(fall * 9.0 + i) * 16, 350 + fall * 370)
				var turn := Vector2.from_angle(i * 1.9 + fall * 4.0) * 12.0
				Crayon.stroke(_front.get_canvas_item(), PackedVector2Array([at - turn, at + turn.orthogonal() * 0.5, at + turn]), Color(PINK if i % 2 else BLUE, fade), 7.0)
		1:  # ding, ding
			var bell := Vector2(930, _ground(930) - 166)
			for i in 5:
				var ray := Vector2.from_angle(-2.75 + i * 0.6)
				var out := 44.0 + 12.0 * sin(cheer * 46.0)
				Crayon.line(_front, bell + ray * out, bell + ray * (out + 34), Color(Crayon.GOLD, fade), 9.0)
		2:  # bubbles, gone before they reach the lettering
			for i in 11:
				var rise := fposmod(cheer * 1.3 + i * 0.173, 1.0)
				var round := 13.0 + (i % 4) * 7.0
				var at := Vector2(640 + i * 38 + sin(rise * 7.0 + i) * 18, 600 - rise * 265)
				Crayon.loop(_front, Rect2(at - Vector2.ONE * round, Vector2.ONE * round * 2.0), Color(0.27, 0.63, 0.87, minf(fade, (1.0 - rise) * 4.0)), 6.0, i, 1.1, 0.4)
