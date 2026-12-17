extends "res://scenes/ui/storyboard_cutscene.gd"
## The ending: seven pages drawn by tools/art/make_story.py, 35 seconds in all.
const SHOTS := [
	{"texture": preload("res://assets/art/ending/ending_01_we_did_it.png"), "seconds": 4.5, "subtitle": "Out they tumbled into the fresh air. \"We did it!\" they cheered."},
	{"texture": preload("res://assets/art/ending/ending_02_good_friends.png"), "seconds": 5.0, "subtitle": "They sat down side by side until they got their breath back."},
	{"texture": preload("res://assets/art/ending/ending_03_barber_returns.png"), "seconds": 5.0, "subtitle": "Along came the barber. \"Oh dear! I was only gone a minute!\""},
	{"texture": preload("res://assets/art/ending/ending_04_fix_your_hair.png"), "seconds": 5.0, "subtitle": "\"Come inside,\" he said, \"and I'll make your hair all neat and tidy again.\""},
	{"texture": preload("res://assets/art/ending/ending_05_look_at_each_other.png"), "seconds": 5.0, "subtitle": "The two friends looked at each other for a long, long time."},
	{"texture": preload("res://assets/art/ending/ending_06_and_say_no.png"), "seconds": 4.0, "subtitle": "\"No, thank you!\" they said, both at once."},
	{"texture": preload("res://assets/art/ending/ending_07_bad_hair_good_friends.png"), "seconds": 6.5, "subtitle": "And they walked home hand in hand, with the worst hair in the world and the very best friend.", "fade_out": 0.5},
]

func _init() -> void:
	shots = SHOTS
