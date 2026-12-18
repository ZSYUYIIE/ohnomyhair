class_name RollingDryer
extends CharacterBody2D
## A salon dryer on a wheeled cart. A pompadour dash into it sends it rolling the way he
## was going, until a wall or a Stopper wedge stops it; nobody else can move it, and it
## never blocks anyone (only walls and wedges block it). Its column of warm air (a
## HairDryer child) reaches up to the first solid ceiling above it, so parked under a
## shelf it only puffs at the shelf's underside. Origin is the cart's bottom centre.

@export var roll_speed := 300.0
@export var column_max := 480.0

const CART := preload("res://assets/art/props/dryer_cart.png")
const CART_SIZE := Vector2(72, 32)
const WIDTH := 64.0
## Riding on the cart: the dryer's base sits this far above the floor.
const DECK := 22.0

var dryer: HairDryer
var rolling := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.WORLD | Layers.INTERACTABLES
	Player.add_rect_shape(self, Vector2(WIDTH - 8.0, 20.0), Vector2(0, -10))
	dryer = HairDryer.new()
	dryer.name = "Dryer"
	add_child(dryer)


func _physics_process(delta: float) -> void:
	velocity.y += 1800.0 * delta
	if not rolling:
		velocity.x = 0.0
		for p: Player in get_tree().get_nodes_in_group("players"):
			if p.alive and p.ability is Pompadour and p.ability.rammed_recently():
				var d := p.global_position - (global_position + Vector2(0, -40))
				if absf(d.x) <= WIDTH / 2.0 + 16.0 and absf(d.y) <= 60.0:
					push(p.ability.dash_direction())
					break
	move_and_slide()
	# Every frame: the tiles' collision isn't there yet on the very first one.
	_fit_column()
	if rolling:
		if is_on_wall():
			rolling = false
			velocity.x = 0.0
			Sound.play("door", 0.0, -6.0)
	queue_redraw()


## Off it goes, toward `direction` (+1 right, -1 left).
func push(direction: float) -> void:
	if direction == 0.0: return
	rolling = true
	velocity.x = direction * roll_speed
	Sound.play("dash", 0.0, -4.0)


## The warm-air column: from the deck up to the first solid thing above (or column_max).
func _fit_column() -> void:
	var from := global_position + Vector2(0, -DECK - 2.0)
	var ray := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, -column_max), Layers.WORLD)
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	var height: float = (from.y - hit.position.y) if not hit.is_empty() else column_max
	height = maxf(height, HairDryer.ART_SIZE.y)
	if is_equal_approx(dryer.size.y, height) and dryer.position.x == -WIDTH / 2.0:
		return   # unchanged: resizing the zone every frame would re-fire enter/exit
	dryer.size = Vector2(WIDTH, height)
	dryer.position = Vector2(-WIDTH / 2.0, -DECK - height)
	dryer.refit()


func _draw() -> void:
	draw_texture_rect(CART, Rect2(Vector2(-CART_SIZE.x / 2.0, -CART_SIZE.y + 4.0), CART_SIZE), false)
