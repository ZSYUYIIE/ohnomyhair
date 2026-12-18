shader_type canvas_item;
// The friends' faces are painted pure white. Here they become the sheet of paper the game
// is drawn on, so a face has the paper's colour and creases and still hides what is behind.
uniform sampler2D paper : filter_linear;

void fragment() {
	vec4 wax = texture(TEXTURE, UV);
	float bare = smoothstep(0.90, 0.985, min(wax.r, min(wax.g, wax.b)));
	COLOR.rgb *= mix(vec3(1.0), texture(paper, SCREEN_UV).rgb, bare);
}
