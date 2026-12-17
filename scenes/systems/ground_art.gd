class_name GroundArt
extends TileMapLayer
## Draws a level's terrain from the shared 2x line-art atlas (assets/art/tiles/ground.png).
## The level's own "Tiles" layer keeps the collisions and is only made invisible, so
## scenes never need rebuilding for new ground art. The outer border of every room is
## drawn as bare paper: rooms are an open page, not a framed box.

const ATLAS := preload("res://assets/art/tiles/ground.png")
const CELL := 64
const TILE := 32
const ONE_WAY := Vector2i(3, 4)
const PAPER := Vector2i(3, 3)
## How far the painted line reaches into a cell.
const LINE := 13.0

var _source: TileMapLayer
var _corners: Array[Rect2] = []  # where to draw, paired with _corner_art
var _corner_art: Array[Rect2] = []


static func cover(tiles: TileMapLayer, rooms: Array[Room]) -> GroundArt:
	var art := GroundArt.new()
	art.name = "GroundArt"
	art._source = tiles
	art.tile_set = _tileset()
	art.scale = Vector2.ONE * TILE / CELL
	art.collision_enabled = false
	tiles.self_modulate.a = 0.0
	tiles.add_child(art)
	for room in rooms:
		art._draw_room(room)
	# A child, because a tile layer paints its tiles over its own _draw.
	var joints := Node2D.new()
	joints.draw.connect(art._draw_corners.bind(joints))
	art.add_child(joints)
	return art


static func _tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(CELL, CELL)
	var src := TileSetAtlasSource.new()
	src.texture = ATLAS
	src.texture_region_size = Vector2i(CELL, CELL)
	ts.add_source(src, 0)
	for i in 20:
		src.create_tile(Vector2i(i % 4, i / 4))
	return ts


func _draw_room(room: Room) -> void:
	var origin := Vector2i(roundi(room.position.x / TILE), roundi(room.position.y / TILE))
	var cols := int(room.view_size.x / TILE)
	var rows := ceili(room.view_size.y / TILE)
	for y in rows:
		for x in cols:
			var cell := origin + Vector2i(x, y)
			var atlas := _source.get_cell_atlas_coords(cell)
			if atlas == Vector2i(-1, -1):
				continue
			if y == 0:
				atlas = PAPER
			elif x == 0 or x == cols - 1:
				atlas = _side_cell(cell + Vector2i(1 if x == 0 else -1, 0))
			set_cell(cell, 0, atlas)
			_join_corners(cell, Rect2i(origin, Vector2i(cols, rows)))


func _open(cell: Vector2i, room: Rect2i) -> bool:
	if not room.has_point(cell):
		return false
	var atlas := _source.get_cell_atlas_coords(cell)
	return atlas == Vector2i(-1, -1) or atlas == ONE_WAY


## Sixteen neighbour masks can't show an inside corner (only the diagonal is open), so the
## two lines meeting there would leave a gap: patch it with the outside corner of cell 0.
func _join_corners(cell: Vector2i, room: Rect2i) -> void:
	if _open(cell, room) or cell.y == room.position.y or cell.x == room.position.x or cell.x == room.end.x - 1:
		return
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var at := cell + d
		# Nothing on the border itself: those lines run on to the edge of the page.
		if not room.grow(-1).has_point(at) or not _open(at, room):
			continue
		if _open(cell + Vector2i(d.x, 0), room) or _open(cell + Vector2i(0, d.y), room):
			continue
		var corner := Vector2(0.0 if d.x < 0 else CELL - LINE, 0.0 if d.y < 0 else CELL - LINE)
		_corners.append(Rect2(Vector2(cell * CELL) + corner, Vector2(LINE, LINE)))
		_corner_art.append(Rect2(corner, Vector2(LINE, LINE)))


func _draw_corners(canvas: Node2D) -> void:
	for i in _corners.size():
		canvas.draw_texture_rect_region(ATLAS, _corners[i], _corner_art[i])


## A side-wall cell carries on the ground line of the cell beside it, or is bare paper.
func _side_cell(inner: Vector2i) -> Vector2i:
	var atlas := _source.get_cell_atlas_coords(inner)
	if atlas == Vector2i(-1, -1) or atlas == ONE_WAY or atlas.y > 3:
		return PAPER
	var mask := (atlas.y * 4 + atlas.x) | 2 | 8
	return Vector2i(mask % 4, mask / 4)
