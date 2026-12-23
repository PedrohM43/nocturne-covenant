// Camada de energia aditiva com teto de emissao e pulsacao irregular.
shader_type canvas_item;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float emission_cap : hint_range(0.3, 1.0) = 0.88;
uniform float speed = 1.0;
uniform float phase = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float pulse = 0.88 + 0.12 * sin(TIME * speed * 2.1 + phase) + 0.06 * sin(TIME * speed * 5.3 + phase * 2.0);
	c.rgb = min(c.rgb * intensity * pulse, vec3(emission_cap));
	COLOR = c;
}
