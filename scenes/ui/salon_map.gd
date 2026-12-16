extends Control
## One fitted sheet: generated props, a quiet dashed route, and one yellow selection ring.
signal chapter_selected(index: int)
signal play_requested
signal back_requested
signal opening_requested
signal rooms_requested
const DESIGN := Vector2(1672, 941)
const HIT_RECTS := [Rect2(101,318,386,317), Rect2(500,160,330,300), Rect2(900,330,370,310), Rect2(1300,170,300,320)]
const ART := [preload("res://assets/art/crayon/chair.png"), preload("res://assets/art/crayon/dispenser.png"), preload("res://assets/art/crayon/dryer.png"), preload("res://assets/art/crayon/barber_bot.png")]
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
	var paper := ColorRect.new()
	paper.color = Color.WHITE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	canvas = Control.new()
	canvas.name = "MapCanvas"
	canvas.size = DESIGN
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.draw.connect(_paint)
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
		button.draw.connect(func():
			if button.has_focus():
				Crayon.line(button, Vector2(30,button.size.y-6),Vector2(button.size.x-30,button.size.y-9),Crayon.GOLD,3.0))
		button.focus_entered.connect(button.queue_redraw)
		button.focus_exited.connect(button.queue_redraw)
		buttons.append(button)
	back = _button("Back", Rect2(1442,35,170,70), 38)
	back.pressed.connect(func(): back_requested.emit())
	opening_button = _button("Story", Rect2(1250,35,170,70), 38)
	opening_button.pressed.connect(func(): opening_requested.emit())
	rooms_button = _button("Rooms", Rect2(1058,35,170,70), 38)
	rooms_button.visible = Progress.campaign_completed()
	rooms_button.pressed.connect(func(): rooms_requested.emit())
	footer = VBoxContainer.new()
	footer.name = "MapFooter"
	footer.position = Vector2(360,735)
	footer.size = Vector2(952,174)
	footer.add_theme_constant_override("separation",12)
	canvas.add_child(footer)
	stage_name = UiTheme.heading("",48)
	stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(stage_name)
	stage_detail = UiTheme.label("",24)
	stage_detail.hide()
	footer.add_child(stage_detail)
	play_button = Button.new()
	play_button.text = "GO"
	play_button.custom_minimum_size = Vector2(200,78)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.add_theme_font_size_override("font_size",46)
	_empty(play_button)
	play_button.draw.connect(func(): Crayon.loop(play_button,Rect2(Vector2(7,7),play_button.size-Vector2(14,14)),Crayon.GOLD,5.0))
	play_button.resized.connect(play_button.queue_redraw)
	play_button.pressed.connect(func(): play_requested.emit())
	UiTheme.wire_button(play_button)
	footer.add_child(play_button)
	shortcuts = UiTheme.label("",20)
	shortcuts.hide()
	footer.add_child(shortcuts)
	toast = UiTheme.label("",28)
	toast.position = Vector2(330,660)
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
	Crayon.letters(canvas,"LET'S GO!",Vector2(72,125),66)
	for i in 3:
		var a: Vector2 = HIT_RECTS[i].get_center()
		var b: Vector2 = HIT_RECTS[i+1].get_center()
		for segment in range(5,16,2):
			var t := float(segment) / 20.0
			Crayon.line(canvas,a.lerp(b,t),a.lerp(b,t+0.045),Color("c9c6be"),2.4)
	for i in 4:
		var rect: Rect2 = HIT_RECTS[i]
		var tint := Color.WHITE if Progress.is_unlocked(i) else Color(1,1,1,0.35)
		Crayon.picture(canvas,ART[i],rect.grow(-40),tint)
		if i == selected: Crayon.loop(canvas,rect.grow(-8),Crayon.GOLD,6.0)
		canvas.draw_string(UiTheme.heading_font(),rect.position+Vector2(20,35),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,38,Crayon.INK)
		if Progress.is_cleared(i): Crayon.check(canvas,rect.end-Vector2(45,30))
		elif not Progress.is_unlocked(i):
			var at := rect.end-Vector2(58,54)
			Crayon.loop(canvas,Rect2(at-Vector2(0,15),Vector2(22,24)),Crayon.INK,2.0)
			canvas.draw_rect(Rect2(at,Vector2(23,24)),Color.WHITE)
			for edge in [Vector4(0,0,23,0),Vector4(23,0,23,24),Vector4(23,24,0,24),Vector4(0,24,0,0)]:
				Crayon.line(canvas,at+Vector2(edge.x,edge.y),at+Vector2(edge.z,edge.w),Crayon.INK,2.0)

func refresh(index: int, names: Array[String]) -> void:
	selected = index
	for i in buttons.size():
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
