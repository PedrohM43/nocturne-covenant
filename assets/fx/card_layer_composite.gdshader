// Composicao de camada com compressao suave de highlights (5.14):
// preserva cromaticidade violeta/magenta, sem nucleos brancos grandes.
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float highlight_knee : hint_range(0.5, 1.0) = 0.82;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = max(c.r, max(c.g, c.b));
	float soft = l > highlight_knee ? highlight_knee + (l - highlight_knee) * 0.35 : l;
	c.rgb *= (l > 0.001 ? soft / l : 1.0) * intensity;
	COLOR = c;
}
