class_name LevelMenu
extends CanvasLayer
## In-level overlay: the death popup and the pause menu. A title
## and a few words on a sheet of paper; the map leads on to the main page.
## Runs while the tree is paused. Arrow keys / Enter (or the mouse) pick a button;
## R restarts the room straight from the death popup or the pause menu.

signal chosen(action: String)  # "restart", "map", "resume"

var _dim: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer
var _can_resume := false
var _can_restart := false
var _guide: Control
const Guide := preload("res://scenes/ui/controls_guide.gd")


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = UiTheme.DIM
	root.add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(440, 0)
	_panel.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CREAM, UiTheme.INK, 4.0, 34.0))
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	_guide = Guide.new()
	root.add_child(_guide)
	_guide.hide()
	_guide.closed.connect(func():
		_panel.show()
		for button in _box.get_children():
			if button is Button and button.text == "How to play":
				UiTheme.focus_if_visible.call_deferred(button)
	)
	hide()


func is_open() -> bool:
	return visible


## Death popup: someone ran out of hair.
func show_death() -> void:
	_can_resume = false
	_can_restart = true
	_open("Bad haircut!", [["Restart", "restart"], ["Map", "map"]])


func show_pause() -> void:
	_can_resume = true
	_can_restart = true
	_open("Paused", [["Resume", "resume"], ["Restart", "restart"], ["How to play", "help"], ["Map", "map"]])


func close() -> void:
	_guide.hide()
	hide()


## Presses the button with this label (used by tests and by gamepads later).
func press(label: String) -> void:
	for b in _box.get_children():
		if b is Button and b.text == label:
			b.pressed.emit()
			return
	push_error("LevelMenu has no button '%s'" % label)


func button_labels() -> Array[String]:
	var out: Array[String] = []
	for b in _box.get_children():
		if b is Button:
			out.append(b.text)
	return out


func _open(title: String, buttons: Array) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_guide.hide()
	_panel.show()
	var t := UiTheme.heading(title, 64, UiTheme.PINK.darkened(0.18))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	var focus_buttons: Array[Button] = []
	for entry in buttons:
		var button := UiTheme.word(entry[0], 42)
		button.custom_minimum_size = Vector2(0, 72)
		button.pressed.connect(_on_pressed.bind(entry[1]))
		_box.add_child(button)
		focus_buttons.append(button)
	show()
	UiTheme.focus_loop(focus_buttons)
	UiTheme.focus_if_visible.call_deferred(focus_buttons[0])


func _on_pressed(action: String) -> void:
	if action == "help":
		_panel.hide()
		var level := get_parent() as Level
		if level: _guide.pair = [level.players[0].hair, level.players[1].hair]
		_guide.open()
		return
	hide()
	chosen.emit(action)


## The yellow loop follows the mouse, or the focus once keys are used.
func _input(event: InputEvent) -> void:
	UiTheme.note_input(event)
	if not visible: return
	for b in _box.get_children():
		if b is Button: b.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _guide.visible:
		return
	if _can_resume and event.is_action_pressed("show_help"):
		get_viewport().set_input_as_handled()
		_on_pressed("help")
		return
	if _can_restart and event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		_on_pressed("restart")
	elif _can_resume and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_on_pressed("resume")
