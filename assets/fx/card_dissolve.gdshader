// Dissolucao magica reutilizavel (exaustao 5.10): ruido procedural, limiar
// direcional de baixo para cima e borda emissiva na cor da energia.
shader_type canvas_item;

uniform float dissolve_amt : hint_range(0.0, 1.2) = 0.0;
uniform vec4 energy_col : source_color = vec4(1.0, 0.55, 0.30, 1.0);
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float n = vnoise(UV * 26.0 + seed * 31.0) * 0.72 + vnoise(UV * 64.0) * 0.28;
	float field = n * 0.78 + (1.0 - UV.y) * 0.30;
	float alpha = src.a * COLOR.a;
	vec3 col = src.rgb;
	if (field < dissolve_amt - 0.055) {
		alpha = 0.0;
	} else if (field < dissolve_amt + 0.02) {
		col = mix(energy_col.rgb * 1.7, col, smoothstep(dissolve_amt - 0.055, dissolve_amt + 0.02, field));
	}
	COLOR = vec4(col, alpha);
}
