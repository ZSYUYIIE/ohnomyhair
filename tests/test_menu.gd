extends SceneTree
## Main menu and saved progress: level 1 open, later levels locked until the one before
## is cleared, best time shown, Play loads the level, the pause menu's Map returns here.
## Run: godot --headless --path . --script res://tests/test_menu.gd

const MenuScene := preload("res://scenes/ui/main_menu.tscn")

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Progress.save_path = "user://test_menu_progress.cfg"
	# Save slots live in their own test folder, never the player's.
	Progress.slot_dir = "user://test_menu_progress_slots/"
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	_legacy_save()
	Progress.reset()

	var menu: MainMenu = await _open_menu()
	check(menu._menu_buttons.all(func(b): return b.text != "Style Lab"), "retired prototype is absent from the playable menu")
	check(not menu._chapters.visible and root.gui_get_focus_owner() == menu._start_button, "illustrated cover starts with focus on Start Game")
	check(menu._chapter_name(3) == "???", "Salon Map keeps the final stage a mystery")
	check(not menu._play_buttons[0].disabled, "level 1 is always unlocked")
	check(menu._play_buttons[1].disabled and menu._play_buttons[2].disabled and menu._play_buttons[3].disabled, "chapters 2, 3 and 4 start locked")
	check(root.get_visible_rect().encloses(menu._controls_button.get_global_rect()), "title screen actions fit inside the viewport")
	check(menu._menu_buttons.size() == 4 and menu._menu_buttons[3].name == "Quit", "title offers New Game, Continue, About and a desktop Quit")
	check(menu._continue_button.disabled and menu._continue_button.focus_mode == Control.FOCUS_NONE, "Continue is greyed out and skipped until there is a save")
	var painted := Rect2(menu.START_RECT.position * menu.size.x / 1672.0, menu.START_RECT.size * menu.size.x / 1672.0)
	check(menu._start_button.position.distance_to(painted.position) < 2.0, "Start Game sits on its painted pill")
	await _key(KEY_ESCAPE)
	await _frames(2)
	check(menu._quit_confirm.visible and root.gui_get_focus_owner() == menu._quit_stay, "Esc on the title asks before quitting, focused on Stay")
	for i in 3:
		await _key(KEY_TAB)
		check(menu._quit_confirm.is_ancestor_of(root.gui_get_focus_owner()), "quit prompt keeps keyboard focus inside (%d)" % i)
	await _key(KEY_ESCAPE)
	await _frames(2)
	check(not menu._quit_confirm.visible and root.gui_get_focus_owner() == menu._start_button, "Esc again stays on the title")
	menu._menu_buttons[3].grab_focus()
	menu._menu_buttons[3].pressed.emit()
	await _frames(2)
	menu._quit_stay.pressed.emit()
	await _frames(2)
	check(not menu._quit_confirm.visible and root.gui_get_focus_owner() == menu._menu_buttons[3], "Stay returns focus to the Quit button")
	menu._start_button.grab_focus()
	menu._open_chapters()
	await _frames(4)
	check(menu._chapters.visible and root.gui_get_focus_owner() == menu._play_buttons[0], "chapter sheet opens with focus on the latest playable chapter")
	menu._play_buttons[0].grab_focus()
	await _frames(2)
	check(current_scene == menu and menu._selected_chapter == 0 and menu._map_view.going == -1, "pointing at a map stop doesn't start the game")
	menu._play_buttons[0].pressed.emit()
	await _frames(2)
	check(current_scene == menu and menu._map_view.going == 0, "choosing a stop sends the friends there first")
	menu._toggle_controls()
	await _frames(3)
	check(menu._map_view.going == -1, "opening help calls the run off")
	menu._controls.dismiss()
	await _frames(5)
	menu._select_chapter(3)
	check(menu._selected_chapter == 0, "locked map stages cannot change the selected destination")
	for i in 5:
		await _key(KEY_TAB)
		check(menu._chapters.is_ancestor_of(root.gui_get_focus_owner()), "chapter sheet keeps keyboard focus inside (%d)" % i)
	await _key(KEY_ESCAPE)
	check(not menu._chapters.visible and root.gui_get_focus_owner() == menu._chapters_button, "Esc returns from chapters to its cover button")
	menu._open_chapters()
	await _frames(3)
	menu._chapter_back.pressed.emit()
	await _frames(3)
	check(not menu._chapters.visible and root.gui_get_focus_owner() == menu._chapters_button, "chapter Back button also restores cover focus")
	menu._toggle_controls()
	await _frames(5)
	check(menu._controls.visible and menu._controls.is_ancestor_of(root.gui_get_focus_owner()), "help opens with keyboard focus inside the overlay")
	check(menu._controls.size == menu.size, "help overlay fills the screen and centers its panel")
	check(menu._controls.tab == 0 and menu._controls.PAGES == ["Controls", "Combos", "Credits"], "About opens on the keys, with three pages")
	await _key(KEY_RIGHT)
	await _frames(2)
	check(menu._controls.tab == 1 and menu._controls._combos.visible, "the right arrow turns to the acted-out combos")
	await _key(KEY_LEFT)
	await _frames(2)
	check(menu._controls.tab == 0 and not menu._controls._combos.visible, "and the left arrow back to the keys")
	for i in 6:
		await _key(KEY_TAB)
		check(menu._controls.is_ancestor_of(root.gui_get_focus_owner()), "Tab stays inside help (%d)" % i)
	await _key(KEY_ESCAPE)
	check(not menu._controls.visible and root.gui_get_focus_owner() == menu._controls_button, "Esc closes help and returns focus to its opener")
	menu.play(1)
	await _frames(3)
	check(current_scene == menu, "locked chapters cannot be launched")
	await _key(KEY_ENTER)
	check(menu._controls.visible, "Enter opens help using the restored keyboard focus")
	await _key(KEY_ESCAPE)
	menu.queue_free()
	await _frames(3)
	check(not Progress.is_unlocked(-1) and not Progress.is_unlocked(Progress.LEVELS.size()), "invalid chapter indices never unlock")
	Progress.record_clear(2, 40.0, 0)
	Progress.record_clear(3, 50.0, 0)
	menu = await _open_menu()
	check(menu._play_buttons[3].disabled, "a saved chapter-3 clear cannot unlock chapter 4 while earlier chapters are missing")
	check(root.gui_get_focus_owner() == menu._start_button and menu._latest_unlocked() == 0, "out-of-order saves keep Continue on the first playable chapter")
	menu.play(3)
	await _frames(3)
	check(current_scene == menu, "chapter 4 cannot launch from an out-of-order save")
	Progress.record_clear(0, 30.0, 0)
	check(not Progress.is_unlocked(3), "chapter 4 stays locked until chapter 2 is cleared too")
	Progress.record_clear(1, 35.0, 0)
	check(Progress.is_unlocked(3) and Progress.best_time(3) == 50.0, "clearing every earlier chapter unlocks chapter 4 and preserves existing records")
	menu.queue_free()
	await _frames(3)
	Progress.reset()

	check(Progress.record_clear(0, 83.4, 2), "first clear is a new best")
	check(not Progress.record_clear(0, 90.0, 1), "a slower clear isn't a new best time")
	check(is_equal_approx(Progress.best_time(0), 83.4) and Progress.best_deaths(0) == 1, "best time and fewest deaths are kept separately")
	check(Progress.format_time(83.4) == "1:23.4", "times read as m:ss.s")

	menu = await _open_menu()
	check(not menu._play_buttons[1].disabled and menu._play_buttons[2].disabled, "clearing level 1 unlocks level 2 only")
	check(get_root().gui_get_focus_owner() == menu._start_button and menu._latest_unlocked() == 1, "Start Game remembers the furthest unlocked level")
	menu._enter_game()
	await _frames(3)
	check(current_scene == menu and menu._chapters.visible, "existing saves go straight to the map without repeating the intro")
	menu = current_scene
	check(menu._chapters.visible and menu._selected_chapter == 1 and menu._map_title.text == Progress.LEVELS[1].title, "Start Game opens the shared map at the current chapter")
	check(menu._map_view.here == 1, "the friends stand at the current chapter")
	menu._play_buttons[1].pressed.emit()
	for i in 240:
		if current_scene is Level: break
		await process_frame
	check(current_scene is Level and current_scene.scene_file_path.ends_with("level_02.tscn"), "choosing a chapter loads its level once the friends arrive")

	# Regression (playtest 4): restarting while the level is the current scene - as in
	# real play - lost track of the current scene (get_tree() after leaving the tree).
	var old_level: Level = current_scene
	old_level.restart_room()
	await _frames(10)
	check(current_scene is Level and current_scene != old_level and is_instance_valid(current_scene), "restarting a room keeps the fresh level as the current scene")
	# Playtest 4 screenshot: after a restart, going on to the next level left the old level running under
	# the new one (two levels, two HUDs on screen). Exactly one level must remain.
	Progress.record_clear(1, 60.0, 0)
	(current_scene as Level)._after_clear()
	await _frames(10)
	var levels := root.get_children().filter(func(n): return n is Level)
	check(levels.size() == 1 and current_scene == levels[0] and current_scene.scene_file_path.ends_with("level_03.tscn"), "after a restart, the next level replaces the level instead of stacking a second one")

	var level: Level = current_scene
	await _key(KEY_ESCAPE)
	check(paused and level.menu.is_open(), "Esc opens the pause menu")
	level.menu.press("How to play")
	await _frames(5)
	check(paused and level.menu._guide.visible and not level.menu._panel.visible, "pause help keeps gameplay paused")
	check(level.menu._guide.pair == [level.players[0].hair, level.players[1].hair], "pause help shows the keys for the haircuts worn right now")
	await _key(KEY_ESCAPE)
	check(paused and not level.menu._guide.visible and level.menu._panel.visible, "Esc from help returns to pause without resuming gameplay")
	await _key(KEY_ESCAPE)
	check(not paused and not level.menu.is_open(), "Esc again resumes gameplay")
	await _key(KEY_ESCAPE, false)
	check(paused and level.menu.is_open(), "logical Esc also pauses without a physical scan code")
	await _key(KEY_ESCAPE, false)
	check(not paused and not level.menu.is_open(), "logical Esc resumes without a physical scan code")
	level.menu.show_death()
	paused = true
	await _frames(5)
	await _key(KEY_ESCAPE)
	check(paused and level.menu.is_open(), "Esc cannot dismiss a death screen")
	# Playtest 5: R restarts straight from the death popup (no mouse needed) ...
	await _key(KEY_R)
	await _frames(5)
	check(not paused and current_scene is Level and current_scene != level and is_instance_valid(current_scene), "R on the death popup restarts the room")
	level = current_scene
	# ... and from the pause menu.
	await _key(KEY_ESCAPE)
	check(paused and level.menu.is_open(), "(pause menu open)")
	await _key(KEY_R)
	await _frames(5)
	check(not paused and current_scene is Level and current_scene != level, "R on the pause menu restarts the room")
	level = current_scene
	level.menu.show_pause()
	level.menu.press("Map")
	await _frames(10)
	check(current_scene is MainMenu and current_scene._chapters.visible, "the pause menu's Map opens the chapter map")
	current_scene._chapter_back.pressed.emit()
	await _frames(3)
	check(not current_scene._chapters.visible, "and its arrow leads on to the main page")
	current_scene.queue_free()
	await _frames(3)
	for entry in Progress.LEVELS:
		var probe: Level = load(entry.path).instantiate()
		root.add_child(probe)
		current_scene = probe
		await _frames(5)
		var hud: Hud = probe.get_children().filter(func(n): return n is Hud)[0]
		var header_bottom: float = Hud.HEADER_HEIGHT
		for room in probe.rooms:
			probe.room_index = probe.rooms.find(room)
			probe._fit_camera(room)
			probe.camera.position = room.position
			probe.camera.force_update_scroll()
			await _frames(3)
			var screen := room.get_global_transform_with_canvas()
			var top_left := screen * Vector2.ZERO
			var bottom_right := screen * (room as Room).view_size
			check(top_left.x >= 0 and top_left.y >= header_bottom - 1 and bottom_right.x <= root.get_visible_rect().size.x + 1 and bottom_right.y <= root.get_visible_rect().size.y + 1, "%s / %s: entire room stays visible below the paper header" % [entry.title, room.title])
		probe.queue_free()
		await _frames(3)

	await _clear_goes_straight_on()
	_exit_door_keeps_its_shape()
	await _save_slots()

	Progress.reset()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _legacy_save() -> void:
	var legacy := ConfigFile.new()
	for i in 4:
		legacy.set_value("level_%d" % (i + 1), "best_time", 60.0 + i)
		legacy.set_value("level_%d" % (i + 1), "best_deaths", i)
	legacy.save(Progress.save_path)
	check(Progress.is_cleared(0) and Progress.best_time(2) == 62.0, "legacy save preserves the first three chapter records")
	check(Progress.LEVELS.size() == 4 and Progress.LEVELS[3].id == "the_barber", "campaign follows the two friends through four chapters")
	check(Progress.is_unlocked(3) and not Progress.is_unlocked(4), "original save unlocks the finale after the original three chapters")
	check(Progress.best_time(3) == 63.0 and Progress.best_deaths(3) == 3, "old boss records remain attached to the finale")
	var saved := ConfigFile.new()
	saved.load(Progress.save_path)
	check(saved.get_value("save", "version", 0) == Progress.SAVE_VERSION and not saved.has_section("level_4"), "migration persists its version and removes ambiguous positional records")
	check(Progress.best_time(3) == 63.0, "reloading a migrated save preserves its records")
	# Expansion saves already use IDs. Removed chapter records must not become
	# a finale clear or a prerequisite for the restored four-chapter route.
	saved.erase_section("the_barber")
	saved.set_value("perm_day", "best_time", 12.0)
	saved.set_value("extensions", "best_time", 13.0)
	saved.save(Progress.save_path)
	check(Progress.is_unlocked(3) and not Progress.is_cleared(3), "expansion chapter records neither gate nor clear the finale")


## Playtest 5: the results popup between levels broke the flow. Clearing a level plays a
## short scene and loads the next level by itself; the last one plays the ending and
## returns to the map.
func _clear_goes_straight_on() -> void:
	Progress.reset()
	var level: Level = load(Progress.LEVELS[0].path).instantiate()
	root.add_child(level)
	current_scene = level
	await _frames(5)
	level.room_index = level.rooms.size() - 1
	level._on_room_cleared(level.rooms[level.room_index])
	await _frames(3)
	check(is_instance_valid(level.clear_scene) and level.clear_scene.chapter == 0 and not level.menu.is_open(), "a level clear plays the chapter's own clear scene, no popup")
	await _key(KEY_SPACE)
	check(is_instance_valid(level) and not level.clear_scene._done, "a key still mashed from the level doesn't skip it")
	await create_timer(ClearScene.SECONDS + 0.5).timeout
	await _frames(5)
	check(current_scene is Level and current_scene.scene_file_path == Progress.LEVELS[1].path and not paused, "then the next level starts by itself")
	check(root.get_children().filter(func(n): return n is Level).size() == 1, "and the cleared level is gone")
	current_scene.queue_free()
	await _frames(3)

	for i in Progress.LEVELS.size() - 1:
		Progress.record_clear(i, 60.0, 0)
	level = load(Progress.LEVELS[-1].path).instantiate()
	root.add_child(level)
	current_scene = level
	await _frames(5)
	level.room_index = level.rooms.size() - 1
	level._on_room_cleared(level.rooms[level.room_index])
	level.clear_scene._t = ClearScene.INPUT_GRACE
	await _key(KEY_SPACE)
	await _frames(5)
	check(current_scene == level and paused and is_instance_valid(level.ending_cutscene), "the final level goes on to its ending (any key skips the clear scene)")
	level.ending_cutscene._elapsed = 0.4
	level.ending_cutscene._try_skip()
	await _frames(3)
	check(current_scene is MainMenu and current_scene._chapters.visible and not paused, "the ending leads back to the chapter map")
	current_scene.queue_free()
	await _frames(3)


## Playtest 5: L2's 4x2 exit squashed the door picture. The door keeps its 2:3 shape.
func _exit_door_keeps_its_shape() -> void:
	var exit: RoomExit = load("res://scenes/props/room_exit.tscn").instantiate()
	for size in [Vector2(128, 64), Vector2(64, 96), Vector2(64, 160)]:
		exit.size = size
		var door := exit.door_rect()
		check(absf(door.size.x / door.size.y - 2.0 / 3.0) < 0.01 and Rect2(Vector2.ZERO, size).encloses(door) and is_equal_approx(door.end.y, size.y), "exit %s: door stays 2:3, inside the exit, on the floor" % size)
	exit.free()


## Three save slots: New Game fills empty ones, then replaces the least recently played
## one only after a confirm; Continue lists the slots and resumes the room checkpoint.
func _save_slots() -> void:
	var test_path := Progress.save_path
	Progress.legacy_path = "user://test_menu_legacy.cfg"
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	Progress.active_slot = -1
	check(not Progress.has_any_slot() and Progress.slot_for_new_game() == 0, "slots: a fresh install starts New Game in slot 1")
	var stamps := [3000, 1000, 2000]
	for slot in Progress.SLOT_COUNT:
		Progress.start_new_game(slot)
		check(Progress.active_slot == slot and Progress.save_path == Progress.slot_path(slot), "slots: New Game uses slot %d" % (slot + 1))
		var cfg := ConfigFile.new()
		cfg.load(Progress.slot_path(slot))
		cfg.set_value("slot", "last_played", stamps[slot])
		cfg.save(Progress.slot_path(slot))
	check(Progress.slot_for_new_game() == 1 and Progress.lru_slot() == 1, "slots: with all three full, New Game targets the least recently played")
	check(Progress.most_recent_slot() == 0, "slots: the most recent save is known for Continue")
	# Checkpoints and play time land in the active slot only.
	Progress.use_slot(2)
	Progress.record_clear(0, 61.0, 0)
	Progress.record_clear(1, 62.0, 0)
	Progress.add_play_time(125.0)
	Progress.record_checkpoint(2, 2)
	var info := Progress.slot_info(2)
	check(info.chapter == 2 and info.room == 2 and info.cleared == 2 and is_equal_approx(info.play_time, 125.0), "slots: room checkpoint, clears and play time are saved per slot")
	check(Progress.slot_info(0).cleared == 0, "slots: other saves are untouched")
	check(Progress.most_recent_slot() == 2, "slots: playing a save makes it the most recent")
	check(Progress.describe_checkpoint(info) == "Chapter 3 · Room 3" and Progress.format_date(0) == "--", "slots: the list reads chapter, room and date")

	# Title: Continue focused when saves exist; New Game asks before replacing slot 2.
	Progress.active_slot = -1
	Progress.save_path = Progress.legacy_path
	var menu: MainMenu = await _open_menu()
	check(Progress.active_slot == 2, "slots: the menu opens on the most recently played save")
	check(not menu._continue_button.disabled and root.gui_get_focus_owner() == menu._continue_button, "slots: Continue is focused when there is a save")
	menu._start_button.grab_focus()
	menu._start_button.pressed.emit()
	await _frames(3)
	check(menu._stack.size() == 1 and root.gui_get_focus_owner().name == "Keep", "slots: New Game with full slots asks first, focused on Keep it")
	await _key(KEY_ESCAPE)
	await _frames(3)
	check(menu._stack.is_empty() and root.gui_get_focus_owner() == menu._start_button and Progress.slot_info(1).last_played == 1000, "slots: Esc keeps every save and returns focus to New Game")
	menu._continue_button.pressed.emit()
	await _frames(3)
	check(menu._stack.size() == 1 and root.gui_get_focus_owner() == menu._slot_buttons[2], "slots: Continue lists the saves, focused on the latest")
	for i in 6:
		await _key(KEY_TAB)
		check(menu._stack.back().node.is_ancestor_of(root.gui_get_focus_owner()), "slots: keyboard focus stays in the save list (%d)" % i)
	menu._delete_buttons[0].pressed.emit()
	await _frames(3)
	check(menu._stack.size() == 2, "slots: Delete asks for confirmation on top of the list")
	menu._stack.back().node.find_child("Confirm", true, false).pressed.emit()
	await _frames(3)
	check(not Progress.slot_exists(0) and Progress.slot_exists(1) and menu._stack.size() == 1, "slots: confirmed delete removes only that save and reopens the list")
	menu._slot_buttons[2].pressed.emit()
	await _frames(10)
	check(current_scene is Level and current_scene.scene_file_path == Progress.LEVELS[2].path and (current_scene as Level).room_index == 2,
		"slots: Continue resumes the saved chapter at its room checkpoint")
	var level: Level = current_scene
	level._room_t0 = 0.0
	check(Progress.checkpoint().room == 2, "slots: resuming keeps the checkpoint")
	level.queue_free()
	await _frames(3)
	# New Game now has an empty slot (1) and uses it without asking.
	menu = await _open_menu()
	menu._start_button.pressed.emit()
	await _frames(3)
	check(Progress.active_slot == 0 and Progress.slot_info(0).cleared == 0, "slots: New Game takes the empty slot without a prompt")
	for node in root.get_children():
		if node != current_scene and (node is MainMenu or node is Level): node.queue_free()
	current_scene.queue_free()
	await _frames(3)
	# A pre-slot save becomes slot 1, resuming at its first unfinished chapter.
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	var legacy := ConfigFile.new()
	legacy.set_value("save", "version", Progress.SAVE_VERSION)
	legacy.set_value("fresh_cut", "best_time", 50.0)
	legacy.save(Progress.legacy_path)
	Progress.active_slot = -1
	Progress.save_path = Progress.legacy_path
	Progress.select_default_slot()
	check(Progress.active_slot == 0 and Progress.is_cleared(0) and Progress.checkpoint().chapter == 1, "slots: an old single save migrates into slot 1")
	check(not FileAccess.file_exists(Progress.legacy_path), "slots: the old file is set aside so it migrates once")
	DirAccess.remove_absolute(Progress.legacy_path.get_basename() + "_before_slots.cfg")
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	Progress.active_slot = -1
	Progress.save_path = test_path
	Progress.legacy_path = "user://progress.cfg"


func _open_menu() -> MainMenu:
	var menu: MainMenu = MenuScene.instantiate()
	root.add_child(menu)
	current_scene = menu
	await _frames(5)
	return menu


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(code: Key, physical := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code if physical else KEY_NONE
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await _frames(3)


func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("  ok   ", label)
	else:
		failed += 1
		print("  FAIL ", label)
