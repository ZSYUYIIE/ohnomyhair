class_name Hud
extends CanvasLayer
## White-paper HUD. The reserved header keeps art clear of ceiling hazards.
## Event-driven: players and the level signal changes, the header redraws once.
## Each friend's corner shows portrait, hearts and the keys their haircut uses now;
## a crayon pause button sits beside the room tracker for mouse players (Esc works too).
const FOOTER_HEIGHT := 0.0
const HEADER_HEIGHT := 104.0
## Key hint text under the hearts (screen px at 720p).
const KEY_FONT_SIZE := 19
## Width of each friend's corner (portrait, hearts, key hint).
const CORNER := 300.0
var level: Level
var _view: Control
var pause_button: Button
const PORTRAITS := [preload("res://assets/art/characters/portraits/twin_tails.png"), preload("res://assets/art/characters/portraits/pompadour.png")]
const HEART := preload("res://assets/art/ui/hud/heart_full.png")
const HEART_EMPTY := preload("res://assets/art/ui/hud/heart_empty.png")
## One crooked door per room: green once cleared, brown for the room you're in, dusty red
## for the ones ahead. Door i has the same shape in every colour.
const DOOR_ART := "res://assets/art/ui/hud/room_%s_%d.png"
## A different crooked loop for each door (Crayon.loop seeds picked by eye).
const DOOR_LOOPS := [1, 11, 2, 12]
const DOOR_SIZE := Vector2(47, 65)
var _doors := {}
const PAUSE := preload("res://assets/art/ui/hud/pause.png")
const PAUSE_HOVER := preload("res://assets/art/ui/hud/pause_hover.png")
func _ready() -> void:
	layer = 10
	level = get_parent() as Level
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.draw.connect(_paint)
	_view.resized.connect(_view.queue_redraw)
	pause_button = _make_pause_button()
	_view.add_child(pause_button)
	_view.resized.connect(_place_pause_button)
	_place_pause_button()
	# Changes are signalled by the player/level; attach after their ready setup.
	_bind.call_deferred()
func _bind() -> void:
	for p in level.players:
		p.appearance_changed.connect(_view.queue_redraw)
	level.room_changed.connect(_view.queue_redraw)
	_view.queue_redraw()

## Mouse-only: keyboard focus would steal the arrow keys P2 runs with.
func _make_pause_button() -> Button:
	var b := Button.new()
	b.name = "PauseButton"
	b.theme = UiTheme.get_theme()  # for its tooltip
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Pause (Esc)"
	b.custom_minimum_size = Vector2(64, 64)
	b.size = Vector2(64, 64)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		b.draw_texture_rect(PAUSE_HOVER if b.is_hovered() else PAUSE, Rect2(Vector2.ZERO, b.size), false))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	UiTheme.wire_button(b, 1.1)
	b.pressed.connect(func(): level.open_pause())
	return b

## Just left of the second friend's corner, clear of the room tracker and boss bar.
func _place_pause_button() -> void:
	pause_button.position = Vector2(_view.size.x - CORNER - 74.0, (HEADER_HEIGHT - 64.0) / 2.0)

## "G glide  ·  F whip": the keys this friend presses for what their haircut does now.
static func key_hint(p: Player) -> String:
	var info: Dictionary = Player.HAIR_INFO[p.hair]
	return "%s %s  ·  %s %s" % ["G" if p.player_id == 1 else "K", String(info.skill).get_slice("/", 0),
		"F" if p.player_id == 1 else "L", info.attack]

## The piece of the level's paper under `area`, so the header has no visible edge.
func _draw_paper(area: Rect2) -> void:
	var k := GroundArt.PAPER.get_size() / _view.size
	_view.draw_texture_rect_region(GroundArt.PAPER, area, Rect2(area.position * k, area.size * k))

func _paint() -> void:
	var width := _view.size.x
	_draw_paper(Rect2(0,0,width,HEADER_HEIGHT))
	# The room is uniformly fitted; keep neighboring rooms out of its side gutters.
	var room: Room = level.rooms[clampi(level.room_index, 0, level.rooms.size() - 1)]
	var gutter := maxf(0.0, (width - room.view_size.x * Level.room_scale(room)) * 0.5)
	_draw_paper(Rect2(0,HEADER_HEIGHT,gutter,_view.size.y-HEADER_HEIGHT))
	_draw_paper(Rect2(width-gutter,HEADER_HEIGHT,gutter,_view.size.y-HEADER_HEIGHT))
	var font := UiTheme.body_font()
	for p in level.players:
		var x := 10.0 if p.player_id == 1 else width-CORNER
		Crayon.picture(_view,PORTRAITS[p.hair],Rect2(x,2,140,98))
		# Hearts are hair: only the hearts actually lost fade, whatever happened.
		for i in p.max_hp:
			_view.draw_texture_rect(HEART if i < p.hp else HEART_EMPTY,Rect2(x+145+i*43,8,42,43),false)
		_view.draw_string(font,Vector2(x+148,80),key_hint(p),HORIZONTAL_ALIGNMENT_LEFT,CORNER-152.0,KEY_FONT_SIZE,Crayon.INK)
	# The active boss uses the central header slot; it never covers the room.
	if level.room_index < level.rooms.size():
		var boss := level.rooms[level.room_index].get_node_or_null("BarberBot")
		if boss is BarberBot and boss.hp > 0: return
	var count := level.rooms.size()
	var step := minf(72.0, maxf(26.0,(width-590.0)/maxi(count,1)))
	var start := (width-count*step)/2.0
	for i in count:
		var x := start+i*step
		var here := i == level.room_index
		var center := Vector2(x + step * 0.5, 49)
		_view.draw_texture_rect(_door("current" if here else "done" if i < level.room_index else "todo", i), Rect2(center - DOOR_SIZE * 0.5, DOOR_SIZE), false)
		# The one yellow ring up here: this is the room you're in.
		if here: Crayon.loop(_view, Rect2(center - Vector2(34, 41), Vector2(68, 82)), Crayon.GOLD, 5.0, DOOR_LOOPS[i % 4])

func _door(state: String, index: int) -> Texture2D:
	var path := DOOR_ART % [state, index % 4 + 1]
	if not _doors.has(path): _doors[path] = load(path)
	return _doors[path]
