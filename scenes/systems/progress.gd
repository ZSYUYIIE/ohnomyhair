class_name Progress
extends RefCounted
## Level list and saved progress (unlocks, best time, fewest deaths) in a ConfigFile.
## Level 1 is always unlocked; later levels require every preceding level cleared.
## Up to three save slots, one ConfigFile each; `save_path` is the active slot's file.
## A slot also remembers its checkpoint (chapter + room), play time and dates, so
## Continue can resume it. New Game takes an empty slot, else the least recently played.

## Golden hair clips (an optional collectible) are switched off for now: no room has one
## and no screen mentions them. To bring them back, set this to true and rerun
## tools/build_level_01/02/03.gd, which still know where each clip goes.
const CLIPS_ENABLED := false

## "clips": golden hair clips hidden in the chapter while CLIPS_ENABLED
## (tests/test_clips.gd keeps it honest).
const LEVELS: Array[Dictionary] = [
	{"id": "fresh_cut", "path": "res://scenes/levels/level_01.tscn", "title": "Fresh Cut", "clips": 4},
	{"id": "return_to_sender", "path": "res://scenes/levels/level_02.tscn", "title": "Return to Sender", "clips": 3},
	{"id": "wash_and_blow_dry", "path": "res://scenes/levels/level_03.tscn", "title": "Wash & Blow-Dry", "clips": 4},
	# Keep the stable save ID and scene path: earlier finale records still belong here.
	{"id": "the_barber", "path": "res://scenes/levels/level_06.tscn", "title": "The Assistant", "clips": 0},
]
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const SAVE_VERSION := 2

const SLOT_COUNT := 3
## The single-file save from before slots; migrated into slot 1 once (tests use their own).
static var legacy_path := "user://progress.cfg"

## Tests point this somewhere else so they don't touch the player's save.
static var save_path := legacy_path
## Folder holding slot_1.cfg .. slot_3.cfg (tests use their own).
static var slot_dir := "user://"
## 0-based slot in play, or -1 when none is chosen (tests, editor runs).
static var active_slot := -1
## Seconds played since the slot was last written (flushed at each checkpoint).
static var _unsaved_play := 0.0


# --- Save slots ----------------------------------------------------------------

static func slot_path(slot: int) -> String:
	return slot_dir.path_join("slot_%d.cfg" % (slot + 1))


static func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## {} for an empty slot, else chapter, room, play_time, last_played, created, cleared.
static func slot_info(slot: int) -> Dictionary:
	if slot < 0 or slot >= SLOT_COUNT or not slot_exists(slot):
		return {}
	var cfg := ConfigFile.new()
	cfg.load(slot_path(slot))
	var cleared := 0
	for entry in LEVELS:
		if cfg.has_section_key(entry.id, "best_time"):
			cleared += 1
	var clips := cfg.get_section_keys("clips").size() if cfg.has_section("clips") else 0
	return {
		"clips": clips,
		"slot": slot,
		"chapter": cfg.get_value("slot", "chapter", 0),
		"room": cfg.get_value("slot", "room", 0),
		"play_time": cfg.get_value("slot", "play_time", 0.0),
		"last_played": cfg.get_value("slot", "last_played", 0),
		"created": cfg.get_value("slot", "created", 0),
		"cleared": cleared,
	}


static func has_any_slot() -> bool:
	return most_recent_slot() >= 0


static func most_recent_slot() -> int:
	var best := -1
	var best_time := -1
	for i in SLOT_COUNT:
		var info := slot_info(i)
		if not info.is_empty() and int(info.last_played) > best_time:
			best = i
			best_time = info.last_played
	return best


## Least recently played slot (all slots are full when New Game needs it).
static func lru_slot() -> int:
	var worst := -1
	var worst_time := 0
	for i in SLOT_COUNT:
		var info := slot_info(i)
		if info.is_empty():
			continue
		if worst < 0 or int(info.last_played) < worst_time:
			worst = i
			worst_time = info.last_played
	return worst


## The slot New Game will use: the first empty one, else the least recently played.
static func slot_for_new_game() -> int:
	for i in SLOT_COUNT:
		if not slot_exists(i):
			return i
	return lru_slot()


## Wipes `slot` and starts a fresh campaign in it (the opening plays again).
static func start_new_game(slot: int) -> void:
	DirAccess.make_dir_recursive_absolute(slot_dir)
	var now := int(Time.get_unix_time_from_system())
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("slot", "created", now)
	cfg.set_value("slot", "last_played", now)
	cfg.set_value("slot", "play_time", 0.0)
	cfg.set_value("slot", "chapter", 0)
	cfg.set_value("slot", "room", 0)
	cfg.save(slot_path(slot))
	use_slot(slot)


## Makes `slot` the save in play and marks it as just played (LRU order).
static func use_slot(slot: int) -> void:
	active_slot = slot
	save_path = slot_path(slot)
	_unsaved_play = 0.0
	var cfg := _load()
	cfg.set_value("slot", "last_played", int(Time.get_unix_time_from_system()))
	cfg.save(save_path)


static func delete_slot(slot: int) -> void:
	if slot_exists(slot):
		DirAccess.remove_absolute(slot_path(slot))
	if slot == active_slot:
		active_slot = -1
		save_path = legacy_path


## Room checkpoint for Continue: called when a room starts and when a chapter is cleared.
## chapter == LEVELS.size() means the campaign is finished (Continue opens the map).
static func record_checkpoint(chapter: int, room: int) -> void:
	if active_slot < 0 or chapter < 0:
		return
	var cfg := _load()
	cfg.set_value("slot", "chapter", chapter)
	cfg.set_value("slot", "room", room)
	cfg.set_value("slot", "play_time", float(cfg.get_value("slot", "play_time", 0.0)) + _unsaved_play)
	cfg.set_value("slot", "last_played", int(Time.get_unix_time_from_system()))
	_unsaved_play = 0.0
	cfg.save(save_path)


static func add_play_time(seconds: float) -> void:
	if active_slot >= 0:
		_unsaved_play += seconds


static func checkpoint() -> Dictionary:
	var cfg := _load()
	return {"chapter": cfg.get_value("slot", "chapter", 0), "room": cfg.get_value("slot", "room", 0)}


## Before slots there was one progress file: it becomes slot 1, dated by its last change.
static func migrate_legacy() -> void:
	if not FileAccess.file_exists(legacy_path):
		return
	for i in SLOT_COUNT:
		if slot_exists(i):
			return
	var cfg := ConfigFile.new()
	cfg.load(legacy_path)
	var changed := int(FileAccess.get_modified_time(legacy_path))
	cfg.set_value("slot", "created", changed)
	cfg.set_value("slot", "last_played", changed)
	cfg.set_value("slot", "play_time", 0.0)
	# Resume at the first chapter not yet cleared (or the map when all are).
	var resume := LEVELS.size()
	for i in LEVELS.size():
		if not cfg.has_section_key(LEVELS[i].id, "best_time"):
			resume = i
			break
	cfg.set_value("slot", "chapter", resume)
	cfg.set_value("slot", "room", 0)
	DirAccess.make_dir_recursive_absolute(slot_dir)
	if cfg.save(slot_path(0)) == OK:
		DirAccess.rename_absolute(legacy_path, legacy_path.get_basename() + "_before_slots.cfg")


## The menu opens on the most recently played slot, unless a test chose a file itself.
static func select_default_slot() -> void:
	if active_slot >= 0 or save_path != legacy_path:
		return
	migrate_legacy()
	var recent := most_recent_slot()
	if recent >= 0:
		active_slot = recent
		save_path = slot_path(recent)


## "Chapter 2 · Room 1"
static func describe_checkpoint(info: Dictionary) -> String:
	var chapter := int(info.get("chapter", 0))
	if chapter >= LEVELS.size():
		return "All chapters cleared"
	return "Chapter %d · Room %d" % [chapter + 1, int(info.get("room", 0)) + 1]


## Local date and time, "2026-12-17  14:32".
static func format_date(unix: int) -> String:
	if unix <= 0:
		return "--"
	var local := unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(local)
	return "%04d-%02d-%02d  %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]


## The same, the way a friend would say it: "today 21:24", "yesterday", "Dec 17".
static func format_day(unix: int) -> String:
	if unix <= 0:
		return "--"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(unix + bias)
	var now := int(Time.get_unix_time_from_system()) + bias
	var days := floori(now / 86400.0) - floori((unix + bias) / 86400.0)
	if days == 0:
		return "today %02d:%02d" % [d.hour, d.minute]
	if days == 1:
		return "yesterday"
	var text := "%s %d" % [["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.day]
	return text if d.year == Time.get_datetime_dict_from_unix_time(now).year else "%s, %d" % [text, d.year]


## Play time, "1 h 05 min" / "12 min".
static func format_play_time(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	if minutes >= 60:
		return "%d h %02d min" % [minutes / 60, minutes % 60]
	return "%d min" % maxi(minutes, 1 if seconds > 0.0 else 0)


static func has_seen_opening() -> bool:
	var cfg := _load()
	if cfg.get_value("story", "opening_seen", false):
		return true
	# Existing players can continue without a new mandatory opening.
	for entry in LEVELS:
		if cfg.has_section_key(entry.id, "best_time"):
			return true
	return false


static func mark_opening_seen() -> void:
	var cfg := _load()
	cfg.set_value("story", "opening_seen", true)
	cfg.save(save_path)


static func has_seen_ending() -> bool:
	return _load().get_value("story", "ending_seen", false)


## Where-to-stand shadows (StandMark) are shown until the friend first gets there, per save.
static func stand_seen(key: String) -> bool:
	return _load().get_value("stand_marks", key, false)


static func mark_stand_seen(key: String) -> void:
	var cfg := _load()
	cfg.set_value("stand_marks", key, true)
	cfg.save(save_path)


static func mark_ending_seen() -> void:
	var cfg := _load()
	cfg.set_value("story", "ending_seen", true)
	cfg.save(save_path)


static func campaign_completed() -> bool:
	for i in LEVELS.size():
		if not is_cleared(i): return false
	return true


static func index_of(scene_path: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i].path == scene_path:
			return i
	return -1


static func is_unlocked(index: int) -> bool:
	if index < 0 or index >= LEVELS.size():
		return false
	var cfg := _load()
	for previous in index:
		if not cfg.has_section_key(_key(previous), "best_time"):
			return false
	return true


static func is_cleared(index: int) -> bool:
	return _load().has_section_key(_key(index), "best_time")


## Best time in seconds, or -1 if never cleared.
static func best_time(index: int) -> float:
	return _load().get_value(_key(index), "best_time", -1.0)


static func best_deaths(index: int) -> int:
	return _load().get_value(_key(index), "best_deaths", -1)


## Records a clear; returns true if it set a new best time.
static func record_clear(index: int, seconds: float, deaths: int) -> bool:
	if index < 0 or index >= LEVELS.size():
		return false
	var cfg := _load()
	var key := _key(index)
	var old_time: float = cfg.get_value(key, "best_time", -1.0)
	var old_deaths: int = cfg.get_value(key, "best_deaths", -1)
	var new_best := old_time < 0.0 or seconds < old_time
	if new_best:
		cfg.set_value(key, "best_time", seconds)
	if old_deaths < 0 or deaths < old_deaths:
		cfg.set_value(key, "best_deaths", deaths)
	cfg.save(save_path)
	return new_best


# --- Golden hair clips ----------------------------------------------------------

static func has_clip(key: String) -> bool:
	return _load().get_value("clips", key, false)


## Clips picked up in a room are saved when that room is cleared.
static func record_clips(keys: Array) -> void:
	if keys.is_empty():
		return
	var cfg := _load()
	for key in keys:
		cfg.set_value("clips", key, true)
	cfg.save(save_path)


static func clips_found(chapter: int) -> int:
	if chapter < 0 or chapter >= LEVELS.size():
		return 0
	var cfg := _load()
	if not cfg.has_section("clips"):
		return 0
	var found := 0
	for key in cfg.get_section_keys("clips"):
		if key.begins_with(LEVELS[chapter].id + "/"):
			found += 1
	return found


static func clips_total(chapter: int) -> int:
	if not CLIPS_ENABLED:
		return 0
	return LEVELS[chapter].get("clips", 0) if chapter >= 0 and chapter < LEVELS.size() else 0


static func reset() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.save(save_path)


## "1:05.3"
static func format_time(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


static func _key(index: int) -> String:
	return LEVELS[index].id if index >= 0 and index < LEVELS.size() else ""


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	if cfg.get_value("save", "version", 1) < SAVE_VERSION:
		# In the four-chapter release level_4 was The Barber, before the two new
		# chapters were inserted. Stable chapter IDs prevent future reorderings
		# from granting a clear to an entirely different level.
		var legacy_ids := ["fresh_cut", "return_to_sender", "wash_and_blow_dry",
			"the_barber", "extensions", "the_barber"]
		for i in legacy_ids.size():
			var old_key := "level_%d" % (i + 1)
			for field in ["best_time", "best_deaths"]:
				if not cfg.has_section_key(old_key, field):
					continue
				var value = cfg.get_value(old_key, field)
				var existing = cfg.get_value(legacy_ids[i], field, -1)
				if existing < 0 or value < existing:
					cfg.set_value(legacy_ids[i], field, value)
			if cfg.has_section(old_key):
				cfg.erase_section(old_key)
		cfg.set_value("save", "version", SAVE_VERSION)
		cfg.save(save_path)
	return cfg
