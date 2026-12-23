// Parallax por profundidade: desloca UV conforme tilt e depth_map.
shader_type canvas_item;
uniform sampler2D depth_map : filter_linear_mipmap;
uniform vec2 tilt = vec2(0.0);
uniform float amount : hint_range(0.0, 0.05) = 0.012;
void fragment() {
	float d = texture(depth_map, UV).r;
	vec2 uv = UV + tilt * amount * (d - 0.5);
	COLOR = texture(TEXTURE, uv) * COLOR;
}
