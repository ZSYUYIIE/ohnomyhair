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
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Pause (Esc)"
	b.custom_minimum_size = Vector2(64, 64)
	b.size = Vector2(64, 64)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(func():
		var c := b.size / 2.0
		b.draw_circle(c, 27.0, Color("fff6cf") if b.is_hovered() else Color.WHITE)
		Crayon.loop(b, Rect2(c - Vector2(27, 27), Vector2(54, 54)), Crayon.GOLD if b.is_hovered() else Crayon.INK, 3.0)
		Crayon.line(b, c + Vector2(-7, -12), c + Vector2(-7, 12), Crayon.INK, 6.0)
		Crayon.line(b, c + Vector2(7, -12), c + Vector2(7, 12), Crayon.INK, 6.0))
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

func _paint() -> void:
	var width := _view.size.x
	_view.draw_rect(Rect2(0,0,width,HEADER_HEIGHT), Color.WHITE)
	# The room is uniformly fitted; keep neighboring rooms out of its side gutters.
	var room_scale := (720.0 - HEADER_HEIGHT) / 720.0
	var gutter := maxf(0.0, (width - Room.SIZE.x * room_scale) * 0.5)
	_view.draw_rect(Rect2(0,HEADER_HEIGHT,gutter,_view.size.y-HEADER_HEIGHT),Color.WHITE)
	_view.draw_rect(Rect2(width-gutter,HEADER_HEIGHT,gutter,_view.size.y-HEADER_HEIGHT),Color.WHITE)
	var sheet := preload("res://assets/art/reference/level.webp")
	var font := UiTheme.body_font()
	for p in level.players:
		var x := 10.0 if p.player_id == 1 else width-CORNER
		if p.hair in [0,1]:
			var source := Rect2(8,0,204,143) if p.hair == 0 else Rect2(1300,5,140,130)
			_view.draw_texture_rect_region(sheet,Rect2(x+(0 if p.hair == 0 else 35),2,140 if p.hair == 0 else 105,98),source)
		else:
			Crayon.picture(_view,PORTRAITS[p.hair],Rect2(x,2,140,98))
		# Hearts are hair: only the hearts actually lost fade, whatever happened.
		for i in p.max_hp:
			_view.draw_texture_rect_region(sheet,Rect2(x+145+i*43,8,42,43),Rect2(215,25,63,65),Color.WHITE if i < p.hp else Color(1,1,1,0.18))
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
		var color := Crayon.INK if i == level.room_index else Color("8db76e") if i < level.room_index else Color("c6c6c2")
		var corners := [Vector2(x+9,20),Vector2(x+33,16),Vector2(x+37,59),Vector2(x+5,62),Vector2(x+9,20)]
		for n in 4: Crayon.line(_view,corners[n],corners[n+1],color,3.5)
		_view.draw_circle(Vector2(x+29,43),2.5,color)
		if i == level.room_index:
			Crayon.loop(_view,Rect2(x-6,8,57,72),Crayon.GOLD,3.0)
			_view.draw_string(UiTheme.heading_font(),Vector2(x+15,44),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,24,Crayon.INK)
		elif i < level.room_index: Crayon.check(_view,Vector2(x+13,38))
