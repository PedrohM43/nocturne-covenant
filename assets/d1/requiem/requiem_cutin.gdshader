shader_type canvas_item;
render_mode unshaded;

// Diagonal gothic eyes cut-in shader for Sera's Suprema ("Réquiem do Véu Abissal").
// Clips to a -5.5 deg parallelogram band aligned with suprema_moldura_diagonal.png,
// frames sera_eyes_cutin.png on the left-center with crimson iris glow and arcane
// filaments, and dissolves seamlessly into a dark violet nebula on the right for title text.

uniform float open_amount : hint_range(0.0, 1.0) = 1.0;
uniform float band_center_y_px = 274.0;
uniform float band_half_h_px = 116.0;
uniform float band_slope = -0.09629;
uniform float slide_offset_px = 0.0;
uniform float zoom_amount : hint_range(0.85, 1.35) = 1.0;
uniform float iris_glow : hint_range(0.0, 2.5) = 1.25;
uniform float sheen_pos : hint_range(-0.5, 1.8) = 0.25;
uniform float streak_strength : hint_range(0.0, 1.5) = 0.85;
uniform float flow_time = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * noise2d(p);
		p = p * 2.05 + vec2(11.3, 7.1);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = UV * vec2(1920.0, 1080.0);
	float y_mid = band_center_y_px + (px.x - 960.0) * band_slope;
	float rel_y = px.y - y_mid;
	float half_h = max(band_half_h_px * open_amount, 0.001);

	// Crisp anti-aliased diagonal parallelogram mask.
	float dist_edge = abs(rel_y);
	float band_mask = (1.0 - smoothstep(max(half_h - 2.2, 0.0), half_h + 0.8, dist_edge)) * step(0.01, open_amount);

	// Subtle dark violet drop shadow just outside the diagonal slice for depth against live arena.
	float outer_shadow = (1.0 - smoothstep(half_h, half_h + 26.0, dist_edge)) * (1.0 - band_mask) * 0.58 * open_amount;

	// Local band coordinates (x: 0..1 left-to-right, y: -1..1 top-to-bottom along slant).
	float norm_y = clamp(rel_y / max(band_half_h_px, 1.0), -1.2, 1.2);

	// Procedural dark obsidian-violet nebula backing (rich canvas for right-hand serif title).
	vec2 neb_p = vec2(UV.x * 4.4 - flow_time * 0.28, norm_y * 2.1 + flow_time * 0.10);
	float n1 = fbm(neb_p);
	float n2 = fbm(neb_p * 1.9 + vec2(n1 * 1.5, -flow_time * 0.35));
	vec3 bg_col = vec3(0.045, 0.016, 0.095);
	bg_col += vec3(0.24, 0.05, 0.44) * smoothstep(0.32, 0.82, n1) * 0.72;
	bg_col += vec3(0.56, 0.09, 0.46) * smoothstep(0.48, 0.88, n2) * (0.45 + 0.35 * UV.x);
	// Darken center-right slightly so ivory-gold "Réquiem do Véu Abissal" pops with razor contrast.
	float title_pocket = smoothstep(0.50, 0.62, UV.x) * (1.0 - smoothstep(0.95, 1.0, UV.x)) * (1.0 - smoothstep(0.28, 0.95, abs(norm_y)));
	bg_col = mix(bg_col, bg_col * 0.48 + vec3(0.026, 0.006, 0.055), title_pocket * 0.72);

	// Map sera_eyes_cutin.png (1344x756) onto the left-center of the diagonal slice.
	float art_w = 1160.0 * zoom_amount;
	float art_h = art_w * (756.0 / 1344.0);
	vec2 art_anchor_px = vec2(618.0 + slide_offset_px, band_center_y_px + (618.0 - 960.0) * band_slope);
	vec2 art_uv = vec2(0.48, 0.555) + (px - art_anchor_px) / vec2(art_w, art_h);

	vec2 clamped_uv = clamp(art_uv, vec2(0.002), vec2(0.998));
	vec3 art_rgb = texture(TEXTURE, clamped_uv).rgb;

	// Soft organic feathered dissolve into the obsidian-violet nebula on left & right portrait margins.
	float in_y = smoothstep(0.0, 0.04, art_uv.y) * (1.0 - smoothstep(0.96, 1.0, art_uv.y));
	float left_fade = smoothstep(0.01, 0.14, art_uv.x);
	float right_edge = 0.86 + (n2 - 0.5) * 0.14;
	float right_fade = 1.0 - smoothstep(right_edge - 0.16, right_edge + 0.03, art_uv.x);
	float screen_right_guard = 1.0 - smoothstep(0.51, 0.62, UV.x);
	float art_weight = in_y * left_fade * right_fade * screen_right_guard;

	// Boost portrait micro-contrast & gothic moonlight vibrancy subtly.
	art_rgb = pow(max(art_rgb, vec3(0.0)), vec3(0.96)) * vec3(1.03, 0.99, 1.06);

	// Crimson iris luminosity flare strictly localized on Sera's left (0.380, 0.645) & right (0.562, 0.506) eyes.
	float d_left = length((art_uv - vec2(0.380, 0.645)) * vec2(1.0, 1.55));
	float d_right = length((art_uv - vec2(0.562, 0.506)) * vec2(1.0, 1.55));
	float eye_zone = clamp(exp(-d_left * d_left / 0.0026) + exp(-d_right * d_right / 0.0028), 0.0, 1.0);
	float red_purity = smoothstep(0.14, 0.44, art_rgb.r - max(art_rgb.g, art_rgb.b)) * smoothstep(0.28, 0.65, art_rgb.r);
	float pulse = 0.86 + 0.14 * sin(flow_time * 9.5);
	vec3 iris_boost = vec3(1.0, 0.09, 0.24) * (red_purity * eye_zone * 0.95 + exp(-d_left * d_left / 0.00055) * 0.28 + exp(-d_right * d_right / 0.00062) * 0.34) * iris_glow * pulse;

	// Delicate horizontal anamorphic crimson glint across each pupil.
	float glint_l = exp(-abs(art_uv.y - 0.645) * 140.0) * exp(-abs(art_uv.x - 0.380) * 18.0);
	float glint_r = exp(-abs(art_uv.y - 0.506) * 140.0) * exp(-abs(art_uv.x - 0.562) * 16.0);
	iris_boost += vec3(1.0, 0.35, 0.52) * (glint_l * 0.45 + glint_r * 0.62) * iris_glow * pulse;

	vec3 col = mix(bg_col, art_rgb + iris_boost, art_weight);

	// Diagonal electric violet-crimson motion streaks & arcane filaments sweeping along the slash.
	float lane = noise2d(vec2(norm_y * 14.0, UV.x * 1.6 - flow_time * 3.8));
	float streak = pow(smoothstep(0.64, 0.96, lane), 2.4) * smoothstep(0.10, 0.72, abs(norm_y));
	float right_filament = smoothstep(0.56, 0.92, fbm(vec2(UV.x * 7.5 - flow_time * 1.8, norm_y * 4.5))) * smoothstep(0.42, 0.78, UV.x);
	col += vec3(0.76, 0.26, 1.0) * streak * 0.52 * streak_strength;
	col += vec3(0.96, 0.24, 0.68) * right_filament * 0.48 * streak_strength;

	// Sweeping diagonal gold-lavender arcane sheen across the banner (subtle refined glint).
	float diag_coord = UV.x + norm_y * 0.08;
	float sheen_d = abs(diag_coord - sheen_pos);
	float sheen_core = exp(-sheen_d * sheen_d / 0.0014);
	float sheen_wide = exp(-sheen_d * sheen_d / 0.011);
	col += vec3(1.0, 0.90, 0.76) * sheen_core * 0.30 + vec3(0.72, 0.34, 1.0) * sheen_wide * 0.14;

	// Inner violet-gold rim luminance hugging top & bottom diagonal borders.
	float inner_rim = smoothstep(0.72, 0.98, abs(norm_y));
	col += mix(vec3(0.66, 0.26, 0.98), vec3(0.96, 0.80, 0.48), smoothstep(0.88, 0.99, abs(norm_y))) * inner_rim * 0.55;

	// Opening hairline flash when open_amount is small (clean blade-slash reveal).
	float slash_glow = (1.0 - smoothstep(0.05, 0.42, open_amount)) * 0.85;
	col += vec3(0.95, 0.76, 1.0) * slash_glow;

	vec3 out_rgb = mix(vec3(0.02, 0.006, 0.045), col, band_mask);
	float out_alpha = clamp(band_mask + outer_shadow, 0.0, 1.0) * fade_alpha;
	COLOR = vec4(out_rgb, out_alpha);
}
