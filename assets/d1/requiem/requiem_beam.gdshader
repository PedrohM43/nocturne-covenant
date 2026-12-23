shader_type canvas_item;
render_mode unshaded;

// Colossal Abyssal Veil Torrent & Dimensional Rift Beam shader (Beat 4: 2.60s - 3.10s).
// Roaring cohesive jet: pitch-obsidian dimensional void core torn with incandescent
// lavender-white fracture lightning, high-speed longitudinal violet-crimson veil-flame
// striations, and tight domain-warped dark silk tendrils hugging the torrent.

uniform float flow_time = 0.0;
uniform float beam_progress : hint_range(0.0, 1.0) = 1.0;
uniform float beam_width : hint_range(0.05, 1.5) = 1.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;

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
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		v += a * noise2d(p);
		p = p * 2.06 + vec2(5.7, 3.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float x = UV.x;
	float y = (UV.y - 0.5) * 2.0; // -1..+1 across beam height

	// Soft feather at palm origin (x=0) and rocket-forward leading tip (beam_progress).
	float start_fade = smoothstep(0.0, 0.065, x);
	float tip_pos = max(beam_progress, 0.001);
	float tip_fade = 1.0 - smoothstep(max(tip_pos - 0.09, 0.0), min(tip_pos + 0.025, 1.02), x);
	float end_fade = 1.0 - smoothstep(0.90, 1.0, x);
	float length_mask = start_fade * tip_fade * end_fade;

	// Dramatic gothic perspective expansion from Sera's palm toward Predator's eclipse rift.
	float taper = mix(0.24, 0.92, smoothstep(0.0, 0.72, x)) * mix(1.0, 0.86, smoothstep(0.86, 1.0, x));
	float eff_w = max(0.06, beam_width * taper);

	float t_scroll = flow_time * mix(0.30, 1.0, motion_scale);

	// High-velocity longitudinal veil-fire striations rushing from Sera to Predator.
	float warp = fbm(vec2(x * 4.5 - t_scroll * 7.5, y * 3.2));
	float streak_hi = fbm(vec2(x * 3.2 - t_scroll * 13.5, y * 11.5 + (warp - 0.5) * 2.2));
	float streak_fine = fbm(vec2(x * 5.8 - t_scroll * 17.0, y * 18.0 - (warp - 0.5) * 1.8));
	float crack_n = fbm(vec2(x * 13.0 - t_scroll * 14.0, y * 5.0));

	// Subtle organic edge turbulence (cohesive torrent, NEVER separated hoops).
	float y_turb = y + (warp - 0.5) * 0.14 * eff_w * motion_scale;
	float ay = abs(y_turb) / eff_w;

	// 1. Deep obsidian dimensional rift core down the heart of the beam.
	float void_core = 1.0 - smoothstep(0.10, 0.25, ay);
	// Blazing white-lavender dimensional fracture seam tearing through the black void core.
	float seam_off = (crack_n - 0.5) * 0.18 * eff_w;
	float rift_seam = exp(-pow((y + seam_off) / (0.042 * eff_w + 0.006), 2.0)) * (0.55 + 0.75 * streak_fine);

	// 2. Incandescent crimson-magenta inner veil-fire sheath hugging the void core.
	float sheath = exp(-pow(max(ay - 0.13, 0.0) / 0.17, 2.0)) * (0.58 + 0.78 * streak_hi);

	// 3. Roaring royal-violet plasma outer torrent with roaring flame tongues.
	float flame_edge = smoothstep(0.18, 0.86, streak_hi * 0.72 + streak_fine * 0.45);
	float outer_jet = exp(-pow(ay / 0.52, 2.0)) * (0.35 + 0.85 * flame_edge);
	float wide_halo = exp(-pow(ay / 0.82, 2.0)) * (0.18 + 0.34 * warp);

	// 4. Tight, organic domain-warped crimson & violet silk ribbons twisting close along the jet.
	float env_mid = smoothstep(0.04, 0.22, x) * (1.0 - smoothstep(0.84, 1.0, x));
	float w_p = x * 10.5 - t_scroll * 11.5 + (warp - 0.5) * 3.4;
	float r1 = exp(-pow((y - sin(w_p) * 0.32 * eff_w * env_mid) / (0.022 + 0.010 * eff_w), 2.0)) * (0.5 + 0.6 * streak_fine);
	float r2 = exp(-pow((y - cos(w_p * 1.15 + 1.8) * 0.38 * eff_w * env_mid) / (0.018 + 0.008 * eff_w), 2.0)) * (0.45 + 0.65 * streak_hi);

	// Leading blast head as the torrent rockets forward (2.60 - 2.75s).
	float head_glow = exp(-pow((x - tip_pos + 0.035) / 0.065, 2.0)) * exp(-pow(ay / 0.48, 2.0)) * (1.0 - smoothstep(0.90, 1.0, beam_progress));

	// Compose rich dark gothic palette (deep obsidian -> royal violet -> velvet crimson -> white-gold core).
	vec3 plasma_col = vec3(0.32, 0.05, 0.74) * wide_halo * 1.10
					+ vec3(0.54, 0.10, 0.96) * outer_jet * 1.15
					+ vec3(0.94, 0.12, 0.44) * sheath * 1.28
					+ vec3(1.0, 0.20, 0.42) * r1 * 0.95
					+ vec3(0.80, 0.42, 1.0) * r2 * 0.85
					+ vec3(1.0, 0.88, 0.98) * head_glow * 1.45;

	// Carve true pitch-obsidian abyssal core, then ignite blazing ivory-lavender rift fracture inside it.
	vec3 col = mix(plasma_col, vec3(0.022, 0.004, 0.058), void_core * 0.92);
	col += vec3(1.0, 0.88, 0.98) * rift_seam * 1.42;
	col *= intensity;

	// Vertical quad edge guard guarantees 0.0 alpha before UV.y reaches 0 or 1.
	float v_guard = smoothstep(0.0, 0.15, UV.y) * smoothstep(0.0, 0.15, 1.0 - UV.y);
	float alpha = clamp(max(void_core * 0.98, outer_jet * 0.86 + sheath * 0.80 + wide_halo * 0.52 + (r1 + r2) * 0.55 + rift_seam * 0.95 + head_glow), 0.0, 1.0);
	alpha *= length_mask * v_guard * clamp(intensity, 0.0, 1.0);

	COLOR = vec4(col, alpha);
}
