extends PlayBot
## Every room restart must restore both players to safe authored ground, including
## the finale's timed flat iron. Uses an isolated test save.

func _run() -> void:
	for chapter in Progress.LEVELS:
		var scene: PackedScene = load(chapter.path)
		var probe: Level = scene.instantiate()
		var count := probe.get_node("Rooms").get_child_count()
		probe.free()
		for index in count:
			await load_level(scene, index)
			var room := level.rooms[index]
			var label := "%s / %s" % [chapter.title, room.title]
			check(not room.has_node("StylingStation"), label + ": no extra spawn-point chair")
			var pair := [p1.hair, p2.hair]
			# A forced swap mid-room must not change the authored restart pair.
			p1.set_hair(pair[1])
			p2.set_hair(pair[0])
			level.restart_room()
			await _ticks(2)
			# Hunting robots go for idle friends on purpose; this is about the spawn spots.
			for node in level.rooms[index].get_children():
				if node is WaveArena and node.auto_start: node.scrap_all()
			# Wait beyond a complete hot-iron cycle; spawn invulnerability doesn't
			# protect against lethal hazard Areas or being embedded in a tower.
			await _ticks(240)
			check(p1.alive and p2.alive and level.deaths == 0 and not paused, label + ": checkpoint survives idle restart")
			check(p1.is_on_floor() and p2.is_on_floor() and p1.hair == pair[0] and p2.hair == pair[1], label + ": authored pair lands on safe ground")
	await _dye_sends_back_to_the_entry()
	await _shadows_come_back()
	finish()


## In every room with a dye pool: whoever falls in is back where they came in, safe to
## stand there, with the friend left alone. Jumping in is also the way back for a friend
## who crossed alone, so it has to work from either side, whatever the room looks like now.
func _dye_sends_back_to_the_entry() -> void:
	var pools := 0
	for chapter in Progress.LEVELS:
		var scene: PackedScene = load(chapter.path)
		var probe: Level = scene.instantiate()
		var wet := []
		for room in probe.get_node("Rooms").get_children():
			if room.has_node("DyePool"): wet.append(room.get_index())
		probe.free()
		for index in wet:
			pools += 1
			await load_level(scene, index)
			var room := level.rooms[index]
			var label := "%s / %s" % [chapter.title, room.title]
			# Robots that hunt the friends would shove them about: this check is about the dye.
			for node in room.get_children():
				if node is WaveArena: node.scrap_all()
			await _ticks(30)
			# Every lever pulled: moved steps and carts must not block the entry.
			for node in room.get_children():
				if node is Lever: node.interact(p1)
			await _ticks(60)
			var pool: Hazard = room.get_node("DyePool")
			for who: Player in [p1, p2]:
				var mate := who.teammate()
				var mate_at := mate.global_position
				var hearts := who.hp
				who.global_position = pool.global_position + Vector2(pool.size.x - 30.0, 10.0)
				await wait_until(func(): return who.hp < hearts, 30)
				check(absf(who.global_position.x - room.spawn_point(who.player_id).x) < 4.0, "%s: dye puts friend %d back at the entry" % [label, who.player_id])
				await _ticks(240)
				check(who.alive and who.is_on_floor() and who.hp == hearts - 1, "%s: friend %d can stand there, one heart down" % [label, who.player_id])
				check(mate.global_position.distance_to(mate_at) < 4.0, label + ": the other friend isn't moved")
	check(pools == 7, "seven rooms have a dye pool")


## A where-to-stand shadow is shown once per save, but trying the room again (restart
## after a death) shows it again, and so does falling in the dye, for that friend only.
func _shadows_come_back() -> void:
	var scene: PackedScene = load("res://scenes/levels/level_02.tscn")
	var marks := func() -> Array: return get_nodes_in_group("stand_marks").filter(func(m): return m.get_parent() == level.rooms[0])
	await load_level(scene, 0)
	var all: Array = marks.call()
	check(all.size() >= 2, "chapter 2 room 1 has where-to-stand shadows")
	for m in all:
		Progress.mark_stand_seen(m.key)
	await load_level(scene, 0)
	check(marks.call().all(func(m): return m._seen), "a fresh visit keeps shadows already seen in this save hidden")
	level.restart_room()
	await _ticks(20)
	check(level.retrying and marks.call().all(func(m): return not m._seen), "restarting the room shows its shadows again")
	await load_level(scene, 0)
	level._on_player_dunked(p2)
	var back: Array = marks.call().filter(func(m): return not m._seen)
	check(not back.is_empty() and back.all(func(m): return m.hair == p2.hair), "falling in the dye shows that friend's shadows again")

