extends Control
## The chapter map on the same crumpled paper as everything else: four pictures, a dashed
## route, the two friends as they look in the game, and one yellow ring round the choice.
signal chapter_selected(index: int)
signal play_requested
signal back_requested
signal opening_requested
signal rooms_requested
const DESIGN := Vector2(1672, 941)
const HIT_RECTS := [Rect2(55,350,300,355), Rect2(465,210,310,350), Rect2(840,295,430,445), Rect2(1370,235,250,370)]
const PICTURES := [preload("res://assets/art/ui/map/chapter1.png"), preload("res://assets/art/ui/map/chapter2.png"),
	preload("res://assets/art/ui/map/chapter3.png"), preload("res://assets/art/ui/map/chapter4.png")]
const LOCKED := preload("res://assets/art/ui/map/chapter4_locked.png")
const BACK := preload("res://assets/art/ui/map/back.png")
const LOOP := preload("res://assets/art/ui/title/main_menu_loop.png")
## Where each picture goes while its chapter isn't the chosen one.
const ICONS := [Rect2(65,415,280,275), Rect2(470,268,295,255), Rect2(850,378,330,290), Rect2(1316,292,356,324)]
## The friends mid-jump: frame 3 of their jump strips, feet on y 332 of a 448x352 frame.
const PINK := preload("res://assets/art/characters/twin_tails/jump.png")
const BLUE := preload("res://assets/art/characters/pompadour/jump.png")
const FRAME := Rect2(896, 0, 448, 352)
var friends: Node2D
var canvas: Control
var buttons: Array[Button] = []
var hit_areas: Array[Button] = []
var selected := 0
var back: Button
var opening_button: Button
var rooms_button: Button
var play_button: Button
var stage_name: Label
var stage_detail: Label
var footer: VBoxContainer
var shortcuts: Label
var toast: Label
var _toast_timer: Timer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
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
	friends.draw.connect(func():
		for who in [[PINK, -66.0], [BLUE, 84.0]]:
			var k := 0.5
			friends.draw_texture_rect_region(who[0], Rect2(who[1] - 224.0 * k, 738.0 - 332.0 * k, 448.0 * k, 352.0 * k), FRAME))
	canvas.add_child(friends)
	for i in 4:
		var area := _button("", HIT_RECTS[i], 32)
		area.name = "Stage%dHitArea" % (i + 1)
		area.focus_mode = Control.FOCUS_NONE
		_empty(area)
		area.pressed.connect(_choose.bind(i))
		hit_areas.append(area)
		var button := _button("", HIT_RECTS[i], 32)
		button.name = "Chapter%d" % (i + 1)
		_empty(button)
		button.pressed.connect(_choose.bind(i))
		button.focus_entered.connect(canvas.queue_redraw)
		button.focus_exited.connect(canvas.queue_redraw)
		buttons.append(button)
	back = _button("", Rect2(20,20,140,90), 38)
	back.tooltip_text = "Back"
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
	footer = VBoxContainer.new()
	footer.name = "MapFooter"
	footer.position = Vector2(0,748)
	footer.size = Vector2(390,174)
	footer.add_theme_constant_override("separation",12)
	canvas.add_child(footer)
	stage_name = UiTheme.heading("",42)
	stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(stage_name)
	stage_detail = UiTheme.label("",24)
	stage_detail.hide()
	footer.add_child(stage_detail)
	play_button = Button.new()
	play_button.text = "GO"
	play_button.custom_minimum_size = Vector2(132,78)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.add_theme_font_size_override("font_size",72)
	_empty(play_button)
	_loop_when_pointed(play_button, Rect2(-46, -8, 224, 102))
	play_button.pressed.connect(func(): play_requested.emit())
	UiTheme.wire_button(play_button)
	footer.add_child(play_button)
	shortcuts = UiTheme.label("",20)
	shortcuts.hide()
	footer.add_child(shortcuts)
	toast = UiTheme.label("",28)
	toast.position = Vector2(330,130)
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

func _paint() -> void:
	var title := "Where next?"
	var wide := 0.0
	for letter in title: wide += UiTheme.heading_font().get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,118).x
	Crayon.letters(canvas,title,Vector2((DESIGN.x-wide)*0.5,118),118)
	canvas.draw_texture_rect(BACK,Rect2(20,20,140,93),false)
	for i in 3:
		var a: Vector2 = HIT_RECTS[i].get_center()
		var b: Vector2 = HIT_RECTS[i+1].get_center()
		for segment in range(5,16,2):
			var t := float(segment)/20.0
			var mid := a.lerp(b,t+0.0225)
			var selected_center := Vector2(clampf(HIT_RECTS[selected].get_center().x,235,1437),549)
			if ((mid-selected_center)/Vector2(230,210)).length() < 1.0: continue
			Crayon.line(canvas,a.lerp(b,t),a.lerp(b,t+0.045),Color("be928f"),9.0)
	for i in 4:
		var rect: Rect2 = HIT_RECTS[i]
		var destination: Rect2 = ICONS[i]
		if i == selected:
			var f := minf(330.0/destination.size.x,240.0/destination.size.y)
			var fit: Vector2 = destination.size*f
			destination = Rect2(Vector2(clampf(rect.get_center().x,235,1437)-fit.x*0.5,370),fit)
		Crayon.picture(canvas, LOCKED if i == 3 and not Progress.is_unlocked(i) else PICTURES[i], destination)
		var number_at := rect.position+Vector2(75,48)
		if i == selected: number_at = Vector2(clampf(rect.get_center().x,235,1437)-40,325)
		Crayon.letters(canvas,str(i+1),number_at,88)
		if buttons[i].has_focus(): Crayon.line(canvas,number_at+Vector2(-3,12),number_at+Vector2(45,10),Crayon.GOLD,7.0)
		if Progress.is_cleared(i): Crayon.check(canvas,number_at+Vector2(71,-26))
		if Progress.is_unlocked(i) and Progress.clips_total(i) > 0: _clip_count(i, number_at+Vector2(120,-30))
		elif not Progress.is_unlocked(i) and i != 3:
			Crayon.letters(canvas,"?",rect.position+Vector2(155,48),60,Color("be928f"))
	var center: float = clampf(HIT_RECTS[selected].get_center().x,235,1437)
	Crayon.loop(canvas,Rect2(center-220,350,440,398),Crayon.GOLD,10.0)
	friends.position.x = center
	friends.queue_redraw()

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
	Crayon.letters(canvas, "%d/%d" % [found, total], at + Vector2(40, 14), 38, Crayon.INK if found == total else Crayon.INK)

func refresh(index: int, names: Array[String]) -> void:
	selected = index
	footer.position.x = clampf(HIT_RECTS[index].get_center().x,235,1437)-195
	stage_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in buttons.size():
		var area: Rect2 = HIT_RECTS[i]
		if i == selected: area = Rect2(clampf(area.get_center().x,235,1437)-210,350,420,392)
		buttons[i].position = area.position
		buttons[i].size = area.size
		hit_areas[i].position = area.position
		hit_areas[i].size = area.size
		var unlocked := Progress.is_unlocked(i)
		buttons[i].disabled = not unlocked
		buttons[i].mouse_filter = Control.MOUSE_FILTER_STOP if unlocked else Control.MOUSE_FILTER_IGNORE
		buttons[i].tooltip_text = names[i]
		hit_areas[i].tooltip_text = names[i] if unlocked else "Complete chapter %d to unlock" % i
	toast.hide()
	_toast_timer.stop()
	canvas.queue_redraw()

func _choose(index: int) -> void:
	if Progress.is_unlocked(index):
		buttons[index].grab_focus()
		chapter_selected.emit(index)
	else:
		toast.text = "Complete chapter %d to unlock this stop." % index
		toast.show()
		_toast_timer.start()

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
		if UiTheme.pointed_at(button): button.draw_texture_rect(LOOP, loop, false))
