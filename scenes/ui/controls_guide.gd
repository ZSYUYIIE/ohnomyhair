extends Control
## Shared help for title and pause. Keyboard focus stays inside the guide.

signal closed

var _tabs: TabContainer
var _close: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = UiTheme.DIM
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1180, 660)
	panel.add_theme_stylebox_override("panel", UiTheme.paper(UiTheme.CREAM, UiTheme.INK, 4.0, 18.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(UiTheme.heading("A little teamwork goes a long way.", 38))
	box.add_child(UiTheme.label("Skills follow the haircut. Mouse wheel / Page Down to scroll for more.", 22, UiTheme.MUTED))
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)
	var basics := _page("The basics")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	basics.add_child(row)
	row.add_child(_player_keys(1))
	row.add_child(_player_keys(2))
	basics.add_child(_text("THE GOAL", "Both friends must stand in the green exit to leave a room.\nHearts are your hair: every hit costs one. Hair dye costs one too, and sends you back to where you came in.\nOut of hearts? The room restarts.\nEvery new room refills your hearts and saves your progress.", 24))
	basics.add_child(_text("ROOM SHORTCUTS", "Esc or the pause button  Pause     R  Restart room\nHold S / ↓ to drop through shelves. Press down to let go when carried.", 24))
	basics.add_child(_text("LEVERS", "Twin-Tails: tap skill near a lever to move its platform. Tap again to bring it back.", 24))
	if Progress.CLIPS_ENABLED: basics.add_child(_text("GOLDEN HAIR CLIPS", "Some rooms hide a golden clip on a harder path. You never need one to finish, but the map counts them.", 24))
	var combos := _page("Hair combos")
	for entry in [
		["01  CARRY & GLIDE", "Twin-Tails: hold skill beside your friend to pick them up. Jump and keep holding to glide together."],
		["02  LAUNCH", "Twin-Tails stands on Pompadour's head. Pompadour presses skill to launch her up."],
		["03  SLING DASH", "While hanging in midair, Pompadour presses skill to fling through gel. Twin-Tails follows the gap."],
		["04  HAIR CATCH", "Pompadour parries. Twin-Tails holds skill on the ground to catch the blue scissor; release to toss up."],
		["05  WARM AIR", "Glide into a hair dryer to rise - carrying your friend too, just slower. Riding on her head goes up fastest."],
	]:
		combos.add_child(_text(entry[0], entry[1], 24))
	var styles := _page("Story & checkpoints")
	for entry in [
		["01  ONE SNIP TOO MANY", "Two friends arrive at closing time, hoping for a fresh look. The barber leaves them with his robot assistant. Something's off: the assistant cuts too much, and their hair reveals unexpected powers."],
		["02  THE DOOR LOCKS", "The robot locks the front door and turns its scissors towards them. Pompadour steps in to protect Twin-Tails. She notices another way through the salon."],
		["03  TRUST ME", "They choose to run together. Glide, carry, launch and parry through the service rooms. Both friends must reach each green exit; nobody gets left behind."],
		["04  THE SERVICE ROUTE", "Fresh Cut leads to Return to Sender, then Wash & Blow-Dry. These are rooms along the escape, where the same two friends learn to use their new powers together."],
		["05  THE ASSISTANT", "The assistant has 10 HP. Parry scissors or bait a wall crash, then stomp its glowing head. At 6 HP, alternating showers and roaming backup join in; at 3 HP they speed up. Dry wet hair in the central warm air. Green tonics restore one heart: up to four appear for a wounded team at phase breaks, after three minion kills, or at critical health, with a cooldown."],
		["ROOM CHECKPOINTS", "Reaching the next room sets your restart point automatically. R restarts that room with its starting haircuts, health and obstacles restored."],
		["SOMETHING'S OFF...", "The surprise chair and the assistant's damaging scissors can swap your two haircuts. Your movement keys stay yours; skills follow the haircut. Check your portrait and skill hints, then help each other adapt."],
	]:
		styles.add_child(_text(entry[0], entry[1], 22))
	var about := _page("About")
	about.add_child(UiTheme.heading("Oh No My Hair!", 38))
	about.add_child(_text("CREATED FOR", "GameJamPlus 26/27\nNPC Union\nSingapore", 28))
	about.add_child(_text("BAD HAIR. GOOD FRIENDS.", "One bad haircut. Two good friends. Escape the salon together.\nUse the other tabs for controls, hair combos and checkpoints.", 23))
	var navigation := _page("Shortcuts")
	for entry in [
		["ALL MENUS", "Arrow keys / Tab: move focus. Shift + Tab: previous control.\nEnter / Space: activate the focused button. Mouse: point and click."],
		["TITLE & CHAPTERS", "Start Game: intro on the first visit only, then map. I or Story: replay opening / ending (ending unlocks after completion). Rooms unlocks after all chapters are cleared. Room replays keep chapter records unchanged. F1 / H: open this shortcut guide. Esc on the title: quit (desktop).\nChapter menu: ← / → or 1–4 (also numpad) points at an unlocked chapter. Enter, P or a click runs there and plays it; again skips the run. Esc goes back."],
		["PLAYING & PAUSING", "Esc: pause / resume. R: restart the current room, including from pause or death.\nF1 / H: pause and open help. Esc from help returns to pause; Esc again resumes."],
		["CHECKPOINTS & TEAMWORK", "Room checkpoints are automatic. The surprise chair in The Assistant swaps your haircuts when you pass it.\nHold S / ↓ to drop through shelves; press down to let go when carried."],
		["STORY & HELP", "CGs: click, any key or controller button turns the page. Esc, controller B / Start or Skip ends it. Automatic CGs run once per save; Story replays return to the collection.\nIn help: Page Up / Page Down or mouse wheel scrolls. Focus the tabs and use ← / → to switch pages. Esc / F1 / H closes help."],
	]:
		navigation.add_child(_text(entry[0], entry[1], 22))
	_close = Button.new()
	_close.text = "Got it  /  Esc"
	_close.custom_minimum_size.y = 54
	_close.pressed.connect(dismiss)
	box.add_child(_close)
	var bar := _tabs.get_tab_bar()
	_tabs.add_theme_color_override("font_selected_color", UiTheme.INK)
	_tabs.add_theme_color_override("font_unselected_color", UiTheme.MUTED)
	_tabs.add_theme_stylebox_override("tab_focus", theme.get_stylebox("focus", "Button"))
	bar.focus_mode = Control.FOCUS_ALL
	bar.focus_next = _close.get_path()
	bar.focus_previous = _close.get_path()
	bar.focus_neighbor_bottom = _close.get_path()
	_close.focus_next = bar.get_path()
	_close.focus_previous = bar.get_path()
	_close.focus_neighbor_top = bar.get_path()
	_close.focus_neighbor_bottom = bar.get_path()
	_close.focus_neighbor_left = _close.get_path()
	_close.focus_neighbor_right = _close.get_path()


func open(tab: int = 0) -> void:
	_tabs.current_tab = tab
	show()
	UiTheme.focus_if_visible.call_deferred(_close)


func dismiss() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("show_help"):
		dismiss()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_page_down") or event.is_action_pressed("ui_page_up"):
		var scroll := _tabs.get_current_tab_control().get_child(0) as ScrollContainer
		scroll.scroll_vertical += 220 if event.is_action_pressed("ui_page_down") else -220
		get_viewport().set_input_as_handled()


func _page(title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = title
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 14)
	_tabs.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	return box


func _player_keys(id: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UiTheme.paper(Color.WHITE, UiTheme.PINK if id == 1 else UiTheme.BLUE, 3.0, 14.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(UiTheme.heading("TWIN-TAILS  ·  left keys" if id == 1 else "POMPADOUR  ·  arrow keys", 28, UiTheme.PINK.darkened(0.15) if id == 1 else UiTheme.BLUE.darkened(0.15)))
	col.add_child(UiTheme.label("A / D   Move     W   Jump\nG   Hold: glide / carry   Tap: lever\nF   Hair whip to stun" if id == 1 else "← / →   Move     ↑   Jump\nK   Dash / launch a friend\nL   Parry flying scissors", 24))
	return panel


func _text(title: String, body: String, font_size: int) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(UiTheme.heading(title, 24, UiTheme.MUTED))
	var text := UiTheme.label(body, font_size)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(text)
	return col
