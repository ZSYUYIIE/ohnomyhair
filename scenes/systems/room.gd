class_name Room
extends Node2D
## One single-screen room. Position is its top-left corner (rooms are SIZE apart).
## Needs children: SpawnP1, SpawnP2 (Marker2D) and Exit (RoomExit).

const SIZE := Vector2(1280, 720)

@export var title := ""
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
func _ready() -> void:
	# The same dressing is applied to existing and freshly generated room scenes.
	var backdrop := get_node_or_null("Backdrop")
	if backdrop is CanvasItem: backdrop.hide()
	var old_decor := get_node_or_null("Decor")
	if old_decor is CanvasItem: old_decor.hide()
	var paper := SalonDecor.new()
	paper.name = "CrayonPaper"
	paper.z_index = -8
	add_child(paper)
	for child in get_children():
		if child is Label and String(child.name).begins_with("Hint"):
			_tutorials.append(child)
			child.add_theme_font_override("font",UiTheme.body_font())
			child.add_theme_color_override("font_color",Crayon.INK)
			child.hide()
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.timeout.connect(_update_tutorials)
	add_child(timer)
	timer.start()
func _update_tutorials() -> void:
	if not is_visible_in_tree(): return
	for hint in _tutorials: hint.hide()
	var nearest: Label
	var distance := 230.0
	for hint in _tutorials:
		for player: Player in get_tree().get_nodes_in_group("players"):
			var rect := Rect2(hint.global_position,hint.size)
			var point := player.global_position.clamp(rect.position,rect.end)
			var d := player.global_position.distance_to(point)
			if d < distance:
				distance = d
				nearest = hint
	if nearest:
		var age := float(_tutorial_age.get(nearest.name,0.0)) + 0.2
		_tutorial_age[nearest.name] = age
		# First encounter teaches without leaving a permanent block of controls.
		# F1/H and the pause menu always retain the complete guide.
		nearest.visible = age < 9.0
