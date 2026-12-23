// Resposta de luz localizada: mascara de luz modula brilho sem estourar.
shader_type canvas_item;
uniform sampler2D light_mask : filter_linear_mipmap;
uniform vec3 light_col : source_color = vec3(0.72, 0.45, 1.0);
uniform float intensity : hint_range(0.0, 1.5) = 0.6;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float m = texture(light_mask, UV).r;
	c.rgb += light_col * m * intensity * (1.0 - c.rgb);
	COLOR = c;
}
