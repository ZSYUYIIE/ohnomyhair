class_name UiTheme
extends RefCounted
## Shared look for menus and the HUD: cream salon cards with walnut borders,
## gold keyboard focus and ink button borders.

const INK := Color("3c140f")
const CREAM := Color.WHITE
const WALNUT := Color("3c140f")
const MUTED := Color("8a625c")
## Laid over whatever waits behind a menu.
const DIM := Color(0.28, 0.13, 0.10, 0.55)
const PINK := Color("f94b9c")
const BLUE := Color("168ee1")
const GOLD := Color("ffda47")
const PEACH := Color("f9d9b3")
const LILAC := Color("f1efeb")
const WOOD := Color("ae755b")
const WORD_LOOP := preload("res://assets/art/ui/title/main_menu_loop.png")

static var _theme: Theme
static var _body_font: FontVariation
static var _heading_font: FontVariation


static func body_font() -> Font:
	if not _body_font:
		_body_font = FontVariation.new()
		_body_font.base_font = preload("res://assets/fonts/Schoolbell-Regular.ttf")
		_body_font.fallbacks = [preload("res://assets/fonts/SalonArrows.ttf"), preload("res://assets/fonts/SalonIcons.ttf")]
		_body_font.variation_embolden = 0.45
	return _body_font


## The main page's lettering as a font: titles, buttons, tabs, signs and story lines.
static func heading_font() -> Font:
	if not _heading_font:
		_heading_font = FontVariation.new()
		_heading_font.base_font = preload("res://assets/fonts/SalonCrayon.ttf")
		_heading_font.variation_embolden = 0.2
		_heading_font.fallbacks = [body_font()]
	return _heading_font


static func get_theme() -> Theme:
	NavigationShortcuts.install()
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 22
	t.set_stylebox("panel", "PanelContainer", paper(CREAM, WALNUT, 4.0, 24.0))
	t.set_color("font_color", "Label", INK)

	# Wax-outlined paper buttons; the gold crayon ring marks keyboard focus.
	t.set_stylebox("normal", "Button", paper(CREAM, INK, 3.0, 10.0, 4.0))
	t.set_stylebox("hover", "Button", paper(Color("fff6cf"), INK, 3.0, 10.0, 5.0))
	t.set_stylebox("pressed", "Button", paper(Color("ffe48a"), INK, 3.0, 10.0, 1.0))
	t.set_stylebox("disabled", "Button", paper(Color("f1e6e2"), Color("cfb1ad"), 2.5, 10.0))
	var focus := CrayonBox.new(Color.TRANSPARENT, Color("f2c62b"), 5.0, 0.0, 0.0, 5.0)
	t.set_stylebox("focus", "Button", focus)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("a98e89"))
	t.set_font_size("font_size", "Button", 28)
	t.set_font("font", "Button", heading_font())
	t.set_stylebox("panel", "TabContainer", paper(CREAM, Color("be928f"), 2.5, 6.0))
	# A TabContainer styles its own bar, so both types need the same look.
	for kind in ["TabBar", "TabContainer"]:
		t.set_stylebox("tab_selected", kind, paper(Color("ffe98f"), WALNUT, 3.0, 8.0))
		t.set_stylebox("tab_unselected", kind, paper(Color.WHITE, Color("be928f"), 2.5, 8.0))
		t.set_stylebox("tab_hovered", kind, paper(Color("fff6cf"), WALNUT, 3.0, 8.0))
		t.set_font("font", kind, heading_font())
		t.set_font_size("font_size", kind, 24)
		t.set_color("font_selected_color", kind, INK)
		t.set_color("font_unselected_color", kind, MUTED)
		t.set_color("font_hovered_color", kind, INK)
	t.set_stylebox("focus", "TabBar", focus)
	t.set_stylebox("tab_focus", "TabContainer", focus)
	t.set_stylebox("panel", "TooltipPanel", paper(CREAM, WALNUT, 2.5, 5.0))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	t.set_font("font", "TooltipLabel", body_font())
	t.set_font_size("font_size", "TooltipLabel", 20)
	_theme = t
	return t


## A menu choice written straight on the paper, like the main page's words: no box, and the
## yellow loop round it while it is pointed at (or always, while `current` says so).
static func word(text: String, size: int, current := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for changed: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		changed.connect(b.queue_redraw)
	b.draw.connect(func():
		if current.call() if current.is_valid() else pointed_at(b):
			var wide := heading_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size * 1.9
			b.draw_texture_rect(WORD_LOOP, Rect2((b.size.x - wide) * 0.5, (b.size.y - size * 1.85) * 0.5, wide, size * 1.85), false))
	wire_button(b, 1.04)
	return b


static func button_skin(fill: Color, hover := false, pressed := false) -> StyleBoxFlat:
	var s := card(fill, INK, 3, 18, 12)
	s.border_width_bottom = 2
	s.shadow_color = Color(0.12, 0.05, 0.20, 0.36)
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 1 if pressed else (4 if hover else 6))
	return s


static func primary(button: Button) -> void:
	button.add_theme_stylebox_override("normal", button_skin(GOLD))
	button.add_theme_stylebox_override("hover", button_skin(Color("ffe77b"), true))
	button.add_theme_stylebox_override("pressed", button_skin(Color("eab332"), false, true))


static func wire_button(button: BaseButton, hover := 1.025) -> void:
	if button.has_meta("animated_button"): return
	button.set_meta("animated_button", true)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.resized.connect(func(): button.pivot_offset = button.size / 2.0)
	button.mouse_entered.connect(func(): _button_pop(button, hover))
	button.mouse_exited.connect(func(): _button_pop(button, 1.0))
	button.focus_entered.connect(func(): _button_pop(button, hover))
	button.focus_exited.connect(func(): _button_pop(button, 1.0))
	button.button_down.connect(func(): _button_pop(button, 0.965))
	button.button_up.connect(func(): _button_pop(button, hover if button.is_hovered() or button.has_focus() else 1.0))


static func _button_pop(button: BaseButton, amount: float) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree() or button.disabled: return
	button.pivot_offset = button.size / 2.0
	var old = button.get_meta("button_tween") if button.has_meta("button_tween") else null
	if old is Tween and old.is_valid(): old.kill()
	var tween := button.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * amount, 0.13)
	button.set_meta("button_tween", tween)


## Crayon paper: fill plus a wobbly wax outline (menus, panels, hint notes).
static func paper(fill := CREAM, ink := INK, line_width := 3.0, pad := 14.0, lift := 0.0) -> CrayonBox:
	return CrayonBox.new(fill, ink, line_width, pad, lift)


## Rounded card style used by panels, buttons and HUD plates.
static func card(bg: Color, border: Color, border_width := 3, radius := 12, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0.20, 0.12, 0.24, 0.25)
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 5)
	return s


static func label(text: String, size := 20, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func heading(text: String, size := 32, color := INK) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", heading_font())
	return l


## Keep keyboard navigation inside the visible menu.
static func focus_loop(buttons: Array[Button]) -> void:
	for i in buttons.size():
		var b := buttons[i]
		var previous := buttons[(i - 1 + buttons.size()) % buttons.size()].get_path()
		var next := buttons[(i + 1) % buttons.size()].get_path()
		b.focus_previous = previous
		b.focus_next = next
		b.focus_neighbor_top = previous
		b.focus_neighbor_bottom = next
		b.focus_neighbor_left = previous
		b.focus_neighbor_right = next


## Painted words show their yellow loop on hover - or on focus, while keys are in use.
static var using_keys := false


## Returns true when the player just switched between the mouse and the keys.
static func note_input(event: InputEvent) -> bool:
	var keys := using_keys
	if event is InputEventKey or event is InputEventJoypadButton: keys = true
	elif event is InputEventMouse: keys = false
	var changed := keys != using_keys
	using_keys = keys
	return changed


static func pointed_at(button: Button) -> bool:
	return not button.disabled and (button.has_focus() if using_keys else button.is_hovered())


## Called deferred, so the button may be gone by then: that is fine.
static func focus_if_visible(button: Variant) -> void:
	if is_instance_valid(button) and button is Button and button.is_inside_tree() and button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
		button.grab_focus()
