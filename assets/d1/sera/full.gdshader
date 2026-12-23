shader_type canvas_item;
render_mode unshaded;
#include "res://assets/sera594b/moonlight.gdshaderinc"

uniform float magic_glow : hint_range(0.0, 2.0) = 0.25;
uniform float wind_strength : hint_range(0.0, 1.5) = 1.0;
uniform float flow_time = 0.0;
uniform float stress_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float cast_surge : hint_range(0.0, 2.0) = 0.0;
uniform float hurt_impulse : hint_range(0.0, 1.0) = 0.0;
uniform vec2 palm_pose = vec2(-96.5, -225.0);
uniform vec4 region_uv_rect = vec4(0.0, 0.0, 1.0, 1.0);

// Frame-tracked foot-space eye anchors & subtle Variant-C facial expression controls.
uniform vec2 eye_near_pose = vec2(-42.0, -383.0);
uniform vec2 eye_far_pose = vec2(-29.0, -380.0);
uniform float eye_far_vis : hint_range(0.0, 1.0) = 1.0;
uniform float blink_weight : hint_range(0.0, 1.0) = 0.0;
uniform float iris_glow : hint_range(0.0, 1.5) = 0.14;
uniform float eye_narrow : hint_range(0.0, 1.0) = 0.0;
uniform float expr_calm : hint_range(0.0, 1.0) = 0.0;
uniform float expr_pain : hint_range(0.0, 1.0) = 0.0;
uniform float expr_victory : hint_range(0.0, 1.0) = 0.0;
uniform float face_rim : hint_range(0.0, 1.0) = 0.0;

varying vec2 pose;
varying vec4 v_modulate;

void vertex() {
	pose = VERTEX;
	v_modulate = COLOR;
}

vec3 apply_eye_expression(
	vec3 rgb,
	vec3 raw_tex,
	vec3 skin_raw,
	vec2 shifted_pose,
	vec2 center,
	vec2 rad,
	float vis,
	out float eye_mask_out
) {
	eye_mask_out = 0.0;
	if (vis < 0.01) {
		return rgb;
	}
	vec2 e = (shifted_pose - center) / rad;
	float r2 = dot(e, e);
	if (r2 > 1.40) {
		return rgb;
	}

	// Keep silver-lavender hair bangs naturally layered IN FRONT OF the eyelid at all times!
	// In the raw atlas, bangs have strong blue/violet excess (b > r), whereas skin/iris/lash are warm (r >= b).
	float hair_over_eye = smoothstep(0.015, 0.085, raw_tex.b - raw_tex.r);
	float in_eye = (1.0 - smoothstep(0.62, 1.15, r2)) * (1.0 - hair_over_eye) * vis;
	eye_mask_out = in_eye;

	if (in_eye < 0.002) {
		return rgb;
	}

	// Upper eyelid closing (natural full blink + subtle expression narrowing) and lower-lid pain squint.
	float upper_close = clamp(max(blink_weight, eye_narrow * 0.54), 0.0, 1.0);
	float lower_squint = clamp(expr_pain * 0.40, 0.0, 0.48);

	// Graceful downward-arching closed eyelash curve (sweeping gently upward at outer/inner corners).
	float arch_curve = -0.24 * (e.x * e.x);
	// At blink_weight = 1.0, lid_edge sweeps cleanly down to +0.94 covering 100% of the crimson iris.
	float lid_edge = mix(-1.06, 0.94, upper_close) + arch_curve * upper_close;
	float low_edge = mix(1.12, 0.34, lower_squint) - 0.14 * (e.x * e.x) * lower_squint;

	float upper_active = smoothstep(0.008, 0.055, upper_close);
	float lower_active = smoothstep(0.015, 0.085, lower_squint);

	// Blend organically DOWNWARD from Sera's real painted brow/upper-lid crease (zero top oval cap seam!).
	float top_crease_fade = smoothstep(-1.02, -0.42, e.y);
	float side_feather = 1.0 - smoothstep(0.45, 1.05, r2);
	float lid_aperture = side_feather * (1.0 - hair_over_eye) * vis;
	float upper_cover = lid_aperture * top_crease_fade * (1.0 - smoothstep(lid_edge - 0.16, lid_edge + 0.16, e.y)) * upper_active;
	float lower_cover = lid_aperture * smoothstep(low_edge - 0.18, low_edge + 0.16, e.y) * lower_active;

	// Live facial ivory skin sampled directly beneath the eye, softly shaded to match upper orbital tone.
	vec3 lid_skin = sera_moonlight(skin_raw, 0.0) * vec3(0.94, 0.92, 1.0);
	float lid_grad = mix(0.84, 0.93, smoothstep(-0.65, 0.60, e.y));
	vec3 upper_lid_col = lid_skin * vec3(0.95, 0.89, 0.94) * lid_grad;
	vec3 lower_lid_col = lid_skin * 0.95;

	// Crisp dark plum-charcoal closing eyelash arc that tapers naturally at both corners of the eye.
	float corner_taper = 1.0 - smoothstep(0.58, 1.02, abs(e.x));
	float lash_line = exp(-pow((e.y - lid_edge) / 0.18, 2.0)) * in_eye * corner_taper * upper_active;
	float lash_thick = mix(0.90, 0.64, smoothstep(-0.70, 0.70, e.x));
	float lash_w = clamp(lash_line * lash_thick * (0.68 + 0.32 * blink_weight), 0.0, 0.92);
	vec3 lash_col = vec3(0.14, 0.05, 0.11);

	// Soft upper-lid cast shadow onto the visible eye strip just beneath the moving lash line.
	float lid_shadow = in_eye
		* smoothstep(lid_edge, lid_edge + 0.12, e.y)
		* (1.0 - smoothstep(lid_edge + 0.12, lid_edge + 0.55, e.y))
		* upper_close * 0.28;

	vec3 out_rgb = rgb * (1.0 - lid_shadow);

	// Luminous crimson-ruby iris modulation strictly inside the UNCOVERED eye aperture.
	float open_mask = clamp(1.0 - max(upper_cover, lower_cover) - lash_w, 0.0, 1.0);
	float red_dom = smoothstep(0.03, 0.22, raw_tex.r - max(raw_tex.g, raw_tex.b * 0.76));
	float iris_core = (1.0 - smoothstep(0.28, 0.86, length(vec2(e.x * 1.12, e.y * 0.95)))) * in_eye;
	float iris_mask = iris_core * (0.32 + 0.68 * red_dom) * open_mask;

	// Authentic ruby palette: deep crimson in idle/focus -> radiant crimson-magenta in cast/Requiem -> serene amethyst-cyan in calm.
	vec3 ruby_tint = mix(vec3(0.96, 0.12, 0.28), vec3(1.0, 0.22, 0.52), clamp((iris_glow - 0.38) * 0.70, 0.0, 1.0));
	vec3 calm_tint = vec3(0.60, 0.72, 1.0);
	vec3 pain_tint = vec3(0.94, 0.44, 0.56);
	vec3 vict_tint = vec3(1.0, 0.34, 0.64);
	vec3 eye_col = mix(ruby_tint, calm_tint, expr_calm * 0.76);
	eye_col = mix(eye_col, pain_tint, expr_pain * 0.70);
	eye_col = mix(eye_col, vict_tint, expr_victory * 0.45);

	float pupil_ring = smoothstep(0.10, 0.42, length(vec2(e.x * 1.35, e.y * 1.05)));
	float glow_strength = clamp(iris_glow, 0.0, 1.5);
	out_rgb += eye_col * iris_mask * (0.16 + 0.56 * pupil_ring) * glow_strength * 0.56;
	if (expr_calm > 0.02) {
		vec3 calm_soft = mix(out_rgb, vec3(dot(out_rgb, vec3(0.32, 0.48, 0.20))) * vec3(0.90, 0.96, 1.10), expr_calm * 0.30);
		out_rgb = mix(out_rgb, calm_soft, iris_mask);
	}

	// Delicate jewelled ruby/starlight catchlight pinpoint in the upper-right of the iris.
	vec2 glint_d = e - vec2(0.18, -0.20);
	float glint = exp(-dot(glint_d, glint_d) * 20.0) * in_eye * open_mask;
	vec3 glint_col = mix(vec3(1.0, 0.88, 0.95), vec3(0.84, 0.98, 1.0), expr_calm * 0.82);
	float glint_amp = clamp(0.12 + 0.22 * glow_strength + 0.24 * expr_victory + 0.16 * expr_calm - 0.14 * expr_pain, 0.0, 0.52);
	out_rgb += glint_col * glint * glint_amp;

	// Composite eyelids & crisp tapered lashes smoothly over the eye aperture.
	out_rgb = mix(out_rgb, lower_lid_col, lower_cover);
	out_rgb = mix(out_rgb, upper_lid_col, upper_cover);
	out_rgb = mix(out_rgb, lash_col, lash_w);

	return out_rgb;
}

void fragment() {
	// Cell-edge margin taper so displaced silk hair & dress hem never clip or bleed across neighbor frames.
	vec2 px_from_min = (UV - region_uv_rect.xy) / TEXTURE_PIXEL_SIZE;
	vec2 px_from_max = (region_uv_rect.zw - UV) / TEXTURE_PIXEL_SIZE;
	float cell_edge_x = smoothstep(1.5, 9.0, min(px_from_min.x, px_from_max.x));
	float cell_edge_y = smoothstep(1.5, 9.0, min(px_from_min.y, px_from_max.y));

	// Head-tracked anatomy-safe masks in foot-space atlas coordinates (all ascending smoothsteps).
	vec2 d_head = pose - eye_near_pose;
	float hair_z_base = sera_hair_zone(pose);
	// Strictly 0.0 over face, forehead, eyes, ear, hair rose, neck, and crown across all clip head leans.
	float hair_trailing = 1.0 - smoothstep(-74.0, -38.0, d_head.x);
	float hair_above_hand = 1.0 - smoothstep(-252.0, -234.0, pose.y);
	float palm_guard = smoothstep(20.0, 38.0, length(pose - palm_pose));
	float hair_mask = hair_z_base * hair_trailing * hair_above_hand * palm_guard;

	// Lower flowing dress hem/train: smoothly windowed in [-212..-24], strictly 0.0 at boots (pose.y > -22.0).
	float dress_top = smoothstep(-212.0, -166.0, pose.y);
	float dress_bottom = 1.0 - smoothstep(-58.0, -24.0, pose.y);
	float dress_train = mix(1.0, 0.28, smoothstep(-112.0, -8.0, pose.x));
	float dress_mask = dress_top * dress_bottom * dress_train;

	// 3 harmonically spaced reactive silk hair currents + cast_surge upward/outward whip + hurt_impulse recoil snap.
	float surge_n = clamp(cast_surge, 0.0, 2.0);
	float hurt_n = clamp(hurt_impulse, 0.0, 1.0);
	float hair_reach = clamp((-d_head.x - 38.0) / 118.0, 0.0, 1.0);
	float reach_amp = 0.36 + 0.64 * hair_reach;
	float tip_amp = hair_reach * hair_reach;

	float h_p1 = flow_time * (1.85 + 0.52 * surge_n) + pose.x * 0.042 + pose.y * 0.018;
	float h_p2 = flow_time * (3.15 + 0.92 * surge_n) + pose.x * 0.078 - pose.y * 0.034 + 1.40;
	float h_p3 = flow_time * (5.20 + 1.38 * surge_n) + pose.x * 0.125 + pose.y * 0.052 + 2.70;

	vec2 hair_wave = vec2(
		cos(h_p1 * 0.90 + 0.65) * 1.05 + sin(h_p2 * 0.85) * 0.48 + cos(h_p3) * 0.28 * tip_amp,
		sin(h_p1) * 1.78 + sin(h_p2) * 0.82 + sin(h_p3) * 0.44 * tip_amp
	) * (1.0 + 0.40 * surge_n);

	vec2 hair_surge_lift = vec2(-1.25, -2.55) * surge_n * (0.28 + 0.72 * hair_reach);
	vec2 hair_hurt_snap = vec2(
		2.55 + sin(flow_time * 24.0 + pose.y * 0.06) * 0.90,
		0.80 + cos(flow_time * 20.0 + pose.x * 0.05) * 0.70
	) * hurt_n * (0.35 + 0.65 * hair_reach);

	float motion_gate = clamp(wind_strength, 0.0, 1.5);
	vec2 hair_disp = (hair_wave * motion_gate + (hair_surge_lift + hair_hurt_snap) * min(motion_gate, 1.05)) * hair_mask * reach_amp;

	// Smoother 3-frequency lower dress silk flow (strictly 0.0 on grounded boots).
	float dress_reach = 1.0 - smoothstep(-165.0, -55.0, pose.x);
	float d_p1 = flow_time * (1.55 + 0.35 * surge_n) + pose.x * 0.036 - pose.y * 0.032;
	float d_p2 = flow_time * (2.68 + 0.60 * surge_n) + pose.x * 0.070 - pose.y * 0.052 + 2.05;
	float d_p3 = flow_time * (4.35 + 0.85 * surge_n) + pose.x * 0.112 + pose.y * 0.044 + 0.80;

	vec2 dress_wave = vec2(
		sin(d_p1) * 1.68 + sin(d_p2) * 0.68 + cos(d_p3) * 0.28 * dress_reach,
		cos(d_p1 + 0.85) * 0.90 + sin(d_p2 * 0.90) * 0.38 + sin(d_p3) * 0.20 * dress_reach
	) * (1.0 + 0.26 * surge_n);
	vec2 dress_surge_lift = vec2(-0.80, -1.10) * surge_n * (0.25 + 0.75 * dress_reach);
	vec2 dress_hurt_snap = vec2(1.40, 0.30) * hurt_n * (0.35 + 0.65 * dress_reach);
	vec2 dress_disp = (dress_wave * motion_gate + (dress_surge_lift + dress_hurt_snap) * min(motion_gate, 1.05)) * dress_mask;

	vec2 disp_px = (hair_disp + dress_disp) * vec2(cell_edge_x, cell_edge_y);

	// Atlas cell-safe UV sampling so displaced hair/train never bleeds across neighbor frames.
	vec2 sample_uv = UV - disp_px * TEXTURE_PIXEL_SIZE;
	vec2 half_px = TEXTURE_PIXEL_SIZE * 0.5;
	vec2 uv_min = region_uv_rect.xy + half_px;
	vec2 uv_max = region_uv_rect.zw - half_px;
	float in_bounds = step(region_uv_rect.x, sample_uv.x) * step(sample_uv.x, region_uv_rect.z)
					* step(region_uv_rect.y, sample_uv.y) * step(sample_uv.y, region_uv_rect.w);
	vec2 safe_uv = clamp(sample_uv, uv_min, uv_max);
	// Limite do atlas e amostragem fracionária conservam renda e cílios em 720p.
	vec4 tex = texture(TEXTURE, safe_uv, -0.33);
	vec4 low_pass = texture(TEXTURE, safe_uv, 0.78);
	tex.rgb += clamp(tex.rgb-low_pass.rgb,vec3(-0.105),vec3(0.105))*0.23*smoothstep(0.65,1.0,low_pass.a);
	tex.a *= in_bounds;

	// Preserve Variant C silver-white gothic moonlight grading 100%.
	vec2 shifted_pose = pose - disp_px;
	float hair_z = sera_hair_zone(shifted_pose);
	vec3 base_rgb = sera_moonlight(tex.rgb, hair_z) * vec3(0.97, 0.95, 1.0);
	// Prata nas mechas iluminadas, mantendo as raízes, as rendas e as pedras.
	float silver = hair_z * smoothstep(0.10,0.22,tex.b-tex.g) * smoothstep(0.32,0.73,base_rgb.b);
	base_rgb = mix(base_rgb,base_rgb*vec3(1.042,1.077,1.0),silver);
	float velvet = (1.0-hair_z)*smoothstep(0.08,0.29,tex.b)*(1.0-smoothstep(0.31,0.52,tex.r));
	base_rgb += vec3(0.011,0.008,0.021)*velvet;

	// Subtle, Variant-C-faithful facial expressions (organic blink, ruby iris intensity, pain wince, calm glow).
	float near_eye_m = 0.0;
	float far_eye_m = 0.0;
	vec2 near_rad = vec2(4.95, 2.75);
	vec2 far_rad = vec2(2.55, 2.30);
	vec2 near_skin_uv = clamp(safe_uv + vec2(eye_near_pose.x - shifted_pose.x, (eye_near_pose.y + near_rad.y * 1.95) - shifted_pose.y) * TEXTURE_PIXEL_SIZE, uv_min, uv_max);
	vec2 far_skin_uv = clamp(safe_uv + vec2(eye_far_pose.x - shifted_pose.x, (eye_far_pose.y + far_rad.y * 1.95) - shifted_pose.y) * TEXTURE_PIXEL_SIZE, uv_min, uv_max);
	vec3 near_skin_raw = texture(TEXTURE, near_skin_uv).rgb;
	vec3 far_skin_raw = texture(TEXTURE, far_skin_uv).rgb;
	base_rgb = apply_eye_expression(
		base_rgb, tex.rgb, near_skin_raw, shifted_pose,
		eye_near_pose, near_rad, 1.0, near_eye_m
	);
	base_rgb = apply_eye_expression(
		base_rgb, tex.rgb, far_skin_raw, shifted_pose,
		eye_far_pose, far_rad, eye_far_vis, far_eye_m
	);
	float eyes_protect = clamp(near_eye_m + far_eye_m, 0.0, 1.0);

	// Dynamic violet-magenta bounce light, silver moonlight hair sheen & silhouette rim.
	float luma = dot(base_rgb, vec3(0.30, 0.52, 0.18));
	vec2 dh_s = shifted_pose - eye_near_pose;
	float warm_skin = smoothstep(0.05, 0.15, tex.r - tex.b) * smoothstep(0.45, 0.66, tex.r);
	float head_box = (1.0 - smoothstep(38.0, 56.0, dh_s.y)) * smoothstep(-48.0, -30.0, dh_s.x);
	float face_protect = clamp(max(max(warm_skin * 0.92, head_box), eyes_protect), 0.0, 1.0);

	vec2 flame_pos = palm_pose + vec2(-10.0, -18.0);
	float flame_dist = length((shifted_pose - flame_pos) * vec2(0.82, 0.96));
	float palm_falloff = exp(-(flame_dist * flame_dist) / (155.0 * 155.0));

	vec2 step_x = vec2(TEXTURE_PIXEL_SIZE.x * 2.0, 0.0);
	vec2 step_y = vec2(0.0, TEXTURE_PIXEL_SIZE.y * 2.0);
	float a_l = texture(TEXTURE, clamp(safe_uv - step_x, uv_min, uv_max)).a
			  * step(region_uv_rect.x, safe_uv.x - step_x.x);
	float a_r = texture(TEXTURE, clamp(safe_uv + step_x, uv_min, uv_max)).a
			  * step(safe_uv.x + step_x.x, region_uv_rect.z);
	float a_u = texture(TEXTURE, clamp(safe_uv - step_y, uv_min, uv_max)).a
			  * step(region_uv_rect.y, safe_uv.y - step_y.y);
	float a_d = texture(TEXTURE, clamp(safe_uv + step_y, uv_min, uv_max)).a
			  * step(safe_uv.y + step_y.y, region_uv_rect.w);
	float rim = clamp((1.0 - min(min(a_l, a_r), a_u)) * tex.a, 0.0, 1.0);

	float fold_sheen = smoothstep(0.10, 0.52, luma);
	float glow_soft = min(magic_glow, 1.45);
	vec3 arcane_col = mix(vec3(0.60, 0.24, 0.98), vec3(0.96, 0.24, 0.62), 0.26 + 0.38 * stress_ratio);
	arcane_col = mix(arcane_col, vec3(0.52, 0.88, 1.0), expr_calm * 0.55);
	vec3 rim_col = mix(vec3(0.76, 0.58, 1.0), vec3(0.98, 0.36, 0.76), 0.22 + 0.45 * stress_ratio);
	rim_col = mix(rim_col, vec3(0.68, 0.94, 1.0), expr_calm * 0.52);

	// Silky moonlight hair sheen catching subtle lavender-violet ripples along mid-tone locks (headroom-safe: never blows out whites!).
	float shimmer_crest = 0.5 + 0.5 * sin(h_p1 * 1.05 - 0.55) * cos(h_p2 * 0.62 + 0.30);
	float shimmer_band = smoothstep(0.58, 0.95, shimmer_crest);
	float mid_headroom = smoothstep(0.22, 0.58, luma) * (1.0 - smoothstep(0.72, 0.96, luma));
	float hair_shimmer = hair_z * (0.25 + 0.75 * hair_trailing) * mid_headroom * shimmer_band * (1.0 - face_protect);
	vec3 shimmer_col = mix(vec3(0.78, 0.70, 1.0), vec3(0.92, 0.56, 1.0), clamp(0.25 + 0.22 * surge_n + 0.30 * stress_ratio, 0.0, 1.0));
	shimmer_col = mix(shimmer_col, vec3(0.72, 0.92, 1.0), expr_calm * 0.48);

	float bounce_w = palm_falloff * (0.28 + 0.72 * fold_sheen) * (1.0 - 0.88 * face_protect);
	float hair_rim_w = hair_z * (0.24 + 0.76 * rim) * mid_headroom * (1.0 - face_protect);
	float edge_rim_w = rim * (0.35 + 0.65 * palm_falloff) * (1.0 - face_protect);

	// Subtle arcane facial rim lighting catching Sera's cheek/chin contour cleanly during high-power conjuration.
	float face_contour = clamp((1.0 - min(a_r, a_d)) * tex.a, 0.0, 1.0);
	float cheek_chin = smoothstep(-14.0, 8.0, dh_s.x) * smoothstep(-10.0, 8.0, dh_s.y) * (1.0 - smoothstep(26.0, 44.0, dh_s.y));
	vec3 face_rim_col = mix(vec3(0.84, 0.54, 1.0), vec3(0.68, 0.94, 1.0), expr_calm * 0.70);
	vec3 face_rim_add = face_rim_col * face_contour * cheek_chin * face_rim * 0.22 * (1.0 - eyes_protect);

	vec3 glow_add = arcane_col * (bounce_w * 0.23 * glow_soft)
				  + rim_col * (hair_rim_w * (0.09 + 0.08 * stress_ratio) * glow_soft
							 + edge_rim_w * (0.14 + 0.12 * stress_ratio) * (0.35 + 0.65 * glow_soft))
				  + shimmer_col * (hair_shimmer * (0.07 + 0.06 * min(surge_n, 1.6) + 0.03 * glow_soft))
				  + face_rim_add;

	COLOR = vec4(base_rgb + glow_add, tex.a) * v_modulate;
}
