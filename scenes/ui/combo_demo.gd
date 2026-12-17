extends Control
## The Combos page: five moves acted out in a loop by the friends as they look in the game,
## each with its name and the keys it takes.
const Hair := Player.Hair
const SECONDS := 3.6
const FRAME := Vector2(448, 352)
const FEET := Vector2(224, 332)
const SCALE := 0.49
## Top-left corner of each little stage; the ground is this far below it.
const STAGES := [Vector2(60, 190), Vector2(590, 190), Vector2(1120, 190), Vector2(280, 592), Vector2(805, 592)]
const GROUND := 236.0
const WIDTH := 490.0
const POOL := preload("res://assets/art/obstacles/dye_pool.png")
const GEL := preload("res://assets/art/obstacles/gel_64x192.png")
const BELL := preload("res://assets/art/props/bell_idle.png")
const BELL_RUNG := preload("res://assets/art/props/bell_rung.png")
const DRYER := preload("res://assets/art/props/dryer_on.png")
const SCISSOR := {"red": preload("res://assets/art/enemies/scissor/red.png"), "blue": preload("res://assets/art/enemies/scissor/blue.png"), "gold": preload("res://assets/art/enemies/scissor/gold.png")}
const CAPS := {
	"pink": preload("res://assets/art/ui/help/cap_pink.png"), "pink_hold": preload("res://assets/art/ui/help/cap_pink_hold.png"),
	"blue": preload("res://assets/art/ui/help/cap_blue.png"), "blue_hold": preload("res://assets/art/ui/help/cap_blue_hold.png")}
## name, then the keys: whose haircut, which of its two keys, held or tapped.
const MOVES := [
	["Carry & glide", [[Hair.TWIN_TAILS, "skill", true]]],
	["Launch", [[Hair.POMPADOUR, "skill", false]]],
	["Sling dash", [[Hair.TWIN_TAILS, "skill", true], [Hair.POMPADOUR, "skill", false]]],
	["Hair catch", [[Hair.POMPADOUR, "attack", false], [Hair.TWIN_TAILS, "skill", true]]],
	["Warm air", [[Hair.TWIN_TAILS, "skill", true]]]]
const KEY := [{"skill": "G", "attack": "F"}, {"skill": "K", "attack": "L"}]

## Who wears what: [left-hand player, right-hand player].
var pair := [Hair.TWIN_TAILS, Hair.POMPADOUR]
var _friends: Node2D
var _front: Node2D
var _t := 0.0
static var _strips := {}


## One friend from the game's own strips, standing on `feet`. Draw on a node that wears
## Player.paper_face().
static func friend(c: CanvasItem, hair: int, anim: String, frame: int, feet: Vector2, k := SCALE) -> void:
	var path := "res://assets/art/characters/%s/%s.png" % ["twin_tails" if hair == Hair.TWIN_TAILS else "pompadour", anim]
	if not _strips.has(path): _strips[path] = load(path)
	c.draw_texture_rect_region(_strips[path], Rect2(feet - FEET * k, FRAME * k), Rect2(Vector2(frame * FRAME.x, 0), FRAME))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_friends = Node2D.new()
	_friends.material = Player.paper_face()
	_friends.draw.connect(_paint_friends)
	add_child(_friends)
	_front = Node2D.new()
	_front.draw.connect(_paint_front)
	add_child(_front)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_t = fmod(_t + delta / SECONDS, 1.0)
	for layer: CanvasItem in [self, _friends, _front]: layer.queue_redraw()


## How far a move that starts at `from` and lasts `long` has got (0..1).
func _part(from: float, long: float) -> float:
	return clampf((_t - from) / long, 0.0, 1.0)


func _frame(count := 6, fps := 8.0) -> int:
	return int(_t * SECONDS * fps) % count


# --- behind the friends ----------------------------------------------------------------

func _draw() -> void:
	for i in STAGES.size():
		var at: Vector2 = STAGES[i] + Vector2(0, GROUND)
		if i == 0:
			Crayon.line(self, at + Vector2(0, -60), at + Vector2(112, -58), Crayon.INK, 10.0)
			Crayon.line(self, at + Vector2(112, -58), at + Vector2(110, 30), Crayon.INK, 10.0)
			draw_texture_rect_region(POOL, Rect2(at + Vector2(114, -26), Vector2(264, 58)), Rect2(0, 160 * (int(_t * 6.0) % 3), 528, 116))
			Crayon.line(self, at + Vector2(380, 0), at + Vector2(WIDTH, 2), Crayon.INK, 10.0)
			Crayon.line(self, at + Vector2(380, 0), at + Vector2(382, 30), Crayon.INK, 10.0)
		else:
			Crayon.line(self, at, at + Vector2(WIDTH, 0), Crayon.INK, 10.0)
		_caption(i)
	if _t < 0.5:
		draw_texture_rect(GEL, Rect2(STAGES[2] + Vector2(300, GROUND - 204), Vector2(80, 208)), false)
	var bell: Texture2D = BELL_RUNG if _part(0.66, 0.2) >= 1.0 else BELL
	draw_texture_rect(bell, Rect2(STAGES[3] + Vector2(124, -14), Vector2(51, 58)), false)
	draw_texture_rect(DRYER, Rect2(STAGES[4] + Vector2(199, GROUND - 97), Vector2(92, 102)), false)
	for i in 3:  # warm air, rising
		var wave := PackedVector2Array()
		var y := GROUND - 112.0 - fposmod(_t * 520.0 + i * 43.0, 128.0)
		for j in 7: wave.append(STAGES[4] + Vector2(197 + i * 48 + 6.0 * sin((y + j * 7.0) / 9.0), y - j * 7.0))
		Crayon.stroke(get_canvas_item(), wave, Color("f4ae22"), 7.0)


func _caption(i: int) -> void:
	var font := UiTheme.heading_font()
	var title: String = MOVES[i][0]
	var wide := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 16.0
	var caps := []
	for key in MOVES[i][1]:
		var player: int = maxi(pair.find(key[0]), 0)
		var art: Texture2D = CAPS[("pink" if key[0] == Hair.TWIN_TAILS else "blue") + ("_hold" if key[2] else "")]
		caps.append([art, ("hold " if key[2] else "") + KEY[player][key[1]], Color("ab206b") if key[0] == Hair.TWIN_TAILS else Color("204dab")])
		wide += art.get_width()
	var x: float = STAGES[i].x + (WIDTH - wide) * 0.5
	var base: float = STAGES[i].y + GROUND + 76.0
	Crayon.letters(self, title, Vector2(x, base), 46)
	x += font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 16.0
	for cap in caps:
		draw_texture(cap[0], Vector2(x, base - 50))
		var letters := font.get_string_size(cap[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		Crayon.letters(self, cap[1], Vector2(x + (cap[0].get_width() - letters) * 0.5, base - 3), 36, cap[2])
		x += cap[0].get_width()


# --- the friends --------------------------------------------------------------------------

func _pink(anim: String, frame: int, at: Vector2) -> void:
	friend(_friends, Hair.TWIN_TAILS, anim, frame, at)

func _blue(anim: String, frame: int, at: Vector2) -> void:
	friend(_friends, Hair.POMPADOUR, anim, frame, at)

func _carry(at: Vector2) -> void:
	_blue("hang", 0, at + Vector2(0, 58))
	_pink("carry_glide", _frame(6, 14.0), at - Vector2(0, 14))


func _paint_friends() -> void:
	var idle := _frame()
	# Carry & glide: off the ledge and over the dye.
	var floor_at: Vector2 = STAGES[0] + Vector2(0, GROUND)
	var go := _part(0.1, 0.68)
	if go > 0.0 and go < 1.0:
		_carry(floor_at + Vector2(62 + go * 372, -62 * (1.0 - go) - 62 - sin(PI * go) * 46))
	else:
		var end := floor_at + (Vector2(434, 0) if go >= 1.0 else Vector2(62, -60))
		_blue("idle", (idle + 2) % 6, end - Vector2(34, 0))
		_pink("idle", idle, end + Vector2(30, 0))
	# Launch: off the top of his head.
	floor_at = STAGES[1] + Vector2(245, GROUND)
	var up := _part(0.28, 0.5)
	var flying := up > 0.0 and up < 1.0
	_blue("jump" if up > 0.0 and up < 0.25 else "idle", 1 if up > 0.0 and up < 0.25 else idle, floor_at)
	_pink(("jump" if up < 0.5 else "fall") if flying else "idle", 2 if flying else 0, floor_at - Vector2(0, 76 + sin(PI * up) * 56))
	# Sling dash: he lets fly through the gel, she follows through the gap.
	floor_at = STAGES[2] + Vector2(0, GROUND)
	var near := _part(0.0, 0.4)
	var dash := _part(0.42, 0.16)
	if dash == 0.0:
		_carry(floor_at + Vector2(70 + near * 100, -72 - sin(PI * near) * 18))
	else:
		var after := _part(0.56, 0.3)
		_pink("glide" if after < 1.0 else "idle", _frame(6, 14.0) if after < 1.0 else idle, floor_at + Vector2(170 + after * 200, -54 * (1.0 - after)))
		_blue("dash" if dash < 1.0 else "idle", mini(int(dash * 6), 5) if dash < 1.0 else (idle + 2) % 6, floor_at + Vector2(170 + dash * 278, -40 * (1.0 - dash)))
	# Hair catch: he parries, her hair catches, letting go tosses it into the bell.
	floor_at = STAGES[3] + Vector2(0, GROUND)
	var parry := _part(0.2, 0.22)
	_blue("parry" if parry > 0.0 and parry < 1.0 else "idle", mini(int(parry * 6), 5) if parry > 0.0 and parry < 1.0 else (idle + 2) % 6, floor_at + Vector2(335, 0))
	var open := _t > 0.26 and _t < 0.66
	_pink("glide" if open else "idle", _frame(6, 14.0) if open else idle, floor_at + Vector2(150, 0))
	# Warm air: up and down over the dryer.
	_carry(STAGES[4] + Vector2(245, GROUND - 150.0 - (0.5 - 0.5 * cos(TAU * _t)) * 24.0))


# --- in front -------------------------------------------------------------------------------

func _paint_front() -> void:
	var burst := _part(0.5, 0.12)
	if burst > 0.0 and burst < 1.0:
		for i in 7:
			var at: Vector2 = STAGES[2] + Vector2(340 + sin(i * 2.3) * 22 + burst * 30, GROUND - 30 - i * 25)
			Crayon.line(_front, at, at + Vector2(16, -9).rotated(i), Color(0.95, 0.36, 0.69, 1.0 - burst), 9.0)
	var stage: Vector2 = STAGES[3] + Vector2(0, GROUND)
	var coming := _part(0.0, 0.28)
	var back := _part(0.28, 0.2)
	var toss := _part(0.66, 0.2)
	if toss >= 1.0: return
	var kind := "red"
	var at := stage + Vector2(480 - coming * 108, -54)
	if toss > 0.0:
		kind = "gold"
		at = stage + Vector2(150, -100 - toss * 92)
	elif back > 0.0:
		kind = "blue"
		at = stage + Vector2(305 - back * 155, -60 - sin(PI * back) * 34 - back * 40)
	var snip := int(_t * SECONDS * 8.0) % 2
	_front.draw_texture_rect_region(SCISSOR[kind], Rect2(at - Vector2(37, 18.5), Vector2(74, 37)), Rect2(snip * 104, 0, 104, 52))
