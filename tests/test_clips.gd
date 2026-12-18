extends PlayBot
## Golden hair clips: every clip in every chapter can be reached from the solid ground
## right under it (standing on it, or twin-tails launched off pompadour's head there),
## the chapter totals in Progress.LEVELS match the scenes, and a clip only counts once its
## room is cleared (a restart puts it back; room replays never record it).
## While Progress.CLIPS_ENABLED is off: no room has a clip and every total is 0.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_clips.gd


func _run() -> void:
	begin_counter_checks()  # exact moves: these test the clip spots, not a person's timing
	for chapter in Progress.LEVELS.size():
		var entry: Dictionary = Progress.LEVELS[chapter]
		await load_level(load(entry.path))
		var clips := get_nodes_in_group("hair_clips")
		check(clips.size() == Progress.clips_total(chapter), "%s: Progress lists %d clips, the scene has %d" % [entry.title, Progress.clips_total(chapter), clips.size()])
		var rooms_with_clip := {}
		for clip: HairClip in clips:
			rooms_with_clip[clip.get_parent().name] = rooms_with_clip.get(clip.get_parent().name, 0) + 1
			await _reach(clip)
		check(rooms_with_clip.values().all(func(n): return n == 1), "%s: at most one clip per room" % entry.title)
	if Progress.CLIPS_ENABLED:
		await _counts_on_clear()
	finish()


## Stand pompadour on the ground under the clip with twin-tails on his head; launch.
func _reach(clip: HairClip) -> void:
	var room: Room = clip.get_parent()
	var index := level.rooms.find(room)
	level.room_index = index
	level._activate_room(index)
	level.camera.position = room.position
	await _ticks(2)
	var hit := root.world_2d.direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(
		clip.global_position, clip.global_position + Vector2(0, 900), Layers.WORLD | Layers.PLATFORMS))
	var label := "%s / %s" % [level.level_title, room.title]
	if hit.is_empty():
		check(false, label + ": the clip hangs over solid ground")
		return
	var floor_y: float = hit.position.y
	p2.respawn_at(Vector2(clip.global_position.x, floor_y - Player.HALF_SIZE.y))
	p1.respawn_at(Vector2(clip.global_position.x, floor_y - Player.HALF_SIZE.y * 3.0 - 2.0))
	await _ticks(25)
	if not clip.is_taken():
		await tap(p2, "skill")
		await wait_until(func(): return clip.is_taken(), 90)
	check(clip.is_taken(), label + ": the golden clip is reachable from the ground under it (%.0f px up)" % (floor_y - clip.global_position.y))
	await _ticks(30)


func _counts_on_clear() -> void:
	Progress.reset()
	await load_level(load(Progress.LEVELS[0].path))
	var clip: HairClip = level.rooms[0].get_node("HairClip")
	var key := clip.clip_key()
	check(key == "fresh_cut/Room1" and not Progress.has_clip(key), "clips: keys name chapter and room; none found yet")
	p1.respawn_at(clip.global_position)
	await wait_until(func(): return clip.is_taken(), 30)
	check(clip.is_taken() and not Progress.has_clip(key), "clips: picking one up doesn't save it yet")
	level.restart_room()
	await _ticks(20)
	check(not Progress.has_clip(key) and not (level.rooms[0].get_node("HairClip") as HairClip).is_taken(), "clips: a restart puts the clip back unsaved")
	clip = level.rooms[0].get_node("HairClip")
	p1.respawn_at(clip.global_position)
	await wait_until(func(): return clip.is_taken(), 30)
	level._on_room_cleared(level.rooms[0])
	check(Progress.has_clip(key) and Progress.clips_found(0) == 1, "clips: clearing the room saves the clip")
	await _ticks(90)
	Progress.reset()
	await load_level(load(Progress.LEVELS[0].path))
	level.room_replay = true
	clip = level.rooms[0].get_node("HairClip")
	p1.respawn_at(clip.global_position)
	await wait_until(func(): return clip.is_taken(), 30)
	level._on_room_cleared(level.rooms[0])
	check(not Progress.has_clip(key), "clips: room replays keep chapter records (and clips) unchanged")
	get_root().get_tree().paused = false
	Progress.reset()
