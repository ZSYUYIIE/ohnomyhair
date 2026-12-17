extends Control
## The chapter map on the same crumpled paper as everything else: four pictures over one
## wobbly ground line, with the two friends standing under the chapter they're in. Pointing
## at a chapter draws a yellow loop and its name; choosing it sends the friends running
## there, and the chapter starts when they arrive. Choosing it again skips the run.
signal chapter_pointed(index: int)
signal play_requested(index: int)
signal back_requested
signal opening_requested
signal rooms_requested
const DESIGN := Vector2(1672, 941)
const PICTURES := [preload("res://assets/art/ui/map/chapter1.png"), preload("res://assets/art/ui/map/chapter2.png"),
	preload("res://assets/art/ui/map/chapter3.png"), preload("res://assets/art/ui/map/chapter4.png")]
const LOCKED := [preload("res://assets/art/ui/map/chapter1_locked.png"), preload("res://assets/art/ui/map/chapter2_locked.png"),
	preload("res://assets/art/ui/map/chapter3_locked.png"), preload("res://assets/art/ui/map/chapter4_locked.png")]
const BACK := preload("res://assets/art/ui/map/back.png")
const LOOP := preload("res://assets/art/ui/title/main_menu_loop.png")
## Middle of each picture. They are shown at their own size, so their wax is as broad as the
## main page's: never scale them.
const STOPS := [Vector2(228, 396), Vector2(626, 388), Vector2(1052, 398), Vector2(1462, 390)]
const HIT_SIZE := Vector2(360, 360)
## The yellow loop round each picture: its size, and which crooked shape (a Crayon.loop seed).
const LOOPS := [[Vector2(350, 366), 1], [Vector2(410, 380), 2], [Vector2(450, 420), 7], [Vector2(384, 420), 4]]
## The friends' strips: 448x352 frames, feet on y 332.
const FRIENDS := ["twin_tails", "pompadour"]
const FRAME := Vector2(448, 352)
const FEET := Vector2(224, 332)
const FRIEND_SCALE := 0.74
## How far left / right of the middle each friend stands.
const SPREAD := [-74.0, 84.0]
const HOP := 60.0
var friends: Node2D
var canvas: Control
var buttons: Array[Button] = []
var hit_areas: Array[Button] = []
var names: Array[String] = []
## The chapter pointed at or focused last.
var selected := 0
## Where the friends stand, and where they are running to (-1 = nowhere).
var here := 0
var going := -1
var back: Button
var opening_button: Button
var rooms_button: Button
var stage_name: Label
var toast: Label
var _toast_timer: Timer
var _strips := {}
var _x := 0.0
var _hop := 0.0
var _left := false
var _run: Tween
## A locked picture shakes its head: how far, and which one.
var _shake := 0.0
var _shaken := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	for who in FRIENDS:
		for anim in ["idle", "run", "jump"]: _strips[who + anim] = load("res://assets/art/characters/%s/%s.png" % [who, anim])
	var paper := TextureRect.new()
	paper.texture = GroundArt.PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	canvas = Control.new()
	canvas.name = "MapCanvas"
	canvas.size = DESIGN
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_paint)
	friends = Node2D.new()
	friends.material = Player.paper_face()
	friends.draw.connect(_paint_friends)
	canvas.add_child(friends)
	for i in 4:
		var rect := Rect2(STOPS[i] - HIT_SIZE * 0.5, HIT_SIZE)
		var area := _button("", rect, 32)
		area.name = "Stage%dHitArea" % (i + 1)
		area.focus_mode = Control.FOCUS_NONE
		_empty(area)
		area.pressed.connect(_choose.bind(i))
		hit_areas.append(area)
		var button := _button("", rect, 32)
		button.name = "Chapter%d" % (i + 1)
		_empty(button)
		button.pressed.connect(_choose.bind(i))
		button.mouse_entered.connect(func(): UiTheme.focus_if_visible(button))
		button.focus_entered.connect(func(): chapter_pointed.emit(i))
		for changed: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited]:
			changed.connect(show_pointed)
		buttons.append(button)
	back = _button("", Rect2(20,20,140,90), 38)
	_empty(back)
	back.pressed.connect(func(): back_requested.emit())
	opening_button = _button("Story", Rect2(1450,35,150,65), 38)
	_empty(opening_button)
	opening_button.pressed.connect(func(): opening_requested.emit())
	rooms_button = _button("Rooms", Rect2(1280,35,150,65), 38)
	_empty(rooms_button)
	rooms_button.visible = Progress.campaign_completed()
	rooms_button.pressed.connect(func(): rooms_requested.emit())
	for word in [opening_button, rooms_button]: _loop_when_pointed(word, Rect2(-22, -10, 194, 88))
	_loop_when_pointed(back, Rect2(-14, -14, 168, 118))
	stage_name = UiTheme.heading("",56)
	stage_name.size = Vector2(560,70)
	stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(stage_name)
	toast = UiTheme.label("",28)
	toast.position = Vector2(330,142)
	toast.size = Vector2(1012,48)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(toast)
	toast.hide()
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 2.8
	_toast_timer.timeout.connect(toast.hide)
	add_child(_toast_timer)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	if not is_instance_valid(canvas): return
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - DESIGN * factor) * 0.5

func _process(_delta: float) -> void:
	if is_visible_in_tree(): friends.queue_redraw()

## The ground the friends run along.
static func _ground(x: float) -> float:
	return 812.0 + 15.0 * sin(x / 210.0 + 0.6) + 6.0 * sin(x / 83.0) - 10.0 * sin(x / 410.0)

func _paint() -> void:
	var title := "Where next?"
	var wide := 0.0
	for letter in title: wide += UiTheme.heading_font().get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,118).x
	Crayon.letters(canvas,title,Vector2((DESIGN.x-wide)*0.5,118),118)
	canvas.draw_texture_rect(BACK,Rect2(20,20,140,93),false)
	var line := PackedVector2Array()
	for x in range(18, 1660, 16): line.append(Vector2(x, _ground(x) + sin(x * 0.7) * 1.4))
	Crayon.stroke(canvas.get_canvas_item(), line, Crayon.INK, 11.0)
	for i in 4:
		var art: Texture2D = PICTURES[i] if Progress.is_unlocked(i) else LOCKED[i]
		var off := Vector2(_shake if i == _shaken else 0.0, 0.0)
		canvas.draw_texture(art, STOPS[i] - art.get_size() * 0.5 + off)
		if Progress.is_unlocked(i) and Progress.clips_total(i) > 0: _clip_count(i, STOPS[i] + Vector2(70, 186))
	var ring := _ringed()
	if ring >= 0: Crayon.loop(canvas, Rect2(STOPS[ring] - LOOPS[ring][0] * 0.5, LOOPS[ring][0]), Crayon.GOLD, 11.0, LOOPS[ring][1])

func _paint_friends() -> void:
	var anim := "idle"
	if _hop > 0.0: anim = "jump"
	elif going >= 0: anim = "run"
	var seconds := Time.get_ticks_msec() / 1000.0
	for i in 2:
		var strip: Texture2D = _strips[FRIENDS[i] + anim]
		var frame := int(seconds * (12.0 if anim == "run" else 6.0) + i * 2) % int(strip.get_width() / FRAME.x)
		if anim == "jump": frame = 2
		var x: float = _x + SPREAD[i]
		friends.draw_set_transform(Vector2(x, _ground(x) - 3.0 - sin(_hop * PI) * HOP), 0.0, Vector2(-1.0 if _left else 1.0, 1.0) * FRIEND_SCALE)
		friends.draw_texture_rect_region(strip, Rect2(-FEET, FRAME), Rect2(Vector2(frame * FRAME.x, 0), FRAME))

## The one chapter with a yellow loop and its name under the ground: where the friends are
## running, else whatever the mouse or the keys point at.
func _ringed() -> int:
	if going >= 0: return going
	for i in buttons.size():
		if UiTheme.pointed_at(buttons[i]): return i
	return -1

func show_pointed() -> void:
	var ring := _ringed()
	var about := ring if ring >= 0 else selected
	stage_name.visible = ring >= 0
	if about < names.size(): stage_name.text = names[about]
	stage_name.position = Vector2(clampf(STOPS[about].x - 280.0, 20.0, DESIGN.x - 580.0), 846.0)
	canvas.queue_redraw()

## Golden clips found in a chapter: a little crayon barrette and "2/4".
func _clip_count(chapter: int, at: Vector2) -> void:
	var found := Progress.clips_found(chapter)
	var total := Progress.clips_total(chapter)
	var gold := Crayon.GOLD if found > 0 else Color("cfc7b8")
	var bar := PackedVector2Array()
	for k in 17:
		var a := float(k) / 16.0 * TAU
		bar.append(at + Vector2(16, 0) + Vector2(cos(a) * 16.0, sin(a) * 7.0))
	canvas.draw_colored_polygon(bar, gold)
	for k in 16: Crayon.line(canvas, bar[k], bar[k + 1], Color("a8740f"), 1.8)
	Crayon.letters(canvas, "%d/%d" % [found, total], at + Vector2(40, 14), 38, Crayon.INK)

func refresh(index: int, chapter_names: Array[String]) -> void:
	selected = index
	names = chapter_names
	for i in buttons.size():
		var unlocked := Progress.is_unlocked(i)
		buttons[i].disabled = not unlocked
		buttons[i].mouse_filter = Control.MOUSE_FILTER_STOP if unlocked else Control.MOUSE_FILTER_IGNORE
	toast.hide()
	_toast_timer.stop()
	show_pointed()

## Put the friends under a chapter without running there.
func stand_at(index: int) -> void:
	here = index
	stop_run()

## Sends the friends to a chapter, which starts when they get there.
func travel(index: int) -> void:
	if not Progress.is_unlocked(index): return
	if going == index:
		_arrive()
		return
	if _run: _run.kill()
	going = index
	_hop = 0.0
	var to: float = STOPS[index].x
	_run = create_tween()
	if absf(to - _x) > 1.0:
		_left = to < _x
		_run.tween_property(self, "_x", to, 0.45 + absf(to - _x) / 1500.0)
	_run.tween_callback(func(): Sound.play("jump"))
	_run.tween_property(self, "_hop", 1.0, 0.32).from(0.0)
	_run.tween_callback(_arrive)
	show_pointed()

func _arrive() -> void:
	here = going
	stop_run()
	play_requested.emit(here)

## Leaving the map mid-run: the friends are back where they stood.
func stop_run() -> void:
	if _run: _run.kill()
	going = -1
	_hop = 0.0
	_left = false
	_x = STOPS[here].x
	show_pointed()

func _choose(index: int) -> void:
	if Progress.is_unlocked(index):
		UiTheme.focus_if_visible(buttons[index])
		travel(index)
		return
	toast.text = "Complete chapter %d to unlock this stop." % index
	toast.show()
	_toast_timer.start()
	_shaken = index
	create_tween().tween_method(func(t: float):
		_shake = sin(t * TAU * 3.0) * 14.0 * (1.0 - t)
		canvas.queue_redraw(), 0.0, 1.0, 0.45)

func _button(text: String, rect: Rect2, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size",font_size)
	UiTheme.wire_button(button,1.025)
	canvas.add_child(button)
	return button

func _empty(button: Button) -> void:
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())

## The same loop NEW GAME wears on the title, drawn while the word is pointed at.
func _loop_when_pointed(button: Button, loop: Rect2) -> void:
	for changed: Signal in [button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited]:
		changed.connect(button.queue_redraw)
	button.draw.connect(func():
		if not UiTheme.pointed_at(button): return
		if loop.size.aspect() < 1.5: Crayon.loop(button, loop, Crayon.GOLD, 8.0)
		else: button.draw_texture_rect(LOOP, loop, false))
