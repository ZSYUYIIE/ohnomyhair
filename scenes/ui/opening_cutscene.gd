extends "res://scenes/ui/storyboard_cutscene.gd"
const SHOTS := [
	{"texture": preload("res://assets/art/opening/cutscene_01_closing_time.png"), "seconds": 5.0, "subtitle": "One evening, just before closing time, two best friends hurried in for a brand-new haircut."},
	{"texture": preload("res://assets/art/opening/cutscene_02_robot_assistant.png"), "seconds": 6.0, "subtitle": "\"I'll only be a minute,\" said the barber. \"My little robot will take good care of you.\""},
	{"texture": preload("res://assets/art/opening/cutscene_03_good_hair_day.png"), "seconds": 5.5, "subtitle": "So they climbed into the big red chairs, sat very still, and waited to look wonderful."},
	{"texture": preload("res://assets/art/opening/cutscene_04_robot_malfunction.png"), "seconds": 5.5, "subtitle": "But something inside the robot went fizz, and then pop, and it grinned a great big grin."},
	{"texture": preload("res://assets/art/opening/cutscene_05_hair_burst.png"), "seconds": 4.5, "subtitle": "Snip, snap, snip! It cut and it cut, and it would not stop."},
	{"texture": preload("res://assets/art/opening/cutscene_06_power_hair_reveal.png"), "seconds": 5.0, "subtitle": "Then a very strange thing happened: their hair began to dance, all by itself!"},
	{"texture": preload("res://assets/art/opening/cutscene_07_door_lock.png"), "seconds": 5.0, "subtitle": "Click went the lock on the front door. The robot did not want them to leave."},
	{"texture": preload("res://assets/art/opening/cutscene_08_protect_friend.png"), "seconds": 6.0, "subtitle": "\"You leave my friend alone!\" said the one with the blue hair, and stood up as tall as tall could be."},
	{"texture": preload("res://assets/art/opening/cutscene_09_another_way.png"), "seconds": 5.5, "subtitle": "\"Look!\" whispered the one with the pink hair. \"There's another door, right at the back.\""},
	{"texture": preload("res://assets/art/opening/cutscene_10_trust_me.png"), "seconds": 4.0, "subtitle": "\"Hold my hand, and don't let go.\""},
	{"texture": preload("res://assets/art/opening/cutscene_11_escape_together.png"), "seconds": 5.0, "subtitle": "And off they ran, as fast as their silly new hair could carry them."},
]

var target_index := 0
var return_to_menu := false
var return_to_chapters := false

func _init() -> void:
	shots = SHOTS
	finished.connect(_start_destination)

func _start_destination() -> void:
	if return_to_chapters:
		Progress.mark_opening_seen()
		var menu: Control = load(Progress.MAIN_MENU).instantiate()
		var tree := get_tree()
		tree.root.add_child(menu)
		tree.current_scene = menu
		menu._open_chapters()
		queue_free()
		return
	if return_to_menu:
		get_tree().change_scene_to_file(Progress.MAIN_MENU)
		return
	Progress.mark_opening_seen()
	var destination := target_index if Progress.is_unlocked(target_index) else 0
	get_tree().change_scene_to_file(Progress.LEVELS[destination].path)
