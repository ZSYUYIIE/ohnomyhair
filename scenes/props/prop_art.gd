class_name PropArt
## Hand-drawn prop textures (tools/art/make_l1_art.py) for props that come in any size:
## each is a nine-slice, so the inked border keeps its width and the middle tiles.

static var _styles := {}


## The picture painted for exactly this size (assets/art/obstacles/<kind>_<w>x<h>.png, 2x with
## a 16 px margin all round), or the closest one of its kind. Draw it in sized_rect().
static func sized(kind: String, size: Vector2) -> Texture2D:
	var key := "%s_%dx%d" % [kind, size.x, size.y]
	if not _sized.has(key):
		var best := ""
		var miss := INF
		for other: Vector2i in SIZES[kind]:
			var d := absf(other.x - size.x) * 4.0 + absf(other.y - size.y)
			if d < miss:
				miss = d
				best = "res://assets/art/obstacles/%s_%dx%d.png" % [kind, other.x, other.y]
		_sized[key] = load(best)
	return _sized[key]


static func sized_rect(size: Vector2) -> Rect2:
	return Rect2(Vector2(-8, -8), size + Vector2(16, 16))


const SIZES := {
	"gel": [Vector2i(64, 160), Vector2i(64, 192), Vector2i(64, 256), Vector2i(64, 416)],
	"staff_door": [Vector2i(32, 96), Vector2i(32, 128), Vector2i(32, 160), Vector2i(32, 448)],
	"block": [Vector2i(64, 32), Vector2i(320, 32), Vector2i(64, 96), Vector2i(32, 128), Vector2i(32, 192)],
}
static var _sized := {}


static func gloss(canvas: CanvasItem, area: Rect2, color: Color, radius := 10) -> void:
	var skin := UiTheme.card(color, UiTheme.INK, 3, radius, 0)
	skin.shadow_size = 2
	skin.shadow_color = Color(0.15, 0.06, 0.22, 0.28)
	skin.shadow_offset = Vector2(2, 4)
	canvas.draw_style_box(skin, area)
	var shine := UiTheme.card(color.lightened(0.35), Color.TRANSPARENT, 0, maxi(radius - 4, 2), 0)
	canvas.draw_style_box(shine, Rect2(area.position + Vector2(5, 4), Vector2(maxf(area.size.x - 10, 2), minf(area.size.y * 0.19, 8))))


## A cached StyleBoxTexture for `path`; `margin` px at each edge never stretch.
static func nine_slice(path: String, margin: float) -> StyleBoxTexture:
	if not _styles.has(path):
		var sb := StyleBoxTexture.new()
		sb.texture = load(path)
		sb.set_texture_margin_all(margin)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		_styles[path] = sb
	return _styles[path]
