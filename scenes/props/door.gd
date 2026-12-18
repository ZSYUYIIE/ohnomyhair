class_name Door
extends StaticBody2D
## Solid until open() has been called `locks` times (one per switch wired to it).
## Wire MORE switches than `locks` for an "any N of M" door: each latching switch
## calls open() once, extra calls after it opens are ignored.
## Origin is the top-left corner.
## boards > 0: a doorway nailed shut with that many boards instead of a staff door. Each
## drop_board() knocks one off (a wave arena calls it per wave scrapped); open() still opens it.

@export var size := Vector2(32, 160)
@export var locks := 1
@export var boards := 0

var is_open := false
## How many open() calls it takes (locks as authored) and how many it has had.
var needed := 1
var progress := 0
## Service bells wired to this door: the sign on it shows one little bell for each it needs.
var _bells := false
var _shape: CollisionShape2D
var boards_left := 0
## Boards on their way down: [index, seconds since it came loose].
var _falling: Array = []

const BOARD := preload("res://assets/art/props/door_board.png")
const BOARD_SIZE := Vector2(76, 26)
const BOARD_ROWS := [0.2, 0.5, 0.8]
const BOARD_TILT := [-8.0, 6.0, -5.0]
const FALL_TIME := 0.45
const LIE_TIME := 1.6


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	_shape = Player.add_rect_shape(self, size, size / 2)
	needed = maxi(locks, 1)
	_bells = get_incoming_connections().any(func(c): return c.signal.get_object() is HitSwitch)
	boards_left = boards


func _process(delta: float) -> void:
	if _falling.is_empty(): return
	for f in _falling: f[1] += delta
	_falling = _falling.filter(func(f): return f[1] < FALL_TIME + LIE_TIME)
	queue_redraw()


## One board comes loose and drops to the floor.
func drop_board(_wave := 0) -> void:
	if boards_left <= 0: return
	boards_left -= 1
	_falling.append([boards_left, 0.0])
	Sound.play("door", 0.0, -4.0)
	queue_redraw()


func open() -> void:
	if is_open:
		return
	locks -= 1
	progress = mini(progress + 1, needed)
	queue_redraw()
	if locks > 0:
		return
	is_open = true
	Sound.play("door", 0.0)
	_shape.set_deferred("disabled", true)
	if _bells:
		Level.banner_for(self, "The staff door is open!", 1.8)
	queue_redraw()


func _draw() -> void:
	if boards > 0:
		_draw_boarded()
		return
	# Open: only a faint trace of the door is left, with a check on it.
	draw_texture_rect(PropArt.sized("staff_door", size), PropArt.sized_rect(size), false, Color(1, 1, 1, 0.16) if is_open else Color.WHITE)
	if is_open: Crayon.check(self,Vector2(size.x/2.0,size.y/2.0))
	elif _bells: _draw_sign()


const SIGNS := [preload("res://assets/art/props/door_sign_1.png"), preload("res://assets/art/props/door_sign_2.png"), preload("res://assets/art/props/door_sign_3.png")]
const BELL := [preload("res://assets/art/props/door_bell_off.png"), preload("res://assets/art/props/door_bell_on.png")]


## Grey bells are still to ring, gold ones have rung.
func _draw_sign() -> void:
	var board: Texture2D = SIGNS[mini(needed, 3) - 1]
	var at := Vector2((size.x - board.get_width() * 0.5) * 0.5, size.y * 0.14)
	draw_texture_rect(board, Rect2(at, board.get_size() * 0.5), false)
	for i in mini(needed, 3):
		draw_texture_rect(BELL[1 if i < progress else 0], Rect2(at + Vector2(4, 4 + i * 15), Vector2(18, 15)), false)


## The doorway's frame, the boards still nailed across it, and any falling to the floor.
func _draw_boarded() -> void:
	var ink := Color(Crayon.INK, 0.35 if is_open else 1.0)
	Crayon.line(self, Vector2(-3, size.y), Vector2(-4, 2), ink, 3.0)
	Crayon.line(self, Vector2(-5, 0), Vector2(size.x + 4, 1), ink, 3.0)
	Crayon.line(self, Vector2(size.x + 3, 2), Vector2(size.x + 4, size.y), ink, 3.0)
	for i in mini(boards_left, BOARD_ROWS.size()):
		_draw_board(Vector2(size.x / 2.0, size.y * BOARD_ROWS[i]), BOARD_TILT[i], 1.0)
	for f in _falling:
		var i: int = mini(f[0], BOARD_ROWS.size() - 1)
		var k := clampf(f[1] / FALL_TIME, 0.0, 1.0)
		var from := Vector2(size.x / 2.0, size.y * BOARD_ROWS[i])
		var to := Vector2(size.x / 2.0 + (14.0 if i % 2 == 0 else -14.0), size.y - BOARD_SIZE.y * 0.35)
		var tilt: float = lerpf(BOARD_TILT[i], 4.0 if i % 2 == 0 else -4.0, k)
		var fade := 1.0 - clampf((f[1] - FALL_TIME) / LIE_TIME, 0.0, 1.0)
		_draw_board(from.lerp(to, k * k), tilt, fade)


func _draw_board(at: Vector2, tilt_deg: float, alpha: float) -> void:
	draw_set_transform(at, deg_to_rad(tilt_deg))
	draw_texture_rect(BOARD, Rect2(-BOARD_SIZE / 2.0, BOARD_SIZE), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
