extends Node2D
## Runtime masks separate decorative ink from neighboring art on the source sheet.
var texture: Texture2D
var source := Rect2()
var destination := Rect2()
var reject_yellow := false
var reject_red := false
var reject_blue := false
var yellow_keep := Rect2()
func _ready() -> void:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform bool reject_yellow = false;
uniform bool reject_red = false;
uniform bool reject_blue = false;
varying vec4 ink_modulate;
void vertex() { ink_modulate = COLOR; }
uniform vec4 yellow_keep;
void fragment() {
 vec4 c = texture(TEXTURE, UV);
 bool yellow = c.r > 0.65 && c.g > 0.5 && c.g - c.b > 0.025 && c.g - c.b > (c.r - c.g) * 1.5;
 bool keep = UV.x >= yellow_keep.x && UV.y >= yellow_keep.y && UV.x <= yellow_keep.z && UV.y <= yellow_keep.w;
 bool blue = c.b > c.r * 1.03 && c.b > c.g * 1.03;
 bool red = c.r > c.g * 1.03 && c.r > c.b * 1.03;
 if ((reject_yellow && yellow && !keep) || (reject_red && red) || (reject_blue && blue)) { c.a = 0.0; }
 if (min(c.r,min(c.g,c.b)) > 0.94) { c.a = 0.0; }
 COLOR = c * ink_modulate;
}"""
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.set_shader_parameter("reject_yellow",reject_yellow)
	ink.set_shader_parameter("reject_red",reject_red)
	ink.set_shader_parameter("reject_blue",reject_blue)
	var a := yellow_keep.position/texture.get_size()
	var b := yellow_keep.end/texture.get_size()
	ink.set_shader_parameter("yellow_keep",Vector4(a.x,a.y,b.x,b.y))
	material = ink
func _draw() -> void:
	if texture: draw_texture_rect_region(texture,destination,source)
