extends SceneTree
## Real mouse hits on the chapter pictures, followed by overlay round-trips.
var passed := 0
var failed := 0
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	Progress.save_path = "user://test_map_selection.cfg"
	# Save slots live in their own test folder, never the player's.
	Progress.slot_dir = "user://test_map_selection_slots/"
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	Progress.reset()
	for i in 4: Progress.record_clear(i,60.0,0)
	var menu: MainMenu = load(Progress.MAIN_MENU).instantiate()
	root.add_child(menu)
	current_scene = menu
	menu._open_chapters()
	await frames(8)
	# The corners of each picture count too, not only its middle.
	var points := [Vector2(110,470),Vector2(700,520),Vector2(960,540),Vector2(1330,250)]
	for i in 4:
		var at: Vector2 = menu._map_view.canvas.get_global_transform() * points[i]
		await point(at)
		check(menu._selected_chapter == i and menu._map_view._ringed() == i, "stage %d: pointing at the picture rings it" % [i+1])
		menu._toggle_controls()
		await frames(4)
		menu._controls.dismiss()
		await frames(6)
		check(menu._selected_chapter == i, "stage %d: closing help preserves the selected destination" % [i+1])
		menu._opening_button.pressed.emit()
		await frames(4)
		menu._close_collection()
		await frames(6)
		check(menu._selected_chapter == i and menu._map_view.here == 3, "stage %d: Story round-trip preserves the destination and where the friends stand" % [i+1])
	menu.queue_free()
	await frames(5)
	for i in 4:
		menu = load(Progress.MAIN_MENU).instantiate()
		root.add_child(menu)
		current_scene = menu
		menu._open_chapters()
		await frames(6)
		await click(menu._map_view.canvas.get_global_transform() * points[i])
		check(current_scene == menu and menu._map_view.going == i, "stage %d: one click sends the friends running" % [i+1])
		# Odd chapters watch the run, even ones click again to skip it.
		if i % 2 == 1: await click(menu._map_view.canvas.get_global_transform() * points[i])
		for f in 600:
			if current_scene is Level: break
			await process_frame
		check(current_scene is Level and current_scene.scene_file_path == Progress.LEVELS[i].path, "stage %d: the chapter starts when they arrive" % [i+1])
		current_scene.queue_free()
		await frames(5)
	Progress.reset()
	menu = load(Progress.MAIN_MENU).instantiate()
	root.add_child(menu)
	current_scene = menu
	menu._open_chapters()
	await frames(6)
	for i in range(1,4):
		await click(menu._map_view.canvas.get_global_transform() * points[i])
		check(menu._selected_chapter == 0 and menu._map_view.toast.visible, "stage %d: expanded mouse region still respects progression locks" % [i+1])
	menu.queue_free()
	await frames(5)
	Progress.reset()
	print("Results: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)
func point(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	Input.parse_input_event(motion)
	await frames(3)
func click(at: Vector2) -> void:
	await point(at)
	var e := InputEventMouseButton.new()
	e.position = root.get_final_transform() * at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	Input.parse_input_event(e)
	await frames(3)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(6)
func frames(count: int) -> void:
	for i in count: await process_frame
func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("ok " if ok else "FAIL ",label)
