class_name Level
extends Node2D
## Runs a level made of single-screen Rooms and pans to the next room once both
## friends reach the room's exit. Clearing the last room plays the chapter's little clear
## scene and goes straight on to the next level; the finale then plays its CG and returns
## to the map.
## A death pauses the game and asks: restart the room or go to the map.
## Restarting rebuilds the whole level scene at the current room, so every enemy,
## bell, door, gel wall and lever is reset too; the level's time and death count carry over.

## Emitted when restart_room() swaps this level for a fresh copy (tests follow it).
signal replaced(fresh: Level)
signal room_changed

@export_file("*.tscn") var next_level := ""
## Handy while building: start the level in a later room.
@export var start_room := 0
## Postgame single-room practice; never writes campaign records or plays the ending.
var room_replay := false
## True when this copy came from restart_room(): the room is being tried again, so its
## where-to-stand shadows show again (StandMark).
var retrying := false
@export var level_title := ""
## Set on the last level only: its clear is followed by the ending instead of a next level.
@export_multiline var ending_text := ""

@onready var camera: Camera2D = $Camera2D
@onready var flash: ColorRect = $UI/Flash
@onready var banner: Label = $UI/Banner

var rooms: Array[Room] = []
var players: Array[Player] = []
var room_index := 0
## Seconds played in this level (paused time and room pans excluded) and deaths so far.
var level_time := 0.0
var deaths := 0
var menu: LevelMenu
var _busy := false
var _banner_tween: Tween

## Handed from a level to its fresh copy across restart_room().
static var _carry_over := {}
const Ending := preload("res://scenes/ui/ending_cutscene.gd")
var ending_cutscene: Control
var clear_scene: ClearScene
## level_time when the current room (re)started, for the play log's room times.
var _room_t0 := 0.0
## Golden clips picked up in the current room; saved when the room is cleared.
var _room_clips: Array[String] = []


func _ready() -> void:
	# One sheet of paper behind everything; it stays put while the camera moves.
	var sheet := CanvasLayer.new()
	sheet.name = "Paper"
	sheet.layer = -10
	add_child(sheet)
	var paper := TextureRect.new()
	paper.texture = GroundArt.PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(paper)
	add_child(Hud.new())
	menu = LevelMenu.new()
	add_child(menu)
	menu.chosen.connect(_on_menu_chosen)
	# The banner sits below the top edge, clear of the ceiling bells.
	banner.offset_left = 120.0
	banner.offset_right = -120.0
	banner.offset_top = 74.0
	banner.offset_bottom = 138.0
	banner.add_theme_font_size_override("font_size", 24)
	banner.add_theme_constant_override("outline_size", 4)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for room in $Rooms.get_children():
		rooms.append(room)
		room.exit.both_inside.connect(_on_room_cleared.bind(room))
	GroundArt.cover($Tiles, rooms)
	room_changed.connect(func(): _fit_camera(rooms[room_index]))
	for player in $Players.get_children():
		players.append(player)
		player.died.connect(_on_player_died)
		player.dunked.connect(_on_player_dunked)
	var restarted: bool = _carry_over.get("path", "") == scene_file_path
	if restarted:
		start_room = _carry_over.room
		level_time = _carry_over.time
		deaths = _carry_over.deaths
		room_replay = _carry_over.get("room_replay", false)
		retrying = _carry_over.get("retry", false)
	else:
		# `godot ... -- --room=3` starts in room 3 (1-based) without editing the scene.
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--room="):
				start_room = arg.get_slice("=", 1).to_int() - 1
	_carry_over = {}
	room_index = clampi(start_room, 0, rooms.size() - 1)
	_activate_room(room_index)
	camera.position = rooms[room_index].position
	_place_players()
	# Room names already live in the HUD. Reserve banners for actual events.
	banner.text = ""
	banner.modulate.a = 0.0
	_log_room_start(restarted)


## Screen pixels per room pixel: the whole room fits below the HUD header.
static func room_scale(room: Room) -> float:
	return minf((720.0 - Hud.HEADER_HEIGHT) / room.view_size.y, 1280.0 / room.view_size.x)


## Uniform scale, centred horizontally; physics stays in room units.
static func _camera_offset(room: Room) -> Vector2:
	var k := room_scale(room)
	return Vector2(-(1280.0 - room.view_size.x * k) / 2.0, -Hud.HEADER_HEIGHT) / k


func _fit_camera(room: Room) -> void:
	camera.zoom = Vector2.ONE * room_scale(room)
	camera.offset = _camera_offset(room)


func _process(delta: float) -> void:
	if not _busy and not get_tree().paused:
		level_time += delta
		if not room_replay:
			Progress.add_play_time(delta)


## Pause button in the HUD, Esc, or F1/H (which then opens the guide on top).
func open_pause() -> void:
	if _busy or menu.is_open():
		return
	get_tree().paused = true
	menu.show_pause()


func _unhandled_input(event: InputEvent) -> void:
	if menu.is_open():
		return
	if event.is_action_pressed("show_help") and not _busy:
		get_viewport().set_input_as_handled()
		open_pause()
		menu.press("How to play")
		return
	if (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and not _busy:
		get_viewport().set_input_as_handled()
		open_pause()
	elif event.is_action_pressed("restart") and not _busy:
		restart_room()


## Hair dye with hearts to spare: a heart is gone and the friend is back where they came in.
func _on_player_dunked(player: Player) -> void:
	var at := player.global_position - rooms[room_index].global_position
	Telemetry.log_event("dunk", self, {"player": player.player_id, "hair": player.ability.display_name,
		"hp": player.hp, "x": snappedf(at.x, 0.1), "y": snappedf(at.y, 0.1)})
	flash_screen(0.35, Color("b04ad8"))
	# Back at the entry: show them again where to stand in this room.
	for mark in get_tree().get_nodes_in_group("stand_marks"):
		if mark.get_parent() == rooms[room_index] and mark.hair == player.hair:
			mark.show_again()


func _on_player_died(player: Player) -> void:
	if _busy:
		return
	_busy = true
	deaths += 1
	var at := player.global_position - rooms[room_index].global_position
	Telemetry.log_event("death", self, {"player": player.player_id, "hair": player.ability.display_name,
		"x": snappedf(at.x, 0.1), "y": snappedf(at.y, 0.1), "wet": player.is_wet(),
		"cause": Telemetry.death_cause(player, rooms[room_index]), "room_time": snappedf(level_time - _room_t0, 0.01)})
	flash_screen(0.8, Color("ff5a5a"))
	await get_tree().create_timer(0.5).timeout
	get_tree().paused = true
	menu.show_death()


func _on_menu_chosen(action: String) -> void:
	get_tree().paused = false
	match action:
		"resume":
			pass
		"restart":
			restart_room()
		"replay":
			_load_fresh(room_index if room_replay else 0, 0.0, 0)
		"rooms", "map":
			var map_menu: MainMenu = load(Progress.MAIN_MENU).instantiate()
			var tree := get_tree()
			tree.root.add_child(map_menu)
			tree.current_scene = map_menu
			map_menu._open_chapters(Progress.index_of(scene_file_path))
			if action == "rooms":
				map_menu._open_rooms()
			queue_free()


## Rebuild the whole level at the current room: enemies, props and the hair swap reset,
## time and deaths carry over.
func restart_room() -> void:
	_load_fresh(room_index, level_time, deaths, true)


func _load_fresh(room: int, time: float, death_count: int, retry := false) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	_carry_over = {"path": scene_file_path, "room": room, "time": time, "deaths": death_count, "room_replay": room_replay, "retry": retry}
	var fresh: Level = load(scene_file_path).instantiate()
	# Grab the tree first: once this level is removed from it, get_tree() returns null.
	var tree := get_tree()
	var parent := get_parent()
	var was_current := tree.current_scene == self
	parent.remove_child(self)
	parent.add_child(fresh)
	if was_current:
		tree.current_scene = fresh
	replaced.emit(fresh)
	queue_free()


## Only the current room runs: enemies, turrets and timed hazards in rooms you haven't
## reached stay frozen, so every room starts the same way when you get there (the boss
## doesn't charge around - or shoot - while you're still two rooms back).
func _activate_room(index: int) -> void:
	room_changed.emit()
	for i in rooms.size():
		rooms[i].process_mode = Node.PROCESS_MODE_INHERIT if i == index else Node.PROCESS_MODE_DISABLED


func _place_players() -> void:
	for player in players:
		var at := rooms[room_index].spawn_point(player.player_id)
		if rooms[room_index].starting_hair.size() == 2:
			player.set_hair(rooms[room_index].starting_hair[player.player_id - 1])
		player.respawn_at(at)


## A golden hair clip was touched: it counts once this room is cleared.
func found_clip(clip: HairClip) -> void:
	var key := clip.clip_key()
	if not key in _room_clips:
		_room_clips.append(key)
	show_banner("Golden hair clip!", 1.2)


func _on_room_cleared(room: Room) -> void:
	if _busy or room != rooms[room_index]:
		return
	_busy = true
	# Room replays leave chapter records alone, clips included.
	if not room_replay:
		Progress.record_clips(_room_clips)
	_room_clips.clear()
	Telemetry.log_event("room_clear", self, {"room_time": snappedf(level_time - _room_t0, 0.01)})
	for player in players:
		player.set_frozen(true)
	if room_replay:
		Sound.play("room_clear", 0.0)
		get_tree().paused = true
		_show_clear(false).chosen.connect(_on_menu_chosen)
		return

	if room_index == rooms.size() - 1:
		Sound.play("level_clear", 0.0)
		_on_level_cleared()
		return
	Sound.play("room_clear", 0.0)

	room_index += 1
	var pan := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(camera, "position", rooms[room_index].position, 0.7)
	pan.parallel().tween_property(camera, "zoom", Vector2.ONE * room_scale(rooms[room_index]), 0.7)
	pan.parallel().tween_property(camera, "offset", _camera_offset(rooms[room_index]), 0.7)
	await pan.finished
	_activate_room(room_index)
	_place_players()
	for player in players:
		player.set_frozen(false)
	_log_room_start(false)
	_busy = false


func _log_room_start(restarted: bool) -> void:
	_room_t0 = level_time
	_room_clips.clear()
	# Every room is a checkpoint: Continue resumes here.
	if not room_replay:
		Progress.record_checkpoint(Progress.index_of(scene_file_path), room_index)
	Telemetry.log_event("room_start", self, {"restart": restarted,
		"pair": [Player.HAIR_INFO[players[0].hair].name, Player.HAIR_INFO[players[1].hair].name]})


## Last room cleared: record the time, play the clear scene, then keep the flow going.
func _on_level_cleared() -> void:
	var index := Progress.index_of(scene_file_path)
	var new_best := Progress.record_clear(index, level_time, deaths)
	if index >= 0:
		Progress.record_checkpoint(index + 1, 0)
	# Nothing behind the paper goes on shooting or whirring.
	rooms[room_index].process_mode = Node.PROCESS_MODE_DISABLED
	_show_clear(new_best).finished.connect(_after_clear)


func _show_clear(new_best: bool) -> ClearScene:
	clear_scene = ClearScene.new()
	clear_scene.chapter = maxi(Progress.index_of(scene_file_path), 0)
	clear_scene.time_text = Progress.format_time(level_time)
	clear_scene.new_best = new_best
	clear_scene.replay = room_replay
	_overlay("Clear", clear_scene)
	return clear_scene


## A full-screen layer above the HUD that keeps running while the game is paused.
func _overlay(layer_name: String, content: Control) -> void:
	var overlay := CanvasLayer.new()
	overlay.name = layer_name
	overlay.layer = 30
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.add_child(content)
	add_child(overlay)


func _after_clear() -> void:
	# Only the running game moves on; a level embedded elsewhere (tests) stays put.
	if get_tree().current_scene != self:
		return
	if ending_text != "":
		_play_ending()
	elif next_level != "" and ResourceLoader.exists(next_level) and Progress.is_unlocked(Progress.index_of(next_level)):
		get_tree().change_scene_to_file(next_level)
	else:
		_on_menu_chosen("map")


## Every finale clear ends with the CG (Esc skips it), then the chapter map.
func _play_ending() -> void:
	Progress.mark_ending_seen()
	get_tree().paused = true
	ending_cutscene = Ending.new()
	ending_cutscene.finished.connect(func(): _on_menu_chosen("map"))
	_overlay("EndingCG", ending_cutscene)


## Show a banner on the level that `node` lives in (does nothing outside a level).
static func banner_for(node: Node, text: String, seconds := 2.0) -> void:
	var n := node
	while n and not (n is Level):
		n = n.get_parent()
	if n:
		(n as Level).show_banner(text, seconds)


## A big red "!" pops up at the top of the screen: robots are coming (no words needed).
static func alert_for(node: Node) -> void:
	var n := node
	while n and not (n is Level):
		n = n.get_parent()
	if n:
		(n as Level).show_alert()


const ALERT := preload("res://assets/art/ui/alert.png")


func show_alert() -> void:
	var pop := Sprite2D.new()
	pop.texture = ALERT
	pop.position = Vector2(640, Hud.HEADER_HEIGHT + 160)
	pop.scale = Vector2.ONE * 0.2
	pop.name = "Alert"
	$UI.add_child(pop)
	var tw := pop.create_tween()
	tw.tween_property(pop, "scale", Vector2.ONE * 0.95, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pop, "rotation", 0.12, 0.08)
	tw.tween_property(pop, "rotation", -0.12, 0.12)
	tw.tween_property(pop, "rotation", 0.0, 0.08)
	tw.tween_interval(0.7)
	tw.tween_property(pop, "modulate:a", 0.0, 0.35)
	tw.tween_callback(pop.queue_free)


func flash_screen(alpha: float, color := Color.WHITE) -> void:
	flash.color = Color(color, alpha)
	# Keeps fading while the death popup has the game paused.
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(flash, "color:a", 0.0, 0.4)


func show_banner(text: String, hide_after := 2.0) -> void:
	if _banner_tween:
		_banner_tween.kill()
	banner.text = text
	banner.modulate.a = 1.0
	if hide_after > 0.0:
		_banner_tween = create_tween()
		_banner_tween.tween_interval(hide_after)
		_banner_tween.tween_property(banner, "modulate:a", 0.0, 0.5)
