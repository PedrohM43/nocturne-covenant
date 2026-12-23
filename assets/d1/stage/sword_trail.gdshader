shader_type canvas_item;
render_mode unshaded;

// Sleek dark-anime crimson-steel kinetic blade smear ribbon for Kaelen's "Golpe de Ferro".
// Ribbon UV convention:
//   UV.x = 0.0 at live steel blade leading edge -> 1.0 at fading trail tail
//   UV.y = 0.0 at blade base (crossguard) -> 1.0 at razor blade tip

uniform float flow_time = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float impact_heat : hint_range(0.0, 1.5) = 0.0;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;

varying vec4 v_color;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.54;
	for (int i = 0; i < 3; i++) {
		v += a * noise2d(p);
		p = p * 2.12 + vec2(4.3, 2.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	v_color = COLOR;
}

void fragment() {
	float u = clamp(UV.x, 0.0, 1.0); // 0 = live blade edge, 1 = tail
	float v = clamp(UV.y, 0.0, 1.0); // 0 = hilt/base, 1 = blade tip

	float t_flow = flow_time * mix(0.25, 1.0, motion_scale);
	// High-velocity longitudinal steel-slash striations parallel to swing arc
	float streak_n = fbm(vec2(u * 3.8 - t_flow * 6.0, v * 15.0));
	float fine_n = noise2d(vec2(u * 8.5 - t_flow * 10.5, v * 28.0 + streak_n * 1.2));

	// Sculpted crescent taper: longest at outer blade tip (v->1), gracefully retreating near hilt (v->0)
	float tail_len = mix(0.30, 0.96, pow(v, 0.72)) - (streak_n - 0.5) * 0.20;
	float tail_fade = 1.0 - smoothstep(tail_len * 0.26, max(tail_len, 0.10), u);
	float lead_soft = smoothstep(0.0, 0.022, u);

	// Crisp feather near hilt and anti-aliased outer razor tip boundary
	float base_fade = smoothstep(0.08, 0.48 + u * 0.24, v);
	float tip_guard = 1.0 - smoothstep(0.955, 1.0, v);
	float blade_env = base_fade * tip_guard;

	// 1. Razor-thin specular steel flash hugging the moving edge (NO solid white blob!)
	float razor_steel = exp(-pow(u / 0.036, 1.75)) * smoothstep(0.32, 0.96, v);
	float outer_rim = exp(-pow((1.0 - v) / 0.085, 2.0)) * exp(-pow(u / 0.34, 1.35));

	// 2. Sculpted crimson-scarlet kinetic speed-lines sweeping cleanly behind the steel
	float speed_lines = smoothstep(0.28, 0.84, streak_n * 0.68 + fine_n * 0.46);
	float mid_arc = exp(-pow(u / 0.42, 1.30)) * (0.30 + 0.78 * speed_lines) * pow(v, 0.85);
	float tail_wisp = exp(-pow(u / 0.76, 1.15)) * smoothstep(0.42, 0.88, streak_n) * pow(v, 1.15);

	// 3. Dark gothic obsidian-blood ink accent lines for dark-anime illustration weight
	float ink_streak = smoothstep(0.54, 0.82, 1.0 - abs(streak_n - 0.48) * 3.4) * smoothstep(0.08, 0.34, u) * tail_fade * pow(v, 0.90);

	// 4. Incandescent ember sparks trailing off the razor tip at impact
	float spark_flecks = smoothstep(0.80, 0.95, fine_n * smoothstep(0.55, 0.98, v)) * (1.0 - u) * (0.35 + 0.75 * impact_heat);

	vec3 col_ink = vec3(0.06, 0.008, 0.018);
	vec3 col_crimson = vec3(0.68, 0.045, 0.11);
	vec3 col_scarlet = vec3(0.96, 0.16, 0.14);
	vec3 col_ember = vec3(1.0, 0.48, 0.20);
	vec3 col_steel = vec3(0.94, 0.96, 1.0);

	vec3 rgb = col_crimson * (tail_wisp * 0.98 + mid_arc * 0.84)
			 + col_scarlet * (mid_arc * 1.12 + outer_rim * 0.86)
			 + col_ember * (outer_rim * (0.30 + 0.50 * impact_heat) + spark_flecks * 0.95)
			 + col_steel * (razor_steel * (0.98 + 0.22 * impact_heat) + outer_rim * 0.46);

	rgb = mix(rgb, col_ink, ink_streak * 0.52 * (1.0 - razor_steel));
	rgb *= intensity * v_color.rgb;

	float body_a = clamp(
		razor_steel * 0.95
		+ outer_rim * 0.84
		+ mid_arc * 0.80
		+ tail_wisp * 0.55
		+ ink_streak * 0.56
		+ spark_flecks * 0.72,
		0.0,
		0.95
	);
	float alpha = body_a * lead_soft * tail_fade * blade_env * clamp(intensity, 0.0, 1.0) * v_color.a;
	COLOR = vec4(rgb, clamp(alpha, 0.0, 1.0));
}
