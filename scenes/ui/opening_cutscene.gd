extends "res://scenes/ui/storyboard_cutscene.gd"
const SHOTS := [
	{"texture": preload("res://assets/art/opening/cutscene_01_the_plan.png"), "seconds": 5.0, "subtitle": "Two best friends had a plan: today they would get new haircuts, together."},
	{"texture": preload("res://assets/art/opening/cutscene_02_robot_assistant.png"), "seconds": 6.0, "subtitle": "\"I must pop out for a minute,\" said the barber. \"My robot will look after you.\""},
	{"texture": preload("res://assets/art/opening/cutscene_03_tonic_splash.png"), "seconds": 5.5, "subtitle": "But on his way out, he bumped a bottle of super-grow tonic. Splash! Right onto the robot. Fizz! Pop!"},
	{"texture": preload("res://assets/art/opening/cutscene_04_snip_snap.png"), "seconds": 5.0, "subtitle": "Snip, snap, snip! Too much here, too little there, and it would not stop."},
	{"texture": preload("res://assets/art/opening/cutscene_05_oh_no.png"), "seconds": 4.5, "subtitle": "They looked in the mirror. \"Oh no, my hair!\""},
	{"texture": preload("res://assets/art/opening/cutscene_06_door_lock.png"), "seconds": 5.5, "subtitle": "They ran for the door. Click! \"Not finished yet,\" said the robot."},
	{"texture": preload("res://assets/art/opening/cutscene_07_boing.png"), "seconds": 5.5, "subtitle": "Snip! went the scissors - and boing! they bounced right off. His new hair was as hard as a helmet!"},
	{"texture": preload("res://assets/art/opening/cutscene_08_whoosh.png"), "seconds": 5.0, "subtitle": "Whoosh! Her new hair spun round and round, and up she floated."},
	{"texture": preload("res://assets/art/opening/cutscene_09_trust_me.png"), "seconds": 4.0, "subtitle": "\"Hold my hand, and don't let go!\""},
	{"texture": preload("res://assets/art/opening/cutscene_10_escape.png"), "seconds": 6.0, "subtitle": "And off they flew to the back door. That is how Twin-Tails and Pompadour got their names!"},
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
