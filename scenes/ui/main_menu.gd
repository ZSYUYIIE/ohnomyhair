class_name MainMenu
extends Control
## Illustrated salon cover with New Game / Continue / About drawn in crayon; the escape
## route lives in a separate chapter sheet. Continue lists up to three save slots.
## Overlays opened from the title (slots, confirms) form a screen stack: only the top
## one takes input and focus, Esc pops it, and focus returns to whatever opened it.
const Guide := preload("res://scenes/ui/controls_guide.gd")
const Opening := preload("res://scenes/ui/opening_cutscene.gd")
const Ending := preload("res://scenes/ui/ending_cutscene.gd")
const Cover := preload("res://scenes/ui/crayon_cover.gd")
const COVER_SIZE := Vector2(1672, 941)
## Crayon buttons on the cover, in cover pixels. The painted PLAY pill and "about" are
## papered over (Cover.BLANK) and these are drawn in their place.
const START_RECT := Rect2(40, 556, 520, 150)
const CONTINUE_RECT := Rect2(70, 718, 460, 104)
const ABOUT_RECT := Rect2(110, 834, 380, 86)
const SalonMap := preload("res://scenes/ui/salon_map.gd")
var _play_buttons: Array[Button] = []
var _menu_buttons: Array[Button] = []
var _controls: Control
var _controls_button: Button
var _start_button: Button
var _continue_button: Button
var _cover: Control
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
var _map_play: Button
var _map_title: Label
var _map_detail: Label
var _map_view: Control
var _chapter_footer: VBoxContainer
var _chapter_shortcuts: Label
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
	var art := Cover.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	var cover := Control.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	_cover = cover
	_start_button = _cover_button(START_RECT, "NEW GAME", 82, _new_game, true)
	_start_button.tooltip_text = "New Game"
	cover.add_child(_start_button)
	_menu_buttons.append(_start_button)
	_continue_button = _cover_button(CONTINUE_RECT, "CONTINUE", 66, _open_slots)
	_continue_button.tooltip_text = "Continue a saved game"
	cover.add_child(_continue_button)
	_menu_buttons.append(_continue_button)
	_chapters_button = _continue_button
	_controls_button = _cover_button(ABOUT_RECT, "ABOUT", 56, _toggle_controls)
	_controls_button.tooltip_text = "About & how to play"
	cover.add_child(_controls_button)
	_menu_buttons.append(_controls_button)
	_refresh_continue()
	resized.connect(_place_cover_buttons)
	_place_cover_buttons()
	# A browser tab can't be quit from inside the page, so only desktop builds offer it.
	if not OS.has_feature("web"):
		var quit_button := _quit_button()
		cover.add_child(quit_button)
		_menu_buttons.append(quit_button)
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
	_continue_button.tooltip_text = "No saved games yet" if _continue_button.disabled else "Continue a saved game"
	_continue_button.queue_redraw()

## A crayon-lettered title button. Hover/focus: a gold ring and little snipping
## scissors pointing at the word. The main one (New Game) always wears its yellow loop.
func _cover_button(rect: Rect2, label: String, font_size: int, action: Callable, main := false) -> Button:
	var b := Button.new()
	b.name = label.capitalize().replace(" ", "")
	b.flat = true
	b.set_meta("cover_rect", rect)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func(): _paint_cover_button(b, label, font_size, main))
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	UiTheme.wire_button(b, 1.06)
	b.pressed.connect(action)
	return b

func _paint_cover_button(b: Button, label: String, font_size: int, main: bool) -> void:
	var rect: Rect2 = b.get_meta("cover_rect")
	var k := b.size.x / rect.size.x  # cover pixels -> screen pixels
	var hot := (b.has_focus() or b.is_hovered()) and not b.disabled
	var ring := Rect2(Vector2(8, 8) * k, b.size - Vector2(16, 16) * k)
	if main:
		Crayon.loop(b, ring, Crayon.GOLD, 7.0 * k)
	if hot:
		Crayon.loop(b, ring.grow(-7.0 * k) if main else ring, Color("f39c1e") if main else Crayon.GOLD, 5.0 * k)
	var size := int(font_size * k)
	var font := UiTheme.heading_font()
	var width := 0.0
	for i in label.length():
		width += font.get_string_size(label.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2((b.size.x - width) * 0.5 + (14.0 * k if main else 0.0), b.size.y * 0.5 + size * 0.34)
	Crayon.letters(b, label, at, size, Color("b5aea4") if b.disabled else Crayon.INK)
	if main or hot:
		# Scissors snip toward the word: the cover's play arrow, in crayon.
		var snip := 0.12 + (0.22 * absf(sin(Time.get_ticks_msec() / 90.0)) if hot else 0.1)
		Crayon.scissors(b, Vector2(at.x - 48.0 * k, b.size.y * 0.5), 64.0 * k, snip)

## The scissors beside a hovered / focused title button keep snipping.
func _process(_delta: float) -> void:
	for b in [_start_button, _continue_button, _controls_button]:
		if b.has_focus() or b.is_hovered(): b.queue_redraw()

## Keep the cut-outs glued to the painted pills however the cover is cropped.
func _place_cover_buttons() -> void:
	var image := COVER_SIZE
	var s := minf(size.x / image.x, size.y / image.y)
	var offset := (size - image * s) / 2.0
	for b in [_start_button, _continue_button, _controls_button]:
		var rect: Rect2 = b.get_meta("cover_rect")
		b.position = offset + rect.position * s
		b.size = rect.size * s

func _quit_button() -> Button:
	var b := _button("", _ask_quit)
	b.name = "Quit"
	b.tooltip_text = "Quit"
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -82
	b.offset_right = -28
	b.offset_top = 24
	b.offset_bottom = 78
	var skins := {"normal": UiTheme.button_skin(UiTheme.CREAM), "hover": UiTheme.button_skin(Color("fff0af"), true), "pressed": UiTheme.button_skin(Color("edc95d"), false, true)}
	for state in skins:
		skins[state].set_corner_radius_all(27)
		b.add_theme_stylebox_override(state, skins[state])
	var icon := Control.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func():
		var c := icon.size / 2.0 - Vector2(0, 2)
		icon.draw_arc(c, 11.0, deg_to_rad(-55), deg_to_rad(235), 24, UiTheme.INK, 3.5, true)
		icon.draw_line(c - Vector2(0, 15), c - Vector2(0, 3), UiTheme.INK, 3.5, true))
	b.add_child(icon)
	return b

func _build_quit_confirm() -> void:
	_quit_confirm = ColorRect.new()
	_quit_confirm.color = Color(0.12, 0.07, 0.21, 0.62)
	_quit_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_quit_confirm)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_quit_confirm.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.card(UiTheme.CREAM, UiTheme.INK, 3, 22, 28))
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
	_quit_stay = _button("Stay", _close_quit_confirm)
	_quit_stay.custom_minimum_size = Vector2(150, 56)
	UiTheme.primary(_quit_stay)
	row.add_child(_quit_stay)
	var leave := _button("Quit", func(): get_tree().quit())
	leave.custom_minimum_size = Vector2(150, 56)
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
	_map_play = _map_view.play_button
	_map_title = _map_view.stage_name
	_map_detail = _map_view.stage_detail
	_chapter_footer = _map_view.footer
	_chapter_shortcuts = _map_view.shortcuts
	_map_view.chapter_selected.connect(_select_chapter)
	_map_view.play_requested.connect(func(): play(_selected_chapter))
	_map_view.back_requested.connect(_close_chapters)
	_map_view.opening_requested.connect(_open_story)
	_map_view.rooms_requested.connect(_open_rooms)
	for i in _play_buttons.size():
		_play_buttons[i].focus_entered.connect(_select_chapter.bind(i))
	_select_chapter(_latest_unlocked())
	_chapters.hide()

func _chapter_name(index: int) -> String:
	return "???" if index == 3 and (not Progress.is_unlocked(index) or not Progress.is_cleared(index)) else Progress.LEVELS[index].title

func _select_chapter(index: int) -> void:
	if not Progress.is_unlocked(index): return
	_selected_chapter = index
	_map_title.text = _chapter_name(index)
	_map_detail.text = "Stage %d / %d" % [index + 1, Progress.LEVELS.size()]
	if Progress.is_cleared(index):
		var deaths := Progress.best_deaths(index)
		_map_detail.text += "  |  Best %s  |  %d %s" % [Progress.format_time(Progress.best_time(index)), deaths, "death" if deaths == 1 else "deaths"]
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
	_chapters.show()
	_select_chapter(selected if Progress.is_unlocked(selected) else _latest_unlocked())
	var enabled: Array[Button] = []
	for b in _play_buttons:
		if not b.disabled: enabled.append(b)
	enabled.append_array([_map_play, _opening_button, _chapter_back])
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
		b.focus_neighbor_bottom = _map_play.get_path()
		b.focus_neighbor_top = _chapter_back.get_path()
	UiTheme.focus_if_visible.call_deferred(_play_buttons[_selected_chapter])

func _close_chapters() -> void:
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
		"Start over in Slot %d?\nIt is the save played least recently:\n%s  ·  last played %s" % [slot + 1, Progress.describe_checkpoint(info), Progress.format_date(info.last_played)],
		"Start over", _begin_new_game.bind(slot))

func _begin_new_game(slot: int) -> void:
	_close_all_screens()
	Progress.start_new_game(slot)
	_refresh_continue()
	_select_chapter(0)
	_enter_game()

## Continue: the three slots with checkpoint, play time and last-played date.
func _open_slots() -> void:
	if _continue_button.disabled or _controls.visible or _chapters.visible or not _stack.is_empty(): return
	var box := _push_screen("Continue", "Pick a save. Up to three are kept; New Game replaces the one played least recently.", _pop_screen)
	_slot_buttons.clear()
	_delete_buttons.clear()
	var order: Array[Button] = []
	var recent := Progress.most_recent_slot()
	for i in Progress.SLOT_COUNT:
		var info := Progress.slot_info(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var b := Button.new()
		b.name = "Slot%d" % (i + 1)
		b.custom_minimum_size = Vector2(640, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 26)
		if info.is_empty():
			b.text = "Slot %d   ·   empty" % (i + 1)
			b.disabled = true
		else:
			var chapter := int(info.chapter)
			var where := Progress.describe_checkpoint(info)
			if chapter < Progress.LEVELS.size():
				# The finale's name stays a mystery until that save has cleared it.
				where += "   ·   " + ("???" if chapter == Progress.LEVELS.size() - 1 and info.cleared < Progress.LEVELS.size() else Progress.LEVELS[chapter].title)
			var all_clips := 0
			for c in Progress.LEVELS.size(): all_clips += Progress.clips_total(c)
			b.text = "Slot %d%s   ·   %s\nLast played %s   ·   %s played   ·   %d/%d chapters%s" % [i + 1, "  ★" if i == recent else "", where,
				Progress.format_date(info.last_played), Progress.format_play_time(info.play_time), info.cleared, Progress.LEVELS.size(),
				"   ·   %d/%d clips" % [info.clips, all_clips] if all_clips > 0 else ""]
			b.pressed.connect(_resume_slot.bind(i))
			order.append(b)
		UiTheme.wire_button(b, 1.02)
		row.add_child(b)
		_slot_buttons.append(b)
		var delete := Button.new()
		delete.name = "DeleteSlot%d" % (i + 1)
		delete.text = "Delete"
		delete.tooltip_text = "Delete Slot %d" % (i + 1)
		delete.custom_minimum_size = Vector2(118, 104)
		delete.add_theme_font_size_override("font_size", 22)
		delete.disabled = info.is_empty()
		delete.pressed.connect(_ask_delete_slot.bind(i))
		UiTheme.wire_button(delete)
		row.add_child(delete)
		_delete_buttons.append(delete)
		if not delete.disabled: order.append(delete)
	var back := _screen_button(box, "‹  Back", _pop_screen)
	order.append(back)
	UiTheme.focus_loop(order)
	UiTheme.focus_if_visible.call_deferred(_slot_buttons[recent] if recent >= 0 else back)

func _ask_delete_slot(slot: int) -> void:
	var info := Progress.slot_info(slot)
	if info.is_empty(): return
	_confirm("Delete Slot %d?" % (slot + 1), "%s  ·  last played %s\nThis can't be undone." % [Progress.describe_checkpoint(info), Progress.format_date(info.last_played)],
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
	var keep := Button.new()
	keep.name = "Keep"
	keep.text = "Keep it"
	keep.custom_minimum_size = Vector2(190, 58)
	keep.pressed.connect(_pop_screen)
	UiTheme.wire_button(keep)
	row.add_child(keep)
	var go := Button.new()
	go.name = "Confirm"
	go.text = yes_text
	go.custom_minimum_size = Vector2(190, 58)
	go.add_theme_color_override("font_color", UiTheme.PINK.darkened(0.25))
	go.add_theme_color_override("font_hover_color", UiTheme.PINK.darkened(0.25))
	go.add_theme_color_override("font_focus_color", UiTheme.PINK.darkened(0.25))
	go.pressed.connect(yes)
	UiTheme.wire_button(go)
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
	screen.color = Color(0.12, 0.07, 0.21, 0.6)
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
	box.add_child(UiTheme.heading(title, 44))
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
	_collection_return = get_viewport().gui_get_focus_owner()
	_collection_kind = kind
	for b in _menu_buttons + _play_buttons + [_map_play, _opening_button, _chapter_back, _map_view.rooms_button]:
		b.focus_mode = Control.FOCUS_NONE
	_collection_buttons.clear()
	_collection = ColorRect.new()
	_collection.color = Color(0.12, 0.07, 0.21, 0.72)
	_collection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_collection)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_collection.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 580
	panel.add_theme_stylebox_override("panel", UiTheme.card(UiTheme.CREAM, UiTheme.INK, 4, 26, 24))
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
	_collection_button(box, "Opening  ·  39 sec", _replay_story.bind(false))
	_collection_button(box, "Ending  ·  25 sec" if Progress.campaign_completed() else "Ending  ·  Complete all chapters to unlock", _replay_story.bind(true), not Progress.campaign_completed())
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

func _toggle_controls(tab: int = 3) -> void:
	if not _stack.is_empty(): return
	if _controls.visible:
		_controls.dismiss()
		return
	_help_from_chapters = _chapters.visible
	for b in _menu_buttons + _play_buttons + [_opening_button, _chapter_back, _map_play, _map_view.rooms_button]: b.focus_mode = Control.FOCUS_NONE
	_controls.open(tab)

func _guide_closed() -> void:
	for b in _menu_buttons + _play_buttons + [_opening_button, _chapter_back, _map_play]: b.focus_mode = Control.FOCUS_ALL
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
		_toggle_controls(4)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu_opening"):
		get_viewport().set_input_as_handled()
		_open_story()
		return
	if _chapters.visible:
		if event.is_action_pressed("menu_play"):
			get_viewport().set_input_as_handled()
			play(_selected_chapter)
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
