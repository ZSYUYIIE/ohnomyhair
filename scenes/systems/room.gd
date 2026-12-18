class_name Room
extends Node2D
## One single-screen room. Position is its top-left corner (rooms are SIZE apart).
## Needs children: SpawnP1, SpawnP2 (Marker2D) and Exit (RoomExit).

const SIZE := Vector2(1280, 720)

@export var title := ""
## Playable area from the top-left corner. Rooms always sit SIZE apart; a smaller room
## is shown closer up, so friends and props are bigger on screen.
@export var view_size := SIZE
## The pair (P1, P2) both friends wear when this room starts or restarts.
## Empty = keep whatever they wear.
@export var starting_hair := PackedInt32Array()
## The only haircuts the assistant's scissors can restyle into.
## Every distinct pair from this set must pass every gate (tests/test_gates.gd).
@export var styles := PackedInt32Array()
## The room's obstacles for the gate check: {"name": String, "any": PackedStringArray},
## each passable with any one of the verbs in StyleRules.
@export var gates: Array[Dictionary] = []

@onready var exit: RoomExit = $Exit


func spawn_point(player_id: int) -> Vector2:
	return (get_node("SpawnP%d" % player_id) as Marker2D).global_position

var _tutorials: Array[Label] = []
var _tutorial_age := {}
## Room hints are paper notes: big enough to read mid-jump (26 px in room units, about
## 22 px on screen at 720p), fitted to their text and kept inside the room.
const HINT_FONT_SIZE := 26
## Seconds a note stays up near the players before it steps aside for good.
const HINT_SECONDS := 60.0
## How close (room px) a friend must be for a note to show.
const HINT_REACH := 300.0
const HINT_MARGIN := 12.0

func _ready() -> void:
	# The same dressing is applied to existing and freshly generated room scenes.
	var backdrop := get_node_or_null("Backdrop")
	if backdrop is CanvasItem: backdrop.hide()
	var old_decor := get_node_or_null("Decor")
	if old_decor is CanvasItem: old_decor.hide()
	for child in get_children():
		if String(child.name).contains("Stripes"): _crayon_stripes(child)
		if child is Label and String(child.name).begins_with("Hint"):
			_tutorials.append(child)
			style_hint(child, view_size)
			child.hide()
		# Notes that only appear later (after the surprise haircut) wear the same paper.
		elif String(child.name).ends_with("Hints"):
			for note in child.get_children():
				if note is Label: style_hint(note, view_size)
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.timeout.connect(_update_tutorials)
	add_child(timer)
	timer.start()


## Floor marks (parry here, catch here) are authored as small boxes: redraw them as dashes.
func _crayon_stripes(holder: Node2D) -> void:
	for box in holder.get_children():
		if not box is ColorRect: continue
		var dash := Node2D.new()
		dash.position = box.position
		var tilt := sin(box.position.x * 1.3) * 1.6
		var color: Color = box.color
		dash.draw.connect(func(): Crayon.line(dash, Vector2(-1, 2.0 - tilt), Vector2(box.size.x + 1.0, 2.0 + tilt), color, 5.0))
		holder.add_child(dash)
		box.hide()


## Paper note: no wrapping (authored line breaks), sized to the text by the Label itself.
static func style_hint(hint: Label, area := SIZE) -> void:
	hint.set_meta("area", area)
	hint.set_meta("anchor", hint.position)
	hint.add_theme_font_override("font", UiTheme.body_font())
	hint.add_theme_font_size_override("font_size", _hint_font_size(area))
	hint.add_theme_color_override("font_color", Crayon.INK)
	hint.add_theme_constant_override("outline_size", 0)
	hint.add_theme_constant_override("line_spacing", 2)
	hint.add_theme_stylebox_override("normal", UiTheme.paper(Color(1, 1, 1, 0.94), Color("e0a820"), 4.5, 10.0, 0.0))
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.z_index = 5
	hint.size = Vector2.ZERO
	fit_hint(hint)


## Notes read the same size on screen however close the room is shown.
static func _hint_font_size(area: Vector2) -> int:
	return roundi(HINT_FONT_SIZE * area.y / SIZE.y)


## Fitted to the (possibly re-resolved) text and pushed back inside the room.
static func fit_hint(hint: Label) -> void:
	# Measured from the font: a Label's cached minimum size can lag a wrap/font change.
	var font := hint.get_theme_font("font")
	var area: Vector2 = hint.get_meta("area", SIZE)
	var text_size := font.get_multiline_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hint_font_size(area))
	var lines := hint.text.count("\n") + 1
	text_size.y += (lines - 1) * hint.get_theme_constant("line_spacing")
	var size := text_size + hint.get_theme_stylebox("normal").get_minimum_size() + Vector2(2, 0)
	hint.custom_minimum_size = size
	hint.size = size
	var anchor: Vector2 = hint.get_meta("anchor", hint.position)
	hint.position = Vector2(clampf(anchor.x, HINT_MARGIN, area.x - HINT_MARGIN - size.x),
		clampf(anchor.y, HINT_MARGIN, area.y - HINT_MARGIN - size.y))


func _update_tutorials() -> void:
	if not is_visible_in_tree(): return
	var nearest: Label
	var distance := HINT_REACH
	for hint in _tutorials:
		for player: Player in get_tree().get_nodes_in_group("players"):
			var rect := Rect2(hint.global_position,hint.size)
			var point := player.global_position.clamp(rect.position,rect.end)
			var d := player.global_position.distance_to(point)
			if d < distance:
				distance = d
				nearest = hint
	for hint in _tutorials:
		if hint != nearest and hint.visible: _fade(hint, false)
	if nearest:
		var age := float(_tutorial_age.get(nearest.name,0.0)) + 0.2
		_tutorial_age[nearest.name] = age
		# First encounter teaches without leaving a permanent block of controls.
		# F1/H and the pause menu always retain the complete guide.
		var show := age < HINT_SECONDS
		if show and not nearest.visible:
			fit_hint(nearest)
		if show != nearest.visible: _fade(nearest, show)


func _fade(hint: Label, on: bool) -> void:
	if on:
		hint.modulate.a = 0.0
		hint.show()
		hint.create_tween().tween_property(hint, "modulate:a", 1.0, 0.18)
	else:
		hint.hide()
		hint.modulate.a = 1.0
