shader_type canvas_item;
render_mode unshaded;

// Widescreen channeling vista shader for sera_requiem_channeling.png (Beat 3: 1.20s - 2.60s).
// Features anatomy-safe floating hair & ribbon waves (strictly 0.0 distortion on face/eyes/hand),
// crimson iris intensification, vortex radial swirl, obsidian vignette, and diagonal light-rift wipe.

uniform float flow_time = 0.0;
uniform float wind_strength : hint_range(0.0, 1.5) = 1.0;
uniform float charge_level : hint_range(0.0, 1.5) = 0.5;
uniform float zoom_amount : hint_range(1.0, 1.15) = 1.0;
uniform vec2 zoom_pivot = vec2(0.56, 0.36);
uniform float vignette_strength : hint_range(0.0, 1.2) = 0.68;
uniform float rift_wipe : hint_range(0.0, 1.2) = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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

void fragment() {
	// Subtle cinematic push-in zoom toward Sera & the abyssal vortex.
	vec2 base_uv = zoom_pivot + (UV - zoom_pivot) / max(zoom_amount, 0.001);

	// 1. Strict anatomy protection masks (ZERO UV warp on face, eyes, neck, or chained hand!).
	vec2 d_face = (base_uv - vec2(0.468, 0.295)) / vec2(0.118, 0.168);
	float face_protect = 1.0 - smoothstep(0.68, 1.08, length(d_face));

	vec2 d_hand = (base_uv - vec2(0.638, 0.590)) / vec2(0.190, 0.220);
	float hand_protect = 1.0 - smoothstep(0.66, 1.06, length(d_hand));

	float safe_zone = (1.0 - face_protect) * (1.0 - hand_protect);

	// 2. Floating silver-lavender hair (left billowing locks) + lower silk/lace ribbons mask.
	float hair_left = (1.0 - smoothstep(0.24, 0.42, base_uv.x)) * smoothstep(0.06, 0.22, base_uv.y);
	float hair_lower_right = smoothstep(0.66, 0.80, base_uv.x) * smoothstep(0.62, 0.78, base_uv.y);
	float ribbon_bottom = smoothstep(0.72, 0.90, base_uv.y) * (1.0 - smoothstep(0.40, 0.58, base_uv.x));
	float hair_mask = clamp(max(max(hair_left, hair_lower_right), ribbon_bottom), 0.0, 1.0) * safe_zone;

	// Multi-frequency silk wind traveling wave (reaches deeper further left along streaming hair).
	float reach = clamp((0.40 - base_uv.x) / 0.38, 0.18, 1.0);
	float w1 = flow_time * 2.85 + base_uv.x * 11.5 + base_uv.y * 5.2;
	float w2 = flow_time * 4.40 + base_uv.x * 19.0 - base_uv.y * 8.4 + 1.4;
	float w3 = flow_time * 1.95 - base_uv.x * 7.2 + base_uv.y * 12.0 + 2.7;
	vec2 hair_disp = vec2(
		sin(w1 * 0.88 + 0.5) * 0.0038 + cos(w2 * 0.95) * 0.0017,
		cos(w1) * 0.0056 + sin(w2) * 0.0024 + sin(w3) * 0.0015
	) * hair_mask * (0.45 + 0.55 * reach) * (1.0 + 0.32 * charge_level) * wind_strength;

	// 3. Subtle abyssal vortex swirl strictly localized around measured spiral core (0.876, 0.304).
	vec2 v_off = base_uv - vec2(0.876, 0.304);
	vec2 v_ell = v_off * vec2(1.0, 0.5625);
	float v_dist = length(v_ell);
	float v_mask = (1.0 - smoothstep(0.06, 0.24, v_dist)) * smoothstep(0.008, 0.045, v_dist) * (1.0 - hand_protect);
	float swirl_ang = v_mask * (0.20 + 0.26 * charge_level) * sin(flow_time * 2.2 - v_dist * 18.0) * wind_strength;
	float cs = cos(swirl_ang);
	float sn = sin(swirl_ang);
	vec2 v_rot = vec2(v_off.x * cs - v_off.y * sn, v_off.x * sn + v_off.y * cs) - v_off;

	vec2 sample_uv = clamp(base_uv - hair_disp + v_rot * 0.45, vec2(0.002), vec2(0.998));
	vec3 rgb = texture(TEXTURE, sample_uv).rgb;

	// 4. Jewel-crisp crimson eye flare strictly at measured UV (0.443, 0.260).
	float d_eye = length((base_uv - vec2(0.443, 0.260)) * vec2(1.0, 1.55));
	float eye_area = exp(-d_eye * d_eye / 0.00115);
	float red_ink = smoothstep(0.16, 0.44, rgb.r - max(rgb.g, rgb.b)) * smoothstep(0.30, 0.64, rgb.r);
	float eye_pulse = 0.86 + 0.14 * sin(flow_time * 8.2);
	vec3 eye_glow = vec3(1.0, 0.08, 0.24) * (red_ink * eye_area * 1.10 + exp(-d_eye * d_eye / 0.00024) * 0.28) * (0.50 + 0.82 * charge_level) * eye_pulse;
	float eye_glint = exp(-abs(base_uv.y - 0.260) * 230.0) * exp(-abs(base_uv.x - 0.443) * 46.0);
	eye_glow += vec3(1.0, 0.42, 0.56) * eye_glint * (0.28 + 0.42 * charge_level) * eye_pulse;

	// 5. Arcane rim & abyssal vortex energy escalation as charge builds toward release.
	float vortex_bloom = exp(-v_dist * v_dist / 0.026) * (0.30 + 0.85 * charge_level);
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	float magenta_ink = smoothstep(0.10, 0.42, (rgb.r + rgb.b) * 0.5 - rgb.g);
	vec3 arcane_pulse = vec3(0.74, 0.18, 1.0) * (vortex_bloom * 0.48 + magenta_ink * charge_level * 0.26)
					  + vec3(1.0, 0.26, 0.64) * (vortex_bloom * 0.32 * (0.8 + 0.2 * sin(flow_time * 10.0)));
	// Subtle silver-violet rim shimmer on billowing hair highlights.
	float hair_sheen = hair_mask * smoothstep(0.55, 0.92, luma) * (0.14 + 0.20 * charge_level);
	rgb += eye_glow + arcane_pulse + vec3(0.78, 0.56, 1.0) * hair_sheen;

	// 6. Seamless gothic obsidian-violet vignette framing into top/bottom letterbox bars.
	vec2 vig_d = (UV - vec2(0.52, 0.48)) * vec2(1.04, 1.16);
	float vig = smoothstep(0.42, 0.90, length(vig_d)) * vignette_strength;
	float edge_y = smoothstep(0.40, 0.50, abs(UV.y - 0.5));
	rgb = mix(rgb, vec3(0.028, 0.010, 0.062), clamp(vig * 0.72 + edge_y * 0.42, 0.0, 0.92));

	// 7. Crisp diagonal dimensional light-rift wipe transitioning cleanly into Beat 4 arena!
	float out_alpha = fade_alpha;
	if (rift_wipe > 0.001) {
		float diag = (UV.x * 0.76 + (1.0 - UV.y) * 0.24) + (noise2d(UV * 12.0 + flow_time * 3.0) - 0.5) * 0.04;
		float cut = mix(-0.18, 1.24, clamp(rift_wipe, 0.0, 1.0));
		float reveal = smoothstep(cut - 0.06, cut + 0.03, diag);
		float rift_edge = exp(-pow((diag - cut) / 0.042, 2.0));
		rgb += mix(vec3(0.86, 0.34, 1.0), vec3(1.0, 0.88, 0.68), rift_edge) * rift_edge * 1.45;
		out_alpha *= clamp(reveal + rift_edge * 0.85, 0.0, 1.0);
	}

	COLOR = vec4(rgb, clamp(out_alpha, 0.0, 1.0));
}
