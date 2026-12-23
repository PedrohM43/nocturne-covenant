shader_type canvas_item;
render_mode unshaded;

// Organic stage shader for the 13 non-skeletal campaign enemies (768x768 RGB on pure black).
// Features:
//   - Morphological bridge-aware black-key alpha (solid obsidian armor interiors, zero black box)
//   - Ground-pinned thoracic breathing & flowing cloak/tentacle/mist undulation
//   - Emissive eye/rune glow breathing, Act 2 color grading & silhouette rim lighting
//   - Directional impact flash, windup tension tremor, broken desaturation + golden fracture cracks
//   - Smooth FBM ember burn-away death dissolution
//   - Built-in wet-stone floor reflection mode (zero black rectangle under reflected enemies!)

uniform float flow_time = 0.0;
uniform float phase_offset = 0.0;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;

// Clean black-keying for RGB-on-black enemy PNGs
uniform float key_low : hint_range(0.0, 0.12) = 0.005;
uniform float key_high : hint_range(0.0, 0.20) = 0.062;
uniform float frame_fade : hint_range(0.0, 0.18) = 0.032;
uniform vec3 shadow_lift = vec3(0.014, 0.012, 0.022);

// Organic breathing & mantle/tentacle undulation
uniform float breath_speed : hint_range(0.4, 5.0) = 1.85;
uniform float breath_amp : hint_range(0.0, 0.025) = 0.0085;
uniform float sway_amp : hint_range(0.0, 0.025) = 0.0095;
uniform float sway_freq : hint_range(0.4, 5.0) = 1.55;

// Emissive arcane / eye pulse
uniform vec4 glow_color : source_color = vec4(1.0, 0.30, 0.42, 1.0);
uniform float glow_strength : hint_range(0.0, 1.5) = 0.38;

// Stage atmosphere, Act 2 grading & status feedback
uniform vec4 act_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.62, 0.72, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.24;
uniform vec4 flash_color : source_color = vec4(1.0, 0.85, 0.75, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float windup_amount : hint_range(0.0, 1.0) = 0.0;
uniform float broken_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_color : source_color = vec4(1.0, 0.26, 0.48, 1.0);

// Wet-stone reflection mode (shares the exact black-key alpha cleanly)
uniform bool is_reflection = false;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.36;
uniform float reflection_fade_span : hint_range(0.15, 0.90) = 0.46;

varying float v_alpha;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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
		p = p * 2.04 + vec2(13.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

float rgb_luma(vec3 rgb) {
	return max(rgb.r, max(rgb.g, rgb.b));
}

float finish_key_alpha(float lum_c, float b1_h, float b1_v, float b2_h, float b2_v, vec2 uv) {
	// Opposing-pair morphological bridge preserves dark obsidian crevices INSIDE the body
	// while keeping exterior pure-black background strictly at alpha = 0 (zero black halo!).
	float bridge = max(max(b1_h, b1_v), max(b2_h, b2_v) * 0.72);
	float eff_lum = max(lum_c, bridge * 0.62);
	float a = smoothstep(key_low, key_high, eff_lum);
	if (frame_fade > 0.001) {
		vec2 edge = min(uv, vec2(1.0) - uv);
		float bx = smoothstep(0.0, frame_fade, edge.x);
		float by_top = smoothstep(0.0, frame_fade, uv.y);
		float by_bot = smoothstep(0.0, frame_fade * 0.55, 1.0 - uv.y);
		a *= bx * by_top * by_bot;
	}
	return a;
}

#define SAMPLE_LUMA(p) rgb_luma(texture(TEXTURE, clamp((p), vec2(0.002), vec2(0.998))).rgb)
#define COMPUTE_KEY_ALPHA(p) finish_key_alpha( \
	SAMPLE_LUMA((p)), \
	min(SAMPLE_LUMA((p) + vec2(0.013, 0.0)), SAMPLE_LUMA((p) - vec2(0.013, 0.0))), \
	min(SAMPLE_LUMA((p) + vec2(0.0, 0.013)), SAMPLE_LUMA((p) - vec2(0.0, 0.013))), \
	min(SAMPLE_LUMA((p) + vec2(0.022, 0.0)), SAMPLE_LUMA((p) - vec2(0.022, 0.0))), \
	min(SAMPLE_LUMA((p) + vec2(0.0, 0.022)), SAMPLE_LUMA((p) - vec2(0.0, 0.022))), \
	(p))

void vertex() {
	v_alpha = COLOR.a;
}

void fragment() {
	vec2 uv = UV;
	float t = flow_time + phase_offset;
	float m = motion_scale;

	// Foot base stays strictly anchored to the wet obsidian stone (UV.y >= 0.88 -> 0 warp).
	float foot_pin = 1.0 - smoothstep(0.76, 0.95, UV.y);

	if (is_reflection) {
		// Wet-stone mirror reflection ripple & graceful distance fade from floor contact
		float dist_ground = max(0.0, 0.985 - UV.y);
		float dist_factor = smoothstep(0.0, reflection_fade_span * 0.45, dist_ground);
		float r_t = flow_time * (1.30 * m);
		float wave = sin(135.0 * UV.y - r_t * 2.1 + 0.65 * sin(38.0 * UV.y + r_t * 0.9));
		float micro = 0.30 * sin(245.0 * UV.y + r_t * 1.4);
		uv.x = clamp(uv.x + (0.003 + 0.0055 * m) * (0.28 + 0.72 * dist_factor) * (wave + micro), 0.002, 0.998);
		vec3 raw = texture(TEXTURE, uv).rgb;
		float a = COMPUTE_KEY_ALPHA(uv);
		float fade = 1.0 - smoothstep(0.0, reflection_fade_span, dist_ground);
		vec3 col = raw * act_tint.rgb * vec3(0.82, 0.90, 1.12);
		if (dissolve_amount > 0.001) {
			float n_d = fbm(uv * 7.0 + vec2(phase_offset, -flow_time * 0.4));
			a *= smoothstep(dissolve_amount - 0.06, dissolve_amount + 0.08, n_d);
		}
		COLOR = vec4(col, a * v_alpha * reflection_strength * fade);
	} else {
		// 1. Thoracic breathing (expands chest subtly, zero head distortion, feet glued)
		float b_wave = sin(t * breath_speed) + 0.20 * sin(t * breath_speed * 2.0 - 0.7);
		float torso_mask = smoothstep(0.18, 0.38, UV.y) * (1.0 - smoothstep(0.68, 0.90, UV.y));
		float head_follow = (1.0 - smoothstep(0.15, 0.35, UV.y)) * 0.26;
		float b_boost = 1.0 + windup_amount * 0.55;
		float b_disp = b_wave * breath_amp * m * b_boost;
		uv.y += b_disp * (torso_mask + head_follow) * foot_pin;
		uv.x -= b_disp * (UV.x - 0.5) * 0.95 * torso_mask;

		// 2. Cloak / tentacle / aura edge undulation (preserves core head/face readability)
		float head_dist = length((UV - vec2(0.50, 0.24)) * vec2(1.15, 1.35));
		float head_shield = 1.0 - smoothstep(0.14, 0.28, head_dist);
		float edge_flow = smoothstep(0.12, 0.42, abs(UV.x - 0.50)) * 0.85 + smoothstep(0.52, 0.82, UV.y) * 0.45;
		float w1 = sin(t * sway_freq * 1.45 - UV.y * 7.2 + UV.x * 3.1);
		float w2 = sin(t * sway_freq * 2.35 - UV.y * 11.5 - UV.x * 2.4 + 1.1);
		vec2 sway = vec2(w1 * 0.75 + w2 * 0.25, (w1 * 0.32 - w2 * 0.18)) * sway_amp * edge_flow * (1.0 - head_shield * 0.88) * foot_pin * m;
		uv += sway;

		// 3. Tense windup micro-tremor when enemy countdown == 1
		if (windup_amount > 0.01 && m > 0.05) {
			float trem = sin(flow_time * 36.0 + UV.y * 18.0) * 0.0022 * windup_amount * foot_pin * m;
			uv.x += trem;
		}

		uv = clamp(uv, vec2(0.001), vec2(0.999));
		vec4 tex_c = texture(TEXTURE, uv);
		float a = COMPUTE_KEY_ALPHA(uv);

		vec3 rgb = tex_c.rgb + shadow_lift * a;
		rgb *= act_tint.rgb;

		// 4. Emissive eye / rune / molten crack living pulse
		float max_c = max(tex_c.r, max(tex_c.g, tex_c.b));
		float min_c = min(tex_c.r, min(tex_c.g, tex_c.b));
		float chroma = max_c - min_c;
		float emissive_mask = smoothstep(0.14, 0.52, chroma) * smoothstep(0.18, 0.65, max_c);
		float g_pulse = 0.55 + 0.45 * sin(t * 2.85 + 0.4);
		float g_mult = glow_strength * (0.55 + 0.45 * g_pulse) * (1.0 + windup_amount * 0.85) * (1.0 - broken_amount * 0.65);
		rgb += (tex_c.rgb * 0.65 + glow_color.rgb * 0.35) * emissive_mask * g_mult;

		// 5. Silhouette atmospheric / status rim light (left-facing side facing the heroes)
		if (rim_strength > 0.005) {
			float a_left = COMPUTE_KEY_ALPHA(clamp(uv + vec2(-0.011, -0.005), vec2(0.002), vec2(0.998)));
			float a_up = COMPUTE_KEY_ALPHA(clamp(uv + vec2(-0.004, -0.012), vec2(0.002), vec2(0.998)));
			float edge_rim = clamp(max(a - a_left, (a - a_up) * 0.75), 0.0, 1.0);
			rgb += rim_color.rgb * edge_rim * rim_strength * (0.85 + 0.15 * g_pulse);
		}

		// 6. Broken / QUEBRADO desaturation + glowing amber-gold armor fracture cracks
		if (broken_amount > 0.005) {
			float grey = dot(rgb, vec3(0.299, 0.587, 0.114));
			vec3 desat = mix(rgb, vec3(grey) * vec3(0.84, 0.82, 0.96), 0.52 * broken_amount);
			float n_c1 = fbm(uv * vec2(11.0, 9.5) + vec2(phase_offset * 1.3, 2.7));
			float n_c2 = fbm(uv * vec2(18.0, 16.0) - vec2(1.9, phase_offset));
			float ridge = 1.0 - abs(n_c1 * 2.0 - 1.0);
			float crack = smoothstep(0.905, 0.975, ridge) * smoothstep(0.32, 0.75, n_c2);
			float core_zone = (1.0 - smoothstep(0.18, 0.44, length(uv - vec2(0.50, 0.46))));
			float crack_pulse = 0.75 + 0.25 * sin(flow_time * 7.0);
			rgb = desat + vec3(1.0, 0.76, 0.30) * crack * core_zone * broken_amount * 0.95 * crack_pulse;
		}

		// 7. Directional impact flash (clamped & smooth)
		if (flash_amount > 0.001) {
			rgb = mix(rgb, flash_color.rgb * 1.28 + vec3(0.22), clamp(flash_amount, 0.0, 0.88));
		}

		// 8. Death ember dissolution (organic FBM burn-away from upper/outer edges into glowing cinders)
		if (dissolve_amount > 0.001) {
			float burn_noise = fbm(uv * 6.8 + vec2(phase_offset, -flow_time * 0.35)) * 0.72 + (1.0 - UV.y) * 0.28;
			float cut = dissolve_amount * 1.18;
			float mask = smoothstep(cut - 0.05, cut + 0.06, burn_noise);
			float ember_band = smoothstep(cut - 0.08, cut + 0.02, burn_noise) * (1.0 - smoothstep(cut + 0.02, cut + 0.14, burn_noise));
			rgb = mix(rgb, dissolve_color.rgb * 1.75 + vec3(0.35, 0.18, 0.06), clamp(ember_band * 1.35, 0.0, 1.0));
			a *= mask;
		}

		COLOR = vec4(rgb, clamp(a * v_alpha, 0.0, 1.0));
	}
}
