extends Control
## One fitted sheet: generated props, a quiet dashed route, and one yellow selection ring.
signal chapter_selected(index: int)
signal play_requested
signal back_requested
signal opening_requested
signal rooms_requested
const DESIGN := Vector2(1672, 941)
const HIT_RECTS := [Rect2(55,350,300,355), Rect2(465,210,310,350), Rect2(840,295,430,445), Rect2(1370,235,250,370)]
const SHEET := preload("res://assets/art/reference/map.webp")
const ICONS := [Rect2(65,415,280,275), Rect2(470,268,295,255), Rect2(850,378,380,242), Rect2(1380,310,230,285)]
var dryer: Node2D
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
	friends = Node2D.new()
	friends.set_script(preload("res://scenes/ui/reference_cutout.gd"))
	friends.texture = SHEET
	friends.source = Rect2(880,622,300,120)
	friends.destination = Rect2(-150,622,300,120)
	friends.reject_yellow = true
	canvas.add_child(friends)
	dryer = Node2D.new()
	dryer.set_script(preload("res://scenes/ui/reference_cutout.gd"))
	dryer.texture = SHEET
	dryer.source = ICONS[2]
	dryer.reject_yellow = true
	dryer.yellow_keep = Rect2(845,410,145,115)
	canvas.add_child(dryer)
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
	footer = VBoxContainer.new()
	footer.name = "MapFooter"
	footer.position = Vector2(0,748)
	footer.size = Vector2(390,174)
	footer.add_theme_constant_override("separation",12)
	canvas.add_child(footer)
	stage_name = UiTheme.heading("",36)
	stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(stage_name)
	stage_detail = UiTheme.label("",24)
	stage_detail.hide()
	footer.add_child(stage_detail)
	play_button = Button.new()
	play_button.text = "GO"
	play_button.custom_minimum_size = Vector2(132,78)
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.add_theme_font_size_override("font_size",46)
	_empty(play_button)
	play_button.draw.connect(func():
		var w := play_button.size.x
		Crayon.line(play_button,Vector2(w*0.5,3),Vector2(w-5,74),Crayon.GOLD,6.0)
		Crayon.line(play_button,Vector2(w-5,74),Vector2(5,74),Crayon.GOLD,6.0)
		Crayon.line(play_button,Vector2(5,74),Vector2(w*0.5,3),Crayon.GOLD,6.0))
	play_button.resized.connect(play_button.queue_redraw)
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
	# Reuse the approved pencil marks as individual atlas regions. Selection and
	# progression remain live: no baked checkmarks, chapter numbers or selected stop.
	canvas.draw_texture_rect_region(SHEET,Rect2(450,0,800,130),Rect2(450,0,800,130))
	canvas.draw_texture_rect_region(SHEET,Rect2(20,20,140,90),Rect2(20,20,140,90))
	for i in 3:
		var a: Vector2 = HIT_RECTS[i].get_center()
		var b: Vector2 = HIT_RECTS[i+1].get_center()
		for segment in range(5,16,2):
			var t := float(segment)/20.0
			var mid := a.lerp(b,t+0.0225)
			var selected_center := Vector2(clampf(HIT_RECTS[selected].get_center().x,235,1437),549)
			if ((mid-selected_center)/Vector2(230,210)).length() < 1.0: continue
			Crayon.line(canvas,a.lerp(b,t),a.lerp(b,t+0.045),Color("aaa193"),5.0)
	for i in 4:
		var rect: Rect2 = HIT_RECTS[i]
		var destination: Rect2 = ICONS[i]
		if i == selected:
			var f := minf(330.0/destination.size.x,240.0/destination.size.y)
			var fit: Vector2 = destination.size*f
			destination = Rect2(Vector2(clampf(rect.get_center().x,235,1437)-fit.x*0.5,370),fit)
		if i == 3 and Progress.is_unlocked(i):
			canvas.draw_texture_rect_region(preload("res://assets/art/reference/level.webp"),destination,Rect2(1480,507,153,190))
		elif i == 1:
			# Exclude the old printed number/check above the scissors.
			_piece(i,destination,PackedVector2Array([Vector2(470,300),Vector2(670,300),Vector2(670,268),Vector2(765,268),Vector2(765,523),Vector2(470,523)]))
		elif i == 2:
			dryer.destination = destination
			dryer.queue_redraw()
		else:
			canvas.draw_texture_rect_region(SHEET,destination,ICONS[i])
		var number_at := rect.position+Vector2(75,48)
		if i == selected: number_at = Vector2(clampf(rect.get_center().x,235,1437)-40,325)
		Crayon.letters(canvas,str(i+1),number_at,76,Color("854719"))
		if buttons[i].has_focus(): Crayon.line(canvas,number_at+Vector2(-3,12),number_at+Vector2(45,10),Color("9a32bd"),2.5)
		if Progress.is_cleared(i): Crayon.check(canvas,number_at+Vector2(71,-26))
		if Progress.is_unlocked(i) and Progress.clips_total(i) > 0: _clip_count(i, number_at+Vector2(120,-30))
		elif not Progress.is_unlocked(i) and i != 3:
			Crayon.letters(canvas,"?",rect.position+Vector2(155,48),48,Color("999188"))
	var center: float = clampf(HIT_RECTS[selected].get_center().x,235,1437)
	Crayon.loop(canvas,Rect2(center-220,350,440,398),Crayon.GOLD,5.0)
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
	Crayon.letters(canvas, "%d/%d" % [found, total], at + Vector2(40, 14), 38, Color("854719") if found == total else Crayon.INK)

func _piece(index: int, destination: Rect2, source_points: PackedVector2Array) -> void:
	var positions := PackedVector2Array()
	var uvs := PackedVector2Array()
	for point in source_points:
		positions.append(destination.position+(point-ICONS[index].position)*destination.size/ICONS[index].size)
		uvs.append(point/SHEET.get_size())
	canvas.draw_polygon(positions,PackedColorArray([Color.WHITE]),uvs,SHEET)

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
