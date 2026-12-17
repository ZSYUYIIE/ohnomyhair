extends SceneTree
## Renderer test: fitted paper layouts, real mouse hits, focus, locks and HUD clearance.
var passed := 0
var failed := 0
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	Progress.save_path = "user://test_ui_layout.cfg"
	# Save slots live in their own test folder, never the player's.
	Progress.slot_dir = "user://test_ui_layout_slots/"
	for slot in Progress.SLOT_COUNT: Progress.delete_slot(slot)
	Progress.reset()
	for i in 4: Progress.record_clear(i,655.2,123)
	DirAccess.make_dir_recursive_absolute("res://.godot/ui-layout")
	for dimensions in [Vector2i(1280,720),Vector2i(2560,1080),Vector2i(1080,2340)]:
		DisplayServer.window_set_size(dimensions)
		var menu: MainMenu = load(Progress.MAIN_MENU).instantiate()
		root.add_child(menu)
		await settle()
		var tag := "%dx%d" % [dimensions.x,dimensions.y]
		var screen := root.get_visible_rect()
		check(root.gui_get_focus_owner() == menu._start_button,tag+": title has initial focus")
		check(screen.encloses(menu._start_button.get_global_rect()),tag+": PLAY stays visible")
		await shot(tag+"-title")
		menu._toggle_controls()
		await settle()
		await shot(tag+"-about")
		menu._controls.dismiss()
		await settle()
		menu._open_chapters()
		await settle()
		for chapter in 4:
			await point(menu._play_buttons[chapter].get_global_rect().get_center())
			check(menu._selected_chapter == chapter and menu._map_view._ringed() == chapter,tag+": selection and yellow loop agree")
			check(root.gui_get_focus_owner() == menu._play_buttons[chapter],tag+": the mouse takes keyboard focus along")
			check(menu._map_title.visible and screen.encloses(menu._map_title.get_global_rect()),tag+": the chapter name fits")
			check(menu._map_title.text == Progress.LEVELS[chapter].title,tag+": the pointed chapter is named")
			await shot(tag+"-chapter-%d" % chapter)
		await point(Vector2(screen.size.x*0.5,screen.size.y-2))
		check(menu._map_view._ringed() == -1 and not menu._map_title.visible,tag+": no loop or name while nothing is pointed at")
		var canvas: Control = menu._map_view.canvas
		check(is_equal_approx(canvas.scale.x,canvas.scale.y) and screen.encloses(canvas.get_global_rect()),tag+": artwork and hit regions fit together")
		menu._opening_button.pressed.emit()
		await settle()
		check(root.gui_get_focus_owner() in menu._collection_buttons,tag+": story modal takes focus")
		menu._close_collection()
		await settle()
		check(menu._selected_chapter == 3 and root.gui_get_focus_owner() != null,tag+": closing story restores selection and focus")
		menu.queue_free()
		await settle()
		for entry in Progress.LEVELS:
			var level: Level = load(entry.path).instantiate()
			root.add_child(level)
			for player in level.players: player.set_frozen(true)
			await settle()
			for room in level.rooms:
				level.room_index = level.rooms.find(room)
				for player in level.players:
					player.global_position = room.spawn_point(player.player_id)
				level.room_changed.emit()
				level.camera.position = room.position
				level.camera.force_update_scroll()
				await settle()
				var transform := room.get_global_transform_with_canvas()
				var top := transform * Vector2.ZERO
				var bottom := transform * (room as Room).view_size
				check(top.y >= Hud.HEADER_HEIGHT-1 and bottom.y <= screen.size.y+1,tag+": room fits below header without bottom strip")
				await shot(tag+"-"+entry.id+"-room-"+str(level.room_index))
			await shot(tag+"-"+entry.id+"-hud")
			level.queue_free()
			await settle()
	DisplayServer.window_set_size(Vector2i(1280,720))
	var story := Control.new()
	story.set_script(load("res://scenes/ui/storyboard_cutscene.gd"))
	story.shots = load("res://scenes/ui/opening_cutscene.gd").SHOTS
	root.add_child(story)
	await settle()
	story.set_process(false)
	story._image.modulate.a = 1.0
	check(story._subtitle.position.y-story._image.get_rect().end.y <= 20,"CG caption follows the actual illustration")
	check(story.get("_counter") == null,"CG has no page counter")
	await shot("1280x720-opening")
	story.queue_free()
	await settle()
	Progress.reset()
	var locked: MainMenu = load(Progress.MAIN_MENU).instantiate()
	root.add_child(locked)
	locked._open_chapters()
	await settle()
	for chapter in range(1,4):
		await click(locked._map_view.hit_areas[chapter].get_global_rect().get_center())
		check(locked._selected_chapter == 0 and locked._map_view.toast.visible,"locked stop explains prerequisite and preserves selection")
	locked.queue_free()
	await settle()
	Progress.reset()
	print("Results: %d passed, %d failed" % [passed,failed])
	quit(1 if failed else 0)
func settle() -> void:
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
func point(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform()*at
	Input.parse_input_event(motion)
	await settle()
func click(at: Vector2) -> void:
	await point(at)
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform()*at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	Input.parse_input_event(event)
	await settle()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await settle()
func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/ui-layout/"+label+".png")
func check(ok: bool, label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("ok " if ok else "FAIL ",label)
