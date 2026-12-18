class_name StandMark
extends Node2D
## Where one friend should stand: authored as a row of little floor boxes (pink: Twin-Tails
## waits to catch; yellow: Pompadour parries or waits). It shows that friend's faded shadow
## the first time in a save, one per haircut at a time (the nearest). When the right friend
## steps onto it the shadow goes and a note in their colour says what to do there.
## Trying a room again (restart after a death, or R) shows its shadows again, and so does
## falling in the dye, for the friend who fell.

const NOTE_SECONDS := 8.0
const REACH := Vector2(40, 24)
const FRAME := Vector2(448, 352)
const FEET := Vector2(224, 332)
const PINK := Color("ee3f9c")
const BLUE := Color("2f66e0")

var hair := Player.Hair.POMPADOUR
## What the friend does here: "parry", "catch" or "wait".
var job := "parry"
var key := ""
var width := 64.0
var _seen := false
var _note: Label
var _note_left := 0.0
var _shadow := 0.0
var _strip: Texture2D


## Turn an authored row of boxes into a mark at its middle.
static func replace(holder: Node2D) -> void:
	var boxes := holder.get_children().filter(func(n): return n is ColorRect)
	holder.hide()
	if boxes.is_empty(): return
	var mark := StandMark.new()
	var left: float = boxes.map(func(b): return b.position.x).min()
	var right: float = boxes.map(func(b): return b.position.x + b.size.x).max()
	mark.width = right - left
	mark.position = holder.position + Vector2((left + right) * 0.5, boxes[0].position.y)
	var pink: bool = (boxes[0] as ColorRect).color.r > 0.9 and (boxes[0] as ColorRect).color.b > 0.5
	var name_ := String(holder.name)
	mark.hair = Player.Hair.TWIN_TAILS if pink else Player.Hair.POMPADOUR
	mark.job = "catch" if pink else "wait" if name_.contains("Wait") else "parry"
	mark.name = "Mark" + name_
	var room := holder.get_parent()
	var level := room.get_parent().get_parent() as Level
	mark.key = "%s/%s/%s" % [level.scene_file_path.get_file().get_basename() if level else "", room.name, name_]
	room.add_child.call_deferred(mark)


func _ready() -> void:
	add_to_group("stand_marks")
	z_index = -2
	_seen = Progress.stand_seen(key)
	var room := get_parent() as Room
	var level := room.get_parent().get_parent() as Level if room else null
	if level and level.retrying and level.rooms[level.room_index] == room:
		_seen = false
	_strip = load("res://assets/art/characters/%s/idle.png" % ("twin_tails" if hair == Player.Hair.TWIN_TAILS else "pompadour"))
	set_process(not _seen)


## Unseen again (back at the room entry): the shadow and its note come back.
func show_again() -> void:
	_seen = false
	set_process(true)


func _wearer() -> Player:
	for p: Player in get_tree().get_nodes_in_group("players"):
		if p.alive and p.hair == hair: return p
	return null


## Only the nearest unseen mark for this haircut shows its shadow.
func _is_next(p: Player) -> bool:
	var mine := global_position.distance_to(p.global_position)
	for other in get_tree().get_nodes_in_group("stand_marks"):
		if other != self and not other._seen and other.hair == hair and other.is_visible_in_tree() and other.global_position.distance_to(p.global_position) < mine:
			return false
	return true


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var p := _wearer()
	var target := 0.0
	if p and not _seen and _is_next(p):
		target = 1.0
		var at := p.global_position + Vector2(0, Player.HALF_SIZE.y) - global_position
		if absf(at.x) < width * 0.5 + REACH.x * 0.5 and absf(at.y) < REACH.y and p.is_on_floor():
			_seen = true
			Progress.mark_stand_seen(key)
			_show_note(p)
	_shadow = move_toward(_shadow, target if not _seen else 0.0, delta * 3.0)
	if _note:
		_note_left -= delta
		var away: bool = p == null or p.global_position.distance_to(global_position) > 110.0
		var done: bool = p != null and job == "catch" and p.ability.has_method("is_holding_scissor") and p.ability.is_holding_scissor()
		if _note_left <= 0.0 or away or done or (p != null and job == "parry" and p.sprite.animation == &"parry"):
			_note.queue_free()
			_note = null
	if _seen and not _note and _shadow <= 0.0: set_process(false)
	queue_redraw()


func _draw() -> void:
	if _shadow <= 0.0: return
	var k := 0.5
	var bob := sin(Time.get_ticks_msec() / 400.0) * 1.5
	draw_texture_rect_region(_strip, Rect2(Vector2(-FEET.x * k, -FEET.y * k + bob), FRAME * k), Rect2(Vector2.ZERO, FRAME), Color(1, 1, 1, 0.34 * _shadow))


func _show_note(p: Player) -> void:
	var skill := "G" if p.player_id == 1 else "K"
	var attack := "F" if p.player_id == 1 else "L"
	var text: String = {"parry": "Parry from here: %s" % attack, "catch": "Hold %s here to catch the blue scissor;\nlet go to toss it up." % skill, "wait": "Wait here: she'll raise the step."}[job]
	_note = Label.new()
	_note.text = text
	_note.name = "StandNote"
	var room := get_parent() as Room
	Room.style_hint(_note, room.view_size if room else Room.SIZE)
	var colour := PINK if hair == Player.Hair.TWIN_TAILS else BLUE
	var paper := UiTheme.paper(Color(1, 1, 1, 0.95), colour, 4.5, 10.0, 0.0)
	paper.content_margin_left += 30.0
	_note.add_theme_stylebox_override("normal", paper)
	_note.set_meta("anchor", position + Vector2(-120, -182))
	Room.fit_hint(_note)
	var face := TextureRect.new()
	face.texture = load("res://assets/art/characters/portraits/%s.png" % ("twin_tails" if hair == Player.Hair.TWIN_TAILS else "pompadour"))
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.position = Vector2(6, 6)
	face.size = Vector2(32, _note.size.y - 12)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(face)
	get_parent().add_child(_note)
	_note_left = NOTE_SECONDS
