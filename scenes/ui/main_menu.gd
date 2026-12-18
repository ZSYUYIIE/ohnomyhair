class_name MainMenu
extends Control
## The painted main page: New Game / Continue / About are part of the picture, with a hit
## area over each word. The escape route lives in a separate chapter sheet. Continue lists up to three save slots.
## Overlays opened from the title (slots, confirms) form a screen stack: only the top
## one takes input and focus, Esc pops it, and focus returns to whatever opened it.
const Guide := preload("res://scenes/ui/controls_guide.gd")
const Opening := preload("res://scenes/ui/opening_cutscene.gd")
const Ending := preload("res://scenes/ui/ending_cutscene.gd")
const Cover := preload("res://scenes/ui/crayon_cover.gd")
const COVER_SIZE := Vector2(1672, 941)
## Hit areas over the painted words, in cover pixels.
const START_RECT := Rect2(70, 404, 444, 96)
const CONTINUE_RECT := Rect2(82, 530, 420, 92)
const ABOUT_RECT := Rect2(168, 650, 250, 92)
const QUIT_RECT := Rect2(1554, 14, 100, 98)
## The yellow loop: painted around NEW GAME, refitted around whichever word is pointed at.
const LOOP := preload("res://assets/art/ui/title/main_menu_loop.png")
const LOOP_RECT := Rect2(30, 386, 528, 130)
const SalonMap := preload("res://scenes/ui/salon_map.gd")
var _play_buttons: Array[Button] = []
var _menu_buttons: Array[Button] = []
var _controls: Control
var _controls_button: Button
var _start_button: Button
var _continue_button: Button
var _cover: Control
var _page: Cover
## Screen stack for title overlays: {"node", "close", "return"} - top is the last one.
var _stack: Array[Dictionary] = []
var _slot_buttons: Array[Button] = []
var _delete_buttons: Array[Button] = []
var _opening_button: Button
var _chapters_button: Button
var _quit_confirm: Control
var _quit_stay: Button
var _quit_return: Button
var _chapters: Control
var _chapter_back: Button
var _help_from_chapters := false
var _selected_chapter := 0
var _map_title: Label
var _map_view: Control
var _collection: Control
var _collection_buttons: Array[Button] = []
var _collection_return: Control
var _collection_kind := ""

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.WHITE)
	Progress.select_default_slot()
	get_tree().paused = false
	Engine.time_scale = 1.0
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	Sound.music("menu")
	_page = Cover.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	var cover := Control.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	_cover = cover
	_start_button = _cover_button(START_RECT, "NewGame", _new_game, LOOP_RECT)
	_continue_button = _cover_button(CONTINUE_RECT, "Continue", _open_slots, Rect2(42, 512, 504, 128))
	_controls_button = _cover_button(ABOUT_RECT, "About", _toggle_controls, Rect2(126, 634, 334, 122))
	_chapters_button = _continue_button
	_refresh_continue()
	# A browser tab can't be quit from inside the page, so only desktop builds offer it.
	_page.can_quit = not OS.has_feature("web")
	if _page.can_quit:
		_cover_button(QUIT_RECT, "Quit", _ask_quit, QUIT_RECT.grow(5.0))
	resized.connect(_place_cover_buttons)
	_place_cover_buttons()
	_build_chapters()
	_controls = Guide.new()
	add_child(_controls)
	_controls.closed.connect(_guide_closed)
	_controls.hide()
	if not OS.has_feature("web"):
		_build_quit_confirm()
	_loop_title_focus()
	_focus_latest()

## Keyboard order on the title; a disabled Continue (no saves yet) is skipped.
func _loop_title_focus() -> void:
	var enabled: Array[Button] = []
	for b in _menu_buttons:
		if not b.disabled: enabled.append(b)
	UiTheme.focus_loop(enabled)

func _refresh_continue() -> void:
	_continue_button.disabled = not Progress.has_any_slot()
	_continue_button.focus_mode = Control.FOCUS_NONE if _continue_button.disabled else Control.FOCUS_ALL
	_continue_button.mouse_default_cursor_shape = Control.CURSOR_ARROW if _continue_button.disabled else Control.CURSOR_POINTING_HAND
	_page.can_continue = not _continue_button.disabled

## An invisible button over a word of the painting. `loop` is where the yellow loop goes
## (cover pixels) while the word is pointed at.
func _cover_button(rect: Rect2, id: String, action: Callable, loop: Rect2) -> Button:
	var b := Button.new()
	b.name = id
	b.flat = true
	b.set_meta("cover_rect", rect)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(_paint_loop.bind(b, loop))
	for changed: Signal in [b.focus_entered, b.focus_exited, b.mouse_entered, b.mouse_exited]:
		changed.connect(b.queue_redraw)
	UiTheme.wire_button(b)
	b.pressed.connect(action)
	_cover.add_child(b)
	_menu_buttons.append(b)
	return b

func _paint_loop(b: Button, loop: Rect2) -> void:
	if not UiTheme.pointed_at(b): return
	var rect: Rect2 = b.get_meta("cover_rect")
	var k := b.size.x / rect.size.x  # cover pixels -> screen pixels
	var at := Rect2((loop.position - rect.position) * k, loop.size * k)
	if loop.size.aspect() < 1.5:
		Crayon.loop(b, at, Crayon.GOLD, 7.0 * k)  # the painted loop can't be squeezed round
	else:
		b.draw_texture_rect(LOOP, at, false)

## The loop follows the mouse; keyboard focus only shows it once keys are being used.
## The words of whichever confirm is open: they show their loop on hover or with the keys.
func _confirm_words() -> Array:
	var words := []
	for holder in [_quit_confirm] + _stack.map(func(s): return s.node):
		if is_instance_valid(holder) and holder.visible: words.append_array(holder.find_children("*", "Button", true, false))
	return words

func _input(event: InputEvent) -> void:
	if UiTheme.note_input(event):
		for b in _menu_buttons: b.queue_redraw()
		for b in _confirm_words(): b.queue_redraw()
		_map_view.show_pointed()
		for b in [_opening_button, _chapter_back, _map_view.rooms_button]: b.queue_redraw()

## Keep the hit areas glued to the painted words however the page is fitted.
func _place_cover_buttons() -> void:
	var s := minf(size.x / COVER_SIZE.x, size.y / COVER_SIZE.y)
	var offset := (size - COVER_SIZE * s) / 2.0
	for b in _menu_buttons:
		var rect: Rect2 = b.get_meta("cover_rect")
		b.position = offset + rect.position * s
		b.size = rect.size * s

func _build_quit_confirm() -> void:
	_quit_confirm = ColorRect.new()
	_quit_confirm.color = UiTheme.DIM
	_quit_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_quit_confirm)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quit_confirm.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CREAM, UiTheme.INK, 4.0, 26.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	var title := UiTheme.heading("Leave the salon?", 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	# Words on the paper, like the pause menu's: a yellow loop marks the one pointed at.
	_quit_stay = UiTheme.word("Stay", 40)
	_quit_stay.custom_minimum_size = Vector2(190, 72)
	_quit_stay.pressed.connect(_close_quit_confirm)
	row.add_child(_quit_stay)
	var leave := UiTheme.word("Quit", 40)
	leave.custom_minimum_size = Vector2(190, 72)
	leave.pressed.connect(func(): get_tree().quit())
	row.add_child(leave)
	var pair: Array[Button] = [_quit_stay, leave]
	UiTheme.focus_loop(pair)
	_quit_confirm.hide()

func _ask_quit() -> void:
	if _quit_confirm == null or _controls.visible or _chapters.visible or not _stack.is_empty(): return
	_quit_return = get_viewport().gui_get_focus_owner() as Button
	for b in _menu_buttons: b.focus_mode = Control.FOCUS_NONE
	_quit_confirm.show()
	UiTheme.focus_if_visible.call_deferred(_quit_stay)

func _close_quit_confirm() -> void:
	_quit_confirm.hide()
	for b in _menu_buttons: b.focus_mode = Control.FOCUS_ALL
	UiTheme.focus_if_visible.call_deferred(_quit_return if _quit_return in _menu_buttons else _start_button)

func _build_chapters() -> void:
	_map_view = SalonMap.new()
	_chapters = _map_view
	add_child(_chapters)
	_play_buttons = _map_view.buttons
	_chapter_back = _map_view.back
	_opening_button = _map_view.opening_button
	_map_title = _map_view.stage_name
	_map_view.chapter_pointed.connect(_select_chapter)
	_map_view.play_requested.connect(play)
	_map_view.back_requested.connect(_close_chapters)
	_map_view.opening_requested.connect(_open_story)
	_map_view.rooms_requested.connect(_open_room_chapters)
	_select_chapter(_latest_unlocked())
	_chapters.hide()

func _chapter_name(index: int) -> String:
	return "???" if index == 3 and (not Progress.is_unlocked(index) or not Progress.is_cleared(index)) else Progress.LEVELS[index].title

func _select_chapter(index: int) -> void:
	if not Progress.is_unlocked(index): return
	_selected_chapter = index
	var names: Array[String] = []
	for i in Progress.LEVELS.size(): names.append(_chapter_name(i))
	_map_view.refresh(index, names)

func _latest_unlocked() -> int:
	for i in range(Progress.LEVELS.size() - 1, -1, -1):
		if Progress.is_unlocked(i): return i
	return 0

## Title focus lands on Continue when there's a save to continue, else New Game.
func _focus_latest() -> void:
	var title_focus := _start_button if _continue_button.disabled else _continue_button
	UiTheme.focus_if_visible.call_deferred(_play_buttons[_latest_unlocked()] if _chapters.visible else title_focus)

func _open_chapters(selected: int = -1) -> void:
	if _controls.visible: return
	# Closing the map gives focus back to the title button that led here.
	var opener := get_viewport().gui_get_focus_owner()
	if opener in _menu_buttons: _chapters_button = opener
	for b in _menu_buttons: b.focus_mode = Control.FOCUS_NONE
	_map_view.rooms_button.visible = Progress.campaign_completed()
	_select_chapter(selected if Progress.is_unlocked(selected) else _latest_unlocked())
	if not _chapters.visible: _map_view.stand_at(_selected_chapter)
	_chapters.show()
	var enabled: Array[Button] = []
	for b in _play_buttons:
		if not b.disabled: enabled.append(b)
	enabled.append_array([_opening_button, _chapter_back])
	if _map_view.rooms_button.visible: enabled.append(_map_view.rooms_button)
	for b in enabled: b.focus_mode = Control.FOCUS_ALL
	UiTheme.focus_loop(enabled)
	for i in _play_buttons.size():
		var b := _play_buttons[i]
		if b.disabled: continue
		for side in [["left", i - 1], ["right", i + 1]]:
			var at: int = side[1]
			if at >= 0 and at < _play_buttons.size() and not _play_buttons[at].disabled:
				b.set("focus_neighbor_" + side[0], _play_buttons[at].get_path())
		b.focus_neighbor_bottom = _opening_button.get_path()
		b.focus_neighbor_top = _chapter_back.get_path()
	UiTheme.focus_if_visible.call_deferred(_play_buttons[_selected_chapter])

func _close_chapters() -> void:
	_map_view.stop_run()
	_chapters.hide()
	for b in _menu_buttons: b.focus_mode = Control.FOCUS_ALL
	_refresh_continue()
	_loop_title_focus()
	UiTheme.focus_if_visible.call_deferred(_chapters_button if not _chapters_button.disabled else _start_button)

## Enters the active save: the opening on its first visit, then the salon map.
func _enter_game() -> void:
	if _controls.visible or _chapters.visible: return
	if Progress.has_seen_opening():
		_open_chapters()
		return
	Progress.mark_opening_seen()
	var opening := Opening.new()
	opening.return_to_chapters = true
	get_tree().root.add_child(opening)
	get_tree().current_scene = opening
	queue_free()

func play(index: int) -> void:
	if index >= 0 and index < Progress.LEVELS.size() and Progress.is_unlocked(index) and not _controls.visible:
		get_tree().change_scene_to_file(Progress.LEVELS[index].path)

# --- New Game / Continue ------------------------------------------------------

## New Game takes an empty slot; with all three full it offers to replace the one
## played least recently (LRU), naming it and its date, before anything is erased.
func _new_game() -> void:
	if _controls.visible or _chapters.visible or not _stack.is_empty(): return
	var slot := Progress.slot_for_new_game()
	if not Progress.slot_exists(slot):
		_begin_new_game(slot)
		return
	var info := Progress.slot_info(slot)
	_confirm("All three saves are in use",
		"Start over in the one played longest ago?\n%s  ·  %s" % [Progress.describe_checkpoint(info), Progress.format_day(info.last_played)],
		"Start over", _begin_new_game.bind(slot))

func _begin_new_game(slot: int) -> void:
	_close_all_screens()
	Progress.start_new_game(slot)
	_refresh_continue()
	_select_chapter(0)
	_enter_game()

## Continue: three cards side by side - a picture of the chapter, where, and when.
func _open_slots() -> void:
	if _continue_button.disabled or _controls.visible or _chapters.visible or not _stack.is_empty(): return
	var box := _push_screen("Continue", "", _pop_screen)
	box.add_theme_constant_override("separation", 22)
	_slot_buttons.clear()
	_delete_buttons.clear()
	var order: Array[Button] = []
	var recent := Progress.most_recent_slot()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	for i in Progress.SLOT_COUNT:
		var card := _slot_card(i, Progress.slot_info(i), i == recent)
		row.add_child(card)
		var delete := _slot_delete(i, card.disabled)
		card.add_child(delete)
		if not card.disabled: order.append_array([card, delete])
	var back := _screen_button(box, "Back", _pop_screen)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 220
	order.append(back)
	UiTheme.focus_loop(order)
	UiTheme.focus_if_visible.call_deferred(_slot_buttons[recent] if recent >= 0 else back)

func _slot_card(slot: int, info: Dictionary, latest: bool) -> Button:
	var b := Button.new()
	b.name = "Slot%d" % (slot + 1)
	b.custom_minimum_size = Vector2(280, 320)
	b.disabled = info.is_empty()
	UiTheme.wire_button(b, 1.02)
	_slot_buttons.append(b)
	if info.is_empty():
		b.text = "empty"
		b.add_theme_stylebox_override("disabled", UiTheme.paper(Color.WHITE, Color("be928f"), 3.0, 10.0))
		b.add_theme_color_override("font_disabled_color", Color("be928f"))
		b.add_theme_font_size_override("font_size", 32)
		return b
	b.pressed.connect(_resume_slot.bind(slot))
	# The save played last sits on a sunnier piece of paper.
	if latest: b.add_theme_stylebox_override("normal", UiTheme.paper(Color("fff2bd"), UiTheme.INK, 3.0, 10.0, 4.0))
	var inside := VBoxContainer.new()
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 4)
	b.add_child(inside)
	var picture := TextureRect.new()
	picture.texture = SalonMap.PICTURES[clampi(int(info.chapter), 0, SalonMap.PICTURES.size() - 1)]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(picture)
	for line: Label in [UiTheme.heading(Progress.describe_checkpoint(info), 27), UiTheme.label(Progress.format_day(info.last_played), 22, UiTheme.MUTED)]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(line)
	return b

## A small crayon cross in the card's corner; it still asks before anything is erased.
func _slot_delete(slot: int, empty: bool) -> Button:
	var b := Button.new()
	b.name = "DeleteSlot%d" % (slot + 1)
	b.tooltip_text = "Delete this save"
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -50
	b.offset_top = 8
	b.offset_right = -8
	b.offset_bottom = 50
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		var hot := b.is_hovered() or b.has_focus()
		var ink := Color("d6221e") if hot else Color("be928f")
		Crayon.line(b, Vector2(12, 11), Vector2(31, 31), ink, 5.0)
		Crayon.line(b, Vector2(31, 12), Vector2(11, 30), ink, 5.0)
		if b.has_focus(): Crayon.loop(b, Rect2(0, 0, 42, 42), Crayon.GOLD, 4.0))
	for changed: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		changed.connect(b.queue_redraw)
	b.disabled = empty
	b.visible = not empty
	b.pressed.connect(_ask_delete_slot.bind(slot))
	UiTheme.wire_button(b, 1.1)
	_delete_buttons.append(b)
	return b

func _ask_delete_slot(slot: int) -> void:
	var info := Progress.slot_info(slot)
	if info.is_empty(): return
	_confirm("Delete this save?", "%s  ·  %s\nThis can't be undone." % [Progress.describe_checkpoint(info), Progress.format_day(info.last_played)],
		"Delete", func():
			Progress.delete_slot(slot)
			_close_all_screens()
			_refresh_continue()
			_loop_title_focus()
			if Progress.has_any_slot(): _open_slots()
			else: UiTheme.focus_if_visible.call_deferred(_start_button))

## Resumes at the slot's room checkpoint; a finished campaign opens the map instead.
func _resume_slot(slot: int) -> void:
	Progress.use_slot(slot)
	var cp := Progress.checkpoint()
	var chapter := int(cp.chapter)
	_close_all_screens()
	_refresh_continue()
	if chapter >= 0 and chapter < Progress.LEVELS.size() and Progress.is_unlocked(chapter):
		_start_level(chapter, int(cp.room))
	else:
		_open_chapters(_latest_unlocked())

func _start_level(chapter: int, room: int) -> void:
	var level: Level = load(Progress.LEVELS[chapter].path).instantiate()
	level.start_room = clampi(room, 0, level.get_node("Rooms").get_child_count() - 1)
	var tree := get_tree()
	tree.root.add_child(level)
	tree.current_scene = level
	queue_free()

## A yes/no paper on top of the stack, focused on the safe choice.
func _confirm(title: String, body: String, yes_text: String, yes: Callable) -> void:
	var box := _push_screen(title, body, _pop_screen)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var keep := UiTheme.word("Keep it", 38)
	keep.name = "Keep"
	keep.custom_minimum_size = Vector2(230, 72)
	keep.pressed.connect(_pop_screen)
	row.add_child(keep)
	var go := UiTheme.word(yes_text, 38)
	go.name = "Confirm"
	go.custom_minimum_size = Vector2(230, 72)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		go.add_theme_color_override(state, UiTheme.PINK.darkened(0.25))
	go.pressed.connect(yes)
	row.add_child(go)
	var pair: Array[Button] = [keep, go]
	UiTheme.focus_loop(pair)
	UiTheme.focus_if_visible.call_deferred(keep)

## Pushes a dimmed paper screen; everything below stops taking focus and clicks.
func _push_screen(title: String, subtitle: String, close: Callable) -> VBoxContainer:
	# Remember the opener before the screens below stop taking focus (that clears it).
	var opener := get_viewport().gui_get_focus_owner()
	var below: Control = _stack.back().node if not _stack.is_empty() else null
	if below: below.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	else:
		_cover.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		_chapters.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	var screen := ColorRect.new()
	screen.name = "Screen%d" % _stack.size()
	screen.color = UiTheme.DIM
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 640
	panel.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CREAM, UiTheme.INK, 4.0, 26.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var top := UiTheme.heading(title, 44)
	box.add_child(top)
	if subtitle.is_empty():
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		var detail := UiTheme.label(subtitle, 24)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.custom_minimum_size.x = 600
		box.add_child(detail)
	_stack.append({"node": screen, "close": close, "return": opener})
	return box

func _screen_button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := _button(text, action)
	b.custom_minimum_size.y = 56
	box.add_child(b)
	return b

func _pop_screen() -> void:
	if _stack.is_empty(): return
	var top: Dictionary = _stack.pop_back()
	top.node.queue_free()
	if not _stack.is_empty():
		_stack.back().node.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	else:
		_cover.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		_chapters.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	var back = top.get("return")
	if is_instance_valid(back) and back is Button:
		UiTheme.focus_if_visible.call_deferred(back)
	elif _stack.is_empty():
		_focus_latest()

func _close_all_screens() -> void:
	while not _stack.is_empty():
		_pop_screen()

## Story and postgame room collections share a modal with a contained focus loop.
func _open_collection(title: String, subtitle: String, kind: String) -> VBoxContainer:
	_map_view.stop_run()
	_collection_return = get_viewport().gui_get_focus_owner()
	_collection_kind = kind
	for b in _menu_buttons + _play_buttons + [_opening_button, _chapter_back, _map_view.rooms_button]:
		b.focus_mode = Control.FOCUS_NONE
	_collection_buttons.clear()
	_collection = ColorRect.new()
	_collection.color = UiTheme.DIM
	_collection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_collection)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_collection.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 580
	panel.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CREAM, UiTheme.INK, 4.0, 26.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var heading := UiTheme.heading(title, 38)
	box.add_child(heading)
	var detail := UiTheme.label(subtitle, 19)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x = 520
	box.add_child(detail)
	return box

func _collection_button(box: VBoxContainer, text: String, action: Callable, locked := false) -> void:
	var b := _button(text, action)
	b.custom_minimum_size.y = 52
	b.disabled = locked
	box.add_child(b)
	_collection_buttons.append(b)

func _finish_collection(box: VBoxContainer) -> void:
	_collection_button(box, "‹  Back", _close_collection)
	var enabled: Array[Button] = []
	for b in _collection_buttons:
		if not b.disabled: enabled.append(b)
	UiTheme.focus_loop(enabled)
	UiTheme.focus_if_visible.call_deferred(enabled[0])

func _open_story() -> void:
	if _controls.visible or is_instance_valid(_collection): return
	var box := _open_collection("Story", "Replay the story whenever you like.", "story")
	_collection_button(box, "Opening  ·  1 min", _replay_story.bind(false))
	_collection_button(box, "Ending  ·  35 sec" if Progress.campaign_completed() else "Ending  ·  Complete all chapters to unlock", _replay_story.bind(true), not Progress.campaign_completed())
	_finish_collection(box)

func _replay_story(ending: bool) -> void:
	if ending and not Progress.campaign_completed(): return
	if ending: Progress.mark_ending_seen()
	# Keep the map, destination and records in place beneath the replay.
	var cg: Control = Ending.new() if ending else load("res://scenes/ui/storyboard_cutscene.gd").new()
	if not ending: cg.shots = Opening.SHOTS
	add_child(cg)
	_collection.hide()
	_collection.set_meta("cg", cg)
	cg.finished.connect(func():
		cg.queue_free()
		_collection.show()
		UiTheme.focus_if_visible.call_deferred(_collection_buttons[1 if ending else 0]))

## Rooms on the map: first which chapter, then which room.
func _open_room_chapters() -> void:
	if not Progress.campaign_completed() or _controls.visible or is_instance_valid(_collection): return
	var box := _open_collection("Rooms", "Which chapter?", "room_chapters")
	for i in Progress.LEVELS.size():
		_collection_button(box, Progress.LEVELS[i].title, func():
			var opener := _collection_return
			_collection.queue_free()
			_collection = null
			_select_chapter(i)
			_open_rooms()
			_collection_return = opener)
	_finish_collection(box)

func _open_rooms() -> void:
	if not Progress.campaign_completed() or _controls.visible or is_instance_valid(_collection): return
	var chapter: Node = load(Progress.LEVELS[_selected_chapter].path).instantiate()
	var box := _open_collection(Progress.LEVELS[_selected_chapter].title, "Choose a room. Replays keep chapter records unchanged.", "rooms")
	var i := 0
	for room in chapter.get_node("Rooms").get_children():
		_collection_button(box, room.title, _play_room.bind(_selected_chapter, i))
		i += 1
	chapter.free()
	_finish_collection(box)

func _play_room(chapter_index: int, room_index: int) -> void:
	if not Progress.campaign_completed() or chapter_index < 0 or chapter_index >= Progress.LEVELS.size(): return
	var level: Level = load(Progress.LEVELS[chapter_index].path).instantiate()
	if room_index < 0 or room_index >= level.get_node("Rooms").get_child_count():
		level.free()
		return
	level.start_room = room_index
	level.room_replay = true
	var tree := get_tree()
	tree.root.add_child(level)
	tree.current_scene = level
	queue_free()

func _close_collection() -> void:
	_collection.queue_free()
	_collection = null
	if _chapters.visible:
		var selected := _selected_chapter
		_open_chapters(selected)
	else:
		for b in _menu_buttons: b.focus_mode = Control.FOCUS_ALL
	UiTheme.focus_if_visible.call_deferred(_collection_return if is_instance_valid(_collection_return) else _start_button)

func _toggle_controls(tab: int = 0) -> void:
	if not _stack.is_empty(): return
	if _controls.visible:
		_controls.dismiss()
		return
	_map_view.stop_run()
	_help_from_chapters = _chapters.visible
	for b in _menu_buttons + _play_buttons + [_opening_button, _chapter_back, _map_view.rooms_button]: b.focus_mode = Control.FOCUS_NONE
	_controls.open(tab)

func _guide_closed() -> void:
	for b in _menu_buttons + _play_buttons + [_opening_button, _chapter_back]: b.focus_mode = Control.FOCUS_ALL
	if _help_from_chapters:
		_open_chapters(_selected_chapter)
	else:
		UiTheme.focus_if_visible.call_deferred(_controls_button)

func _unhandled_input(event: InputEvent) -> void:
	if _controls.visible: return
	if not _stack.is_empty():
		# Only the top screen listens; Esc closes it.
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_stack.back().close.call()
		return
	if is_instance_valid(_collection):
		if event.is_action_pressed("ui_cancel"):
			_close_collection()
			get_viewport().set_input_as_handled()
		return
	if _quit_confirm and _quit_confirm.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_quit_confirm()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("show_help"):
		_toggle_controls()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu_opening"):
		get_viewport().set_input_as_handled()
		_open_story()
		return
	if _chapters.visible:
		if event.is_action_pressed("menu_play"):
			get_viewport().set_input_as_handled()
			_map_view.travel(_selected_chapter)
			return
		for i in _play_buttons.size():
			if event.is_action_pressed("chapter_%d" % [i + 1]):
				if not _play_buttons[i].disabled:
					_select_chapter(i)
					_play_buttons[i].grab_focus()
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		if _chapters.visible:
			_close_chapters()
		elif _quit_confirm:
			_ask_quit()
		else:
			return
		get_viewport().set_input_as_handled()

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 44
	UiTheme.wire_button(b)
	b.pressed.connect(action)
	return b
