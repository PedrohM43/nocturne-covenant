// Moldura/foil com a mesma perspectiva da ilustracao (5.10): a moldura
// acompanha a inclinacao, reflete luz especular e acende a energia do dono
// sem cobrir titulo/custo/descricao (interior da moldura e transparente).
shader_type canvas_item;

uniform vec2 tilt = vec2(0.0);
uniform float hover_amt : hint_range(0.0, 1.0) = 0.0;
uniform float energy_amt : hint_range(0.0, 1.6) = 0.0;
uniform vec4 energy_col : source_color = vec4(1.0, 0.82, 0.45, 1.0);
uniform float dissolve_amt : hint_range(0.0, 1.2) = 0.0;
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
	vec2 c = UV - vec2(0.5);
	float denom = 1.0 + tilt.x * c.x * 0.60 + tilt.y * c.y * 0.60;
	vec2 puv = vec2(0.5) + c / max(0.55, denom);
	vec4 src = texture(TEXTURE, clamp(puv, 0.001, 0.999));
	vec3 col = src.rgb;
	// Especular metalico viajando com a inclinacao.
	float diag = UV.x * 0.72 + UV.y * 0.45;
	float spec_pos = 0.5 + tilt.x * 0.55 + tilt.y * 0.30;
	float spec = exp(-pow((diag - spec_pos) * 3.6, 2.0));
	col += vec3(1.0, 0.94, 0.80) * spec * (0.10 + 0.38 * hover_amt) * src.a;
	// Energia do dono percorrendo a ornamentacao (pulso lento).
	float run = 0.5 + 0.5 * sin((UV.x + UV.y) * 14.0 - TIME * 2.4 + seed * 9.0);
	col += energy_col.rgb * run * energy_amt * 0.22 * src.a;
	float alpha = src.a * COLOR.a;
	if (dissolve_amt > 0.001) {
		float n = vnoise(UV * 26.0 + seed * 31.0) * 0.72 + vnoise(UV * 64.0) * 0.28;
		float field = n * 0.78 + (1.0 - UV.y) * 0.30;
		if (field < dissolve_amt - 0.055) {
			alpha = 0.0;
		} else if (field < dissolve_amt + 0.02) {
			col = mix(energy_col.rgb * 1.6, col, smoothstep(dissolve_amt - 0.055, dissolve_amt + 0.02, field));
		}
	}
	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), alpha);
}
