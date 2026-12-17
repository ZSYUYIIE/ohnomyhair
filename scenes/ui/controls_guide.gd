extends Control
## Help for the title and the pause menu: one sheet of paper with three pages and hardly a
## sentence. The keys on a drawn keyboard, the combos acted out, and who made the game.

signal closed
const DESIGN := Vector2(1672, 941)
const ComboDemo := preload("res://scenes/ui/combo_demo.gd")
const BACK := preload("res://assets/art/ui/map/back.png")
const PAGES := ["Controls", "Combos", "Credits"]
const COLORS := {Player.Hair.TWIN_TAILS: Color("d62886"), Player.Hair.POMPADOUR: Color("2860d6")}
const KEYS := {Player.Hair.TWIN_TAILS: "pink", Player.Hair.POMPADOUR: "blue"}
const DUSTY := Color("be928f")
## The keyboard: where the first row starts, and how far apart the keys are.
const CORNER := Vector2(132, 372)
const PITCH := 93.0
const ROWS := [["QWERTYUIOP", 0.0], ["ASDFGHJKL", 24.0], ["ZXCVBNM", 72.0]]
const ARROWS := Vector2(1268, 465)
## Words hang below the keyboard on this baseline.
const WORDS := 724.0
## text, middle of its baseline, size, quiet
const CREDITS := [["NPC Union", Vector2(836, 300), 126, false], ["GameJamPlus 26/27  -  Singapore", Vector2(836, 380), 50, true],
	["Hongshan", Vector2(560, 496), 74, false], ["e1471281@u.nus.edu", Vector2(560, 560), 38, true],
	["Zuyi", Vector2(1112, 496), 74, false], ["e1471323@u.nus.edu", Vector2(1112, 560), 38, true]]
const BOSS := preload("res://assets/art/enemies/boss/walk.png")

## The haircuts of the left-hand and the right-hand player: keys stay, moves follow the hair.
var pair := [Player.Hair.TWIN_TAILS, Player.Hair.POMPADOUR]
var tab := 0
var tabs: Array[Button] = []
var back: Button
var canvas: Control
var _page: Control
var _friends: Node2D
var _combos: Control
var _art := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	for kind in ["blank", "pink", "blue", "gold"]:
		for i in [1, 2, 3]: _art["%s_%d" % [kind, i]] = load("res://assets/art/ui/help/key_%s_%d.png" % [kind, i])
	_art.esc = load("res://assets/art/ui/help/key_esc.png")
	var paper := TextureRect.new()
	paper.texture = GroundArt.PAPER
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	canvas = Control.new()
	canvas.size = DESIGN
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_paint)
	canvas.add_child(_page)
	_friends = Node2D.new()
	_friends.material = Player.paper_face()
	_friends.draw.connect(_paint_friends)
	canvas.add_child(_friends)
	_combos = ComboDemo.new()
	canvas.add_child(_combos)
	back = UiTheme.word("", 10)
	back.position = Vector2(20, 20)
	back.size = Vector2(140, 93)
	back.draw.connect(func():
		if UiTheme.pointed_at(back): Crayon.loop(back, Rect2(-14, -14, 168, 118), Crayon.GOLD, 8.0))
	back.pressed.connect(dismiss)
	canvas.add_child(back)
	for i in PAGES.size():
		var word := UiTheme.word(PAGES[i], 72, func(): return tab == i)
		word.position = Vector2(340 + i * 340, 30)
		word.size = Vector2(312, 110)
		word.focus_entered.connect(show_tab.bind(i))
		canvas.add_child(word)
		tabs.append(word)
	var order: Array[Button] = [tabs[0], tabs[1], tabs[2], back]
	UiTheme.focus_loop(order)
	resized.connect(_fit)
	_fit()
	show_tab(0)


func _fit() -> void:
	var factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	canvas.scale = Vector2.ONE * factor
	canvas.position = (size - DESIGN * factor) * 0.5


func open(index: int = 0) -> void:
	show()
	show_tab(index)
	UiTheme.focus_if_visible.call_deferred(tabs[index])


func show_tab(index: int) -> void:
	tab = index
	_combos.pair = pair
	_combos.visible = tab == 1
	_friends.visible = tab != 1
	_redraw()


func dismiss() -> void:
	hide()
	closed.emit()


func _redraw() -> void:
	_page.queue_redraw()
	for b in tabs + [back]: b.queue_redraw()


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _friends.visible: _friends.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	UiTheme.note_input(event)
	back.queue_redraw()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("show_help"):
		dismiss()
		get_viewport().set_input_as_handled()


func _paint() -> void:
	_page.draw_texture_rect(BACK, Rect2(20, 20, 140, 93), false)
	if tab == 0: _paint_keyboard()
	elif tab == 2:
		for line in CREDITS: _say(line[0], line[1], line[2], UiTheme.MUTED if line[3] else Crayon.INK)
		_ground_line()


## `at` is the middle of the word's baseline.
func _say(text: String, at: Vector2, font_size: int, color := Crayon.INK) -> void:
	var wide := UiTheme.heading_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	Crayon.letters(_page, text, at - Vector2(wide * 0.5, 0), font_size, color)


## What a haircut's two keys do.
static func moves(hair: int) -> Dictionary:
	return {"skill": ["glide", "carry", "pull"], "attack": ["whip"]} if hair == Player.Hair.TWIN_TAILS else {"skill": ["dash", "launch"], "attack": ["parry"]}


func _paint_keyboard() -> void:
	# key: whose it is (-1 = both), the words it leads to, and where those hang.
	var left := moves(pair[0])
	var right := moves(pair[1])
	var used := {
		"A": [0, ["left"], 118.0], "S": [0, ["drop"], 262.0], "D": [0, ["right"], 400.0], "F": [0, left.attack, 535.0], "G": [0, left.skill, 685.0],
		"K": [1, right.skill, 872.0], "L": [1, right.attack, 1040.0], "W": [0, ["jump"], 0.0], "R": [-1, ["restart"], 0.0]}
	var leads := []
	_key(_art.esc, Vector2(CORNER.x - 18, CORNER.y - PITCH - 4), "Esc", Crayon.INK, 42)
	_say("pause", Vector2(CORNER.x + 38, CORNER.y - PITCH - 22), 46)
	for row in ROWS.size():
		var letters: String = ROWS[row][0]
		for i in letters.length():
			var at := CORNER + Vector2(ROWS[row][1] + i * PITCH, row * PITCH)
			var letter := letters[i]
			if not used.has(letter):
				_key(_art["blank_%d" % (1 + (i + row) % 3)], at)
				continue
			var who: int = used[letter][0]
			var color: Color = Crayon.INK if who < 0 else COLORS[pair[who]]
			_key(_art["%s_%d" % ["gold" if who < 0 else KEYS[pair[who]], 1 + i % 3]], at, letter, color)
			leads.append([at + Vector2(41, 41), used[letter][1], used[letter][2], color])
	var blue: Color = COLORS[pair[1]]
	for arrow in [[Vector2(1, 0), Vector2.UP, ["jump"], 0.0], [Vector2(0, 1), Vector2.LEFT, ["left"], 1262.0], [Vector2(1, 1), Vector2.DOWN, ["drop"], 1402.0], [Vector2(2, 1), Vector2.RIGHT, ["right"], 1546.0]]:
		var at: Vector2 = ARROWS + arrow[0] * PITCH
		_key(_art["%s_%d" % [KEYS[pair[1]], 1 + int(arrow[0].x)]], at)
		var middle := at + Vector2(41, 41)
		var tip: Vector2 = middle + arrow[1] * 20.0
		Crayon.line(_page, middle - arrow[1] * 20.0, tip, blue, 8.0)
		for turn in [2.4, -2.4]: Crayon.line(_page, tip, tip + arrow[1].rotated(turn) * 20.0, blue, 8.0)
		leads.append([middle, arrow[2], arrow[3], blue])
	for lead in leads:
		var from: Vector2 = lead[0]
		var words: Array = lead[1]
		if lead[2] == 0.0:  # up, for the top row
			Crayon.line(_page, from + Vector2(6, -50), from + Vector2(22, -92), lead[3], 7.0)
			_say(words[0], from + Vector2(30, -104), 50, lead[3])
			continue
		Crayon.line(_page, from + Vector2(0, 52), Vector2(lead[2], WORDS - 50), lead[3], 7.0)
		for i in words.size(): _say(words[i], Vector2(lead[2], WORDS + i * 50.0), 50, lead[3])


func _key(art: Texture2D, at: Vector2, letter := "", color := Crayon.INK, font_size := 56) -> void:
	_page.draw_texture(art, at - Vector2(8, 8))
	if letter != "": _say(letter, at + Vector2(art.get_width() * 0.5 - 8, 41 + font_size * 0.34), font_size, color.darkened(0.2))


func _ground_line() -> void:
	var line := PackedVector2Array()
	for x in range(18, 1660, 16): line.append(Vector2(x, _ground(x)))
	Crayon.stroke(_page.get_canvas_item(), line, Crayon.INK, 11.0)


static func _ground(x: float) -> float:
	return 852.0 + 9.0 * sin(x / 190.0) + 4.0 * sin(x / 71.0)


func _paint_friends() -> void:
	var frame := int(Time.get_ticks_msec() / 1000.0 * 6.0)
	if tab == 0:
		ComboDemo.friend(_friends, pair[0], "idle", frame % 6, Vector2(300, 912), 0.62)
		ComboDemo.friend(_friends, pair[1], "idle", (frame + 2) % 6, Vector2(1402, 912), 0.62)
	elif tab == 2:
		ComboDemo.friend(_friends, Player.Hair.TWIN_TAILS, "idle", frame % 6, Vector2(600, _ground(600) - 3), 0.8)
		ComboDemo.friend(_friends, Player.Hair.POMPADOUR, "idle", (frame + 2) % 6, Vector2(790, _ground(790) - 3), 0.8)
		# He comes after them, so he faces left.
		_friends.draw_set_transform(Vector2(1165, _ground(1060) - 246), 0.0, Vector2(-1, 1))
		_friends.draw_texture_rect(BOSS, Rect2(0, 0, 205, 256), false)
		_friends.draw_set_transform(Vector2.ZERO)
