extends Node2D
## Runtime masks separate decorative ink from neighboring art on the source sheet.
var texture: Texture2D
var source := Rect2()
var destination := Rect2()
var reject_yellow := false
var reject_red := false
func _ready() -> void:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform bool reject_yellow = false;
uniform bool reject_red = false;
void fragment() {
 vec4 c = texture(TEXTURE, UV) * COLOR;
 bool yellow = c.r > 0.65 && c.g > 0.5 && c.b < 0.65 && c.g > c.b * 1.35;
 bool red = c.r > c.g * 1.3 && c.r > c.b * 1.2;
 if ((reject_yellow && yellow) || (reject_red && red)) { c.a = 0.0; }
 COLOR = c;
}"""
	var ink := ShaderMaterial.new()
	ink.shader = shader
	ink.set_shader_parameter("reject_yellow",reject_yellow)
	ink.set_shader_parameter("reject_red",reject_red)
	material = ink
func _draw() -> void:
	if texture: draw_texture_rect_region(texture,destination,source)
