class_name GroundArt
extends Node2D
## Draws a level's terrain as one wobbly crayon line along every edge (art: assets/art/ground/,
## painted at 2x). The level's own "Tiles" layer keeps the collisions and is only made
## invisible, so scenes never need rebuilding for new ground art. The outer border of every
## room is bare paper: rooms are an open page, not a framed box.

const LINES := [preload("res://assets/art/ground/line_1.png"), preload("res://assets/art/ground/line_2.png"),
	preload("res://assets/art/ground/line_3.png"), preload("res://assets/art/ground/line_4.png"),
	preload("res://assets/art/ground/line_5.png"), preload("res://assets/art/ground/line_6.png")]
## Jump-through shelves by length in tiles.
const SHELVES := {2: preload("res://assets/art/ground/shelf_2.png"), 3: preload("res://assets/art/ground/shelf_3.png"),
	4: preload("res://assets/art/ground/shelf_4.png")}
const PAPER := preload("res://assets/art/ui/paper.webp")
const TILE := 32
const ONE_WAY := Vector2i(3, 4)
## The line's middle sits this far inside the solid, so feet rest on top of the wax.
const INSET := 2.0
## Lines run on past a corner a little, like a hand that doesn't stop in time.
const OVERSHOOT := 4.0

var _source: TileMapLayer
var _fills: Array[Rect2] = []
## Each line: where it starts, its direction, its length and the side the solid is on.
var _edges: Array[Dictionary] = []
var _shelves: Array[Rect2i] = []


static func cover(tiles: TileMapLayer, rooms: Array[Room]) -> GroundArt:
	var art := GroundArt.new()
	art.name = "GroundArt"
	art._source = tiles
	tiles.self_modulate.a = 0.0
	tiles.add_child(art)
	for room in rooms:
		art._read_room(room)
	# Blank paper inside the ground hides what waits there (a step before its lever is pulled).
	var paper := Node2D.new()
	var page := ShaderMaterial.new()
	page.shader = Shader.new()
	page.shader.code = "shader_type canvas_item;\nuniform sampler2D paper : filter_linear;\nvoid fragment() { COLOR = texture(paper, SCREEN_UV); }"
	page.set_shader_parameter("paper", PAPER)
	paper.material = page
	paper.draw.connect(func():
		for r in art._fills: paper.draw_rect(r, Color.WHITE))
	art.add_child(paper)
	var lines := Node2D.new()
	lines.draw.connect(art._draw_lines.bind(lines))
	art.add_child(lines)
	return art


func _read_room(room: Room) -> void:
	var origin := Vector2i(roundi(room.position.x / TILE), roundi(room.position.y / TILE))
	var cols := int(room.view_size.x / TILE)
	var rows := ceili(room.view_size.y / TILE)
	var solid := func(x: int, y: int) -> bool:
		# The side walls only carry on the ground beside them; the ceiling has no line.
		var atlas := _source.get_cell_atlas_coords(origin + Vector2i(clampi(x, 1, cols - 2), y))
		return atlas != Vector2i(-1, -1) and atlas != ONE_WAY
	for y in rows:
		var from := 0
		while from < cols:
			var to := from
			while to < cols and (y == 0 or solid.call(to, y)): to += 1
			if to > from: _fills.append(Rect2(Vector2(origin + Vector2i(from, y)) * TILE, Vector2(to - from, 1) * TILE))
			from = maxi(to, from + 1)
	# Floors and undersides.
	for y in range(2, rows):
		var x := 0
		while x < cols:
			var side := int(solid.call(x, y)) - int(solid.call(x, y - 1))
			var to := x + 1
			while to < cols and int(solid.call(to, y)) - int(solid.call(to, y - 1)) == side: to += 1
			if side != 0:
				_edges.append({"at": Vector2(origin + Vector2i(x, y)) * TILE + Vector2(0, side * INSET), "along": Vector2.RIGHT, "length": float(to - x) * TILE})
			x = to
	# Walls.
	for x in range(2, cols - 1):
		var y := 1
		while y < rows:
			var side := int(solid.call(x, y)) - int(solid.call(x - 1, y))
			var to := y + 1
			while to < rows and int(solid.call(x, to)) - int(solid.call(x - 1, to)) == side: to += 1
			if side != 0:
				_edges.append({"at": Vector2(origin + Vector2i(x, y)) * TILE + Vector2(side * INSET, 0), "along": Vector2.DOWN, "length": float(to - y) * TILE})
			y = to
	for y in rows:
		var x := 0
		while x < cols:
			var to := x
			while to < cols and _source.get_cell_atlas_coords(origin + Vector2i(to, y)) == ONE_WAY: to += 1
			if to > x: _shelves.append(Rect2i(origin + Vector2i(x, y), Vector2i(to - x, 1)))
			x = maxi(to, x + 1)


func _draw_lines(canvas: Node2D) -> void:
	for shelf in _shelves:
		var art: Texture2D = SHELVES.get(shelf.size.x, SHELVES[4])
		canvas.draw_texture_rect(art, Rect2(Vector2(shelf.position) * TILE - Vector2(8, 8), Vector2(shelf.size.x * TILE + 16, 32)), false)
	for edge in _edges:
		_draw_edge(canvas, edge.at - edge.along * OVERSHOOT, edge.along, edge.length + OVERSHOOT * 2.0)
	canvas.draw_set_transform(Vector2.ZERO)


## Lays painted lines end to end. Which one, and whether it is flipped, depends only on the
## place, so no two edges look alike and nothing shimmers.
func _draw_edge(canvas: Node2D, at: Vector2, along: Vector2, length: float) -> void:
	var done := 0.0
	while done < length:
		var pick := absi(hash(Vector3i(roundi(at.x), roundi(at.y), roundi(done)))) % 24
		var art: Texture2D = LINES[pick % 6]
		var size := art.get_size()
		var piece := minf(length - done, size.x / 2.0)
		var flip := Vector2(-1.0 if pick >= 12 else 1.0, -1.0 if pick % 12 >= 6 else 1.0)
		canvas.draw_set_transform(at + along * (done + piece * 0.5), along.angle(), flip)
		# Unflipped, the painted end sits on the edge's start; flipped, on its end.
		canvas.draw_texture_rect_region(art, Rect2(-piece * 0.5, -size.y / 4.0, piece, size.y / 2.0), Rect2(0, 0, piece * 2.0, size.y))
		done += piece
