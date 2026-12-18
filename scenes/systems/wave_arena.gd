class_name WaveArena
extends Node2D
## Robots arrive in batches. Each wave drops clipper bots through ceiling vents (a vent
## flashes and sheds dust first) and can wake up sleeping hazards in the room - scissor
## dispensers, hot irons. When every robot of a wave is scrapped, the next one comes after
## a short breather. After the last wave the hazards switch off, `cleared` fires (wire it
## to a door) and growth tonics appear for the fight ahead.
## With auto_start off the arena waits for start_next() (the boss calls in backup this way).
## Position is the room's top-left corner; it only runs while its room is the current one.

signal wave_started(number: int)
signal cleared

## [{"drops": [tile columns], "wake": [names of the room's sleeping hazards],
##   "tonic": tile column of a growth tonic for the breather after it,
##   "aim": robots that drop from the vents nearest the friends (any wave's vent),
##   "hunt": robots chase the friends (ClipperBot.hunt), "armored": they wear helmets}, ...]
@export var waves: Array[Dictionary] = []
@export var auto_start := true
@export var start_delay := 1.5
@export var breather := 1.6
## Tile columns where growth tonics appear once the arena is cleared (tile row `tonic_row`).
@export var tonic_cols: PackedInt32Array = []
@export var tonic_row := 18
@export var vent_row := 1
@export var patrol_tiles := 3.0
## Hits a wave robot takes: 1 = one dash breaks it. A horde is about numbers, not toughness.
@export var robot_hp := 1
## Boss waves advance only on phase changes; later refills reuse the current wave.
@export var manual_waves := false
@export var max_robots := 0
@export var roam_room := false
## Room-local spot for a row of robot-head stickers (one per wave), crossed out as each
## wave is scrapped: put it on the door the arena opens. Negative x = none.
@export var tally_at := Vector2(-1, -1)

const TILE := 32.0
const WARN_TIME := 0.9

var wave := -1          # index of the running wave, -1 before the first
var is_cleared := false
var robots: Array[Node] = []
var _wait := 0.0
var _warning := {}      # column -> seconds of warning left
var _started := false
var _t := 0.0
var _scrapped_waves := 0


func _ready() -> void:
	# Hazards named in any wave sleep until their wave wakes them.
	for w in waves:
		for hazard_name in w.get("wake", []):
			_set_awake(get_parent().get_node(hazard_name), false)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _started and auto_start:
		_started = true
		_wait = start_delay
	for col in _warning.keys():
		_warning[col] -= delta
		if _warning[col] <= 0.0:
			_warning.erase(col)
			_drop_robot(col)
	queue_redraw()
	if manual_waves: return
	if is_cleared or wave >= waves.size() or not _started:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_begin_wave(wave + 1)
		return
	if wave >= 0 and _warning.is_empty() and robots_left() == 0:
		_scrapped_waves = wave + 1
		if wave == waves.size() - 1:
			_finish()
		else:
			_wait = breather
			# A real breather: woken hazards rest until the next wave starts. A dispenser
			# that kept firing here picked off whoever was low on hair (difficulty report).
			_set_wave_hazards(wave, false)
			Level.banner_for(self, "Wave %d cleared!" % (wave + 1), 1.2)
			if waves[wave].has("tonic"):
				_place_tonic(waves[wave].tonic)


## Start the next wave now (a boss's call for backup).
func start_next() -> void:
	if is_cleared: return
	_started = true
	_wait = 0.0
	_begin_wave(wave + 1)


func reinforce() -> void:
	if not is_cleared and wave >= 0 and _warning.is_empty():
		_begin_wave(wave)


func robots_left() -> int:
	robots = robots.filter(func(r): return is_instance_valid(r))
	return robots.size()


## The fight is over (a boss went down): scrap whatever is still running.
func scrap_all() -> void:
	is_cleared = true
	_started = false
	_warning.clear()
	for r in robots:
		if is_instance_valid(r):
			r.queue_free()
	robots.clear()


func _begin_wave(index: int) -> void:
	if index >= waves.size():
		return
	wave = index
	var w: Dictionary = waves[index]
	var slots := maxi(0, max_robots - robots_left() - _warning.size()) if max_robots > 0 else 999
	for col in w.get("drops", []):
		if slots <= 0: break
		if _warning.has(col): continue
		_warning[col] = WARN_TIME
		slots -= 1
	# Aimed robots: the vent nearest each friend in turn, so no spot is safe for long.
	var friends := get_tree().get_nodes_in_group("players").filter(func(p): return p.alive)
	for i in int(w.get("aim", 0)):
		if slots <= 0 or friends.is_empty(): break
		var x: float = friends[i % friends.size()].global_position.x - global_position.x
		var best := -1
		for col in _vent_cols():
			if not _warning.has(col) and (best < 0 or absf(col * TILE - x) < absf(best * TILE - x)):
				best = col
		if best < 0: break
		_warning[best] = WARN_TIME
		slots -= 1
	if not w.get("drops", []).is_empty():
		Sound.play("wave_alarm" if auto_start else "robot_drop", 0.0)
	# Every hazard woken so far comes back on, plus this wave's new ones.
	_set_wave_hazards(index, true)
	if auto_start:
		Level.banner_for(self, "WAVE %d / %d" % [index + 1, waves.size()], 1.4)
	wave_started.emit(index + 1)


func _drop_robot(col: int) -> void:
	var bot := ClipperBot.new()
	bot.position = position + Vector2(col * TILE + TILE / 2.0, (vent_row + 1) * TILE + ClipperBot.SIZE.y)
	bot.patrol_range = patrol_tiles * TILE
	bot.hp = robot_hp
	if roam_room:
		bot.use_platforms = true
		bot.direction = 1.0 if col * TILE < (get_parent() as Room).view_size.x * 0.5 else -1.0
		bot.speed = float(waves[wave].get("speed", 100.0))
	bot.hunt = waves[wave].get("hunt", false)
	bot.armored = waves[wave].get("armored", false)
	get_parent().add_child(bot)
	robots.append(bot)


func _vent_cols() -> Array:
	var cols := {}
	for w in waves:
		for col in w.get("drops", []):
			cols[col] = true
	return cols.keys()


func _finish() -> void:
	is_cleared = true
	for w in waves:
		for hazard_name in w.get("wake", []):
			_set_awake(get_parent().get_node(hazard_name), false)
	for col in tonic_cols:
		_place_tonic(col)
	Level.banner_for(self, "All robots scrapped!", 1.8)
	cleared.emit()


func _place_tonic(col: int) -> void:
	var tonic := GrowthTonic.new()
	tonic.position = position + Vector2(col * TILE + TILE / 2.0, tonic_row * TILE + TILE / 2.0)
	get_parent().add_child(tonic)


## Wakes (or rests) every hazard named by waves 0..last.
func _set_wave_hazards(last: int, awake: bool) -> void:
	for i in range(0, mini(last + 1, waves.size())):
		for hazard_name in waves[i].get("wake", []):
			_set_awake(get_parent().get_node(hazard_name), awake)


## Dispensers and irons sleep by being switched off: a sleeping dispenser stops firing
## (drawn dimmed), an unplugged iron stays cold.
func _set_awake(hazard: Node, awake: bool) -> void:
	if hazard is HotIron:
		hazard.active = awake
	else:
		hazard.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
		hazard.modulate = Color.WHITE if awake else Color(0.62, 0.6, 0.68)


func _draw() -> void:
	# Ceiling vents for every column a robot can drop from; a vent about to drop one
	# flashes red/yellow and sheds dust.
	_draw_tally()
	for col in _vent_cols():
		var c := Vector2(col * TILE + TILE / 2.0, (vent_row + 1) * TILE)
		var warn: bool = _warning.has(col)
		var lit := warn and int(_t * 10.0) % 2 == 0
		var ink := Color("f1c40f") if lit else Color("e74c3c") if warn else Crayon.INK
		Crayon.line(self, Vector2(c.x - 24, c.y - 5), Vector2(c.x + 24, c.y - 3), ink, 4.5)
		Crayon.line(self, Vector2(c.x - 22, c.y + 9), Vector2(c.x + 23, c.y + 8), ink, 4.5)
		for i in 5:
			Crayon.line(self, Vector2(c.x - 20 + i * 10, c.y - 5), Vector2(c.x - 21 + i * 10.5, c.y + 9), ink, 3.5)
		if warn:
			for i in 5:
				var y := fmod(_t * 160.0 + i * 23.0, 60.0)
				draw_circle(Vector2(c.x - 14 + i * 7, c.y + 8 + y), 2.0, Color(0.55, 0.5, 0.5, 0.8))


## One little robot head per wave on the door; a red cross over each wave scrapped.
func _draw_tally() -> void:
	if tally_at.x < 0.0: return
	var mint := Color("7fe3c3")
	for i in waves.size():
		var c := tally_at + Vector2(i * 30.0 - (waves.size() - 1) * 15.0, 0.0)
		var head := PackedVector2Array([c + Vector2(-11, -8), c + Vector2(11, -9), c + Vector2(12, 8), c + Vector2(-12, 9)])
		draw_colored_polygon(head, mint)
		for k in 4: Crayon.line(self, head[k], head[(k + 1) % 4], Crayon.INK, 2.5)
		Crayon.line(self, c + Vector2(0, -9), c + Vector2(1, -16), Crayon.INK, 2.0)
		draw_circle(c + Vector2(1, -18), 3.0, Color("e74c3c"))
		draw_circle(c + Vector2(-5, -1), 2.0, Crayon.INK)
		draw_circle(c + Vector2(5, -1), 2.0, Crayon.INK)
		if i < _scrapped_waves:
			Crayon.line(self, c + Vector2(-14, -14), c + Vector2(14, 12), Color("e03c31"), 4.0)
			Crayon.line(self, c + Vector2(13, -15), c + Vector2(-13, 13), Color("e03c31"), 4.0)
