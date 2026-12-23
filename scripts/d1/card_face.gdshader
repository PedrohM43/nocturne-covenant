shader_type canvas_item;
render_mode unshaded;

// Painel de 216 x 308 com margem de 32 px para coroa, sombra, halo e tilt 3D sem recorte.
uniform sampler2D background_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D subject_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D foreground_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D spark_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D emission_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D lighting_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D reflection_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_frame : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D active_frame : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_reflections = false;
uniform vec4 accent : source_color = vec4(1.0);
uniform vec2 pointer = vec2(0.0);
uniform float tilt_x : hint_range(-1.5, 1.5) = 0.0;
uniform float tilt_y : hint_range(-1.5, 1.5) = 0.0;
uniform float focus_amount : hint_range(0.0, 1.0) = 0.0;
uniform float sweep : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;
uniform bool hand_trim = false;
uniform float available : hint_range(0.0, 1.0) = 1.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float flare : hint_range(0.0, 2.0) = 0.0;

float band(float y, float lo, float hi, float feather) {
	return smoothstep(lo - feather, lo, y) * (1.0 - smoothstep(hi, hi + feather, y));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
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
	float amp = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p = rot * p * 2.05 + vec2(1.7, 9.2);
		amp *= 0.5;
	}
	return v;
}

// Projecao perspectiva 3D exata (intersecao raio-plano) com folga garantida nos 32 px.
vec2 project_3d_uv(vec2 raw_uv, vec2 tilt) {
	if (abs(tilt.x) < 0.0001 && abs(tilt.y) < 0.0001) {
		return raw_uv;
	}
	const float ASP = 216.0 / 308.0;
	const float CAM_D = 3.8;
	float ry = clamp(tilt.x, -1.15, 1.15) * 0.21;
	float rx = -clamp(tilt.y, -1.15, 1.15) * 0.15;
	float cx = cos(rx);
	float sx = sin(rx);
	float cy = cos(ry);
	float sy = sin(ry);

	vec3 u_axis = vec3(cy, 0.0, -sy);
	vec3 v_axis = vec3(sy * sx, cx, cy * sx);
	vec3 n_axis = vec3(sy * cx, -sx, cy * cx);

	vec2 screen_p = (raw_uv - 0.5) * vec2(ASP, 1.0);
	vec3 ray_o = vec3(0.0, 0.0, CAM_D);
	vec3 ray_d = vec3(screen_p.x, screen_p.y, -CAM_D);
	float denom = dot(ray_d, n_axis);
	float t = -(CAM_D * n_axis.z) / min(denom, -0.25);
	vec3 hit = ray_o + ray_d * t;

	return vec2(dot(hit, u_axis) / ASP, dot(hit, v_axis)) + 0.5;
}

void fragment() {
	vec2 raw_uv = (UV * vec2(280.0, 372.0) - 32.0) / vec2(216.0, 308.0);
	vec2 active_tilt = vec2(tilt_x, tilt_y);
	vec2 uv = project_3d_uv(raw_uv, active_tilt);

	float selected = smoothstep(0.08, 0.84, focus_amount);
	float breath = sin(phase * 1.9);
	float tilt_mag = clamp(length(active_tilt), 0.0, 1.25);
	vec2 parallax_vec = length(active_tilt) > 0.0001 ? active_tilt : pointer * focus_amount;

	vec2 local = uv - 0.5;
	// Foco e mascara usam o mesmo deslocamento para nao destacar a emissao da arte.
	vec2 image = local * vec2(1.0, 308.0 / 324.0);
	vec2 shift = parallax_vec * vec2(14.5 / 1024.0, 15.0 / 1536.0) * (0.35 + 0.65 * focus_amount);
	vec2 subject_uv = 0.5 + (image - shift) / (1.036 + 0.040 * focus_amount);
	vec2 back_uv = 0.5 + (image + shift * 1.12) / 1.046;
	vec2 front_uv = 0.5 + (image - shift * 2.55) / 1.084;

	vec3 rgb = texture(background_tex, back_uv).rgb;
	vec4 subject = texture(subject_tex, subject_uv);
	rgb = mix(rgb, subject.rgb, subject.a);

	float energy = texture(emission_tex, subject_uv).r;
	// Conservar o desenho da flor e do fogo mesmo no pico de emissao.
	energy *= 1.0 - 0.86 * smoothstep(0.52, 1.0, dot(rgb, vec3(0.26, 0.62, 0.12)));
	float emissive_gain = 0.115 + 0.042 * breath + focus_amount * (0.20 + 0.055 * breath) + flare * 0.42;
	rgb += (accent.rgb * 0.68 + rgb * 0.32) * energy * emissive_gain;

	vec2 orbit = vec2(cos(phase * 0.83), sin(phase * 0.61)) * vec2(0.012, 0.017);
	vec4 sparks = texture(spark_tex, front_uv + orbit);
	rgb += sparks.rgb * sparks.a * (1.0 + focus_amount * 1.15 + flare * 0.65);

	if (has_reflections) {
		vec4 glow = texture(lighting_tex, subject_uv);
		vec4 reflection = texture(reflection_tex, front_uv);
		rgb += (0.34 * glow.rgb * glow.a + 0.58 * reflection.rgb * reflection.a) * (1.0 - min(rgb, vec3(1.0)));
	}

	vec4 front = texture(foreground_tex, front_uv);
	rgb = mix(rgb, front.rgb, front.a * 0.72);

	// A faixa do titulo acompanha o texto quando a coroa sobe, mantendo contraste alto.
	float y = uv.y - 0.065 * focus_amount;
	float top = band(y, 0.062, 0.231, 0.067);
	float low = smoothstep(0.70, 0.96, uv.y);
	rgb = mix(rgb, vec3(0.026, 0.015, 0.048), max(top * 0.76, low * 0.61));

	// Brilho metalico dourado acoplado ao cursor + varredura diagonal de entrada.
	float sheen_coord = (uv.x - 0.5) * 0.88 + (uv.y - 0.5) * 0.56 - (active_tilt.x * 0.46 + active_tilt.y * 0.30);
	float cursor_sheen = exp(-pow(sheen_coord * 6.4, 2.0)) * (0.22 + 0.78 * focus_amount) * smoothstep(0.01, 0.32, tilt_mag + focus_amount * 0.5);
	float cursor_glint = exp(-pow((sheen_coord + 0.23) * 12.0, 2.0)) * 0.42 * focus_amount;
	float sweep_line = 1.0 - smoothstep(0.0, 0.17, abs(uv.x + 0.44 * uv.y - mix(-0.22, 1.68, sweep)));
	float combined_sheen = clamp(sweep_line * 0.85 + cursor_sheen * 0.80 + cursor_glint, 0.0, 1.35);

	float art_read_mask = 1.0 - max(top * 0.78, low * 0.55);
	rgb += combined_sheen * (0.048 + energy * 0.17) * art_read_mask * mix(vec3(1.0, 0.93, 0.82), accent.rgb, 0.20);

	// Os dois retangulos usam a janela interna das molduras de 1024 x 1536.
	vec2 normal_uv = vec2(uv.x, (uv.y - 0.016) / 0.964);
	vec2 active_uv = vec2(uv.x, (uv.y + 0.074) / 1.089);
	vec4 gold = texture(normal_frame, (vec2(51.0, 62.0) + normal_uv * vec2(922.0, 1436.0)) / vec2(1024.0, 1536.0));
	vec4 crown = texture(active_frame, (vec2(60.0, 39.0) + active_uv * vec2(903.0, 1459.0)) / vec2(1024.0, 1536.0));
	// Fine strokes need more coverage at the campaign hand's smaller scale.
	if (hand_trim) {
		gold.rgb *= vec3(1.22, 1.17, 1.08);
		gold.a = min(1.0, gold.a * 1.26);
	}
	vec4 trim = mix(gold, crown, selected);

	float gold_luma = smoothstep(0.16, 0.68, dot(trim.rgb, vec3(0.36, 0.46, 0.18)));
	float bevel_rim = clamp(dot(normalize(local + vec2(0.0001)), active_tilt) * 0.5 + 0.5, 0.0, 1.0) * tilt_mag;
	vec3 metallic_sheen = mix(vec3(1.0, 0.90, 0.66), vec3(1.0, 0.97, 0.88), gold_luma) *
			(combined_sheen * (0.34 + 0.48 * gold_luma) + bevel_rim * 0.18 * focus_amount);
	float trim_glow = clamp(focus_amount + flare * 0.55, 0.0, 1.45);
	trim.rgb += (accent.rgb * (0.26 + 0.16 * flare) + vec3(0.09 + 0.07 * flare)) * trim_glow + metallic_sheen;

	vec2 dist = abs((uv - vec2(0.503, 0.499)) * vec2(216.0, 308.0)) - vec2(100.0, 139.5);
	float box = length(max(dist, vec2(0.0))) + min(0.0, max(dist.x, dist.y));
	float inner = 1.0 - smoothstep(0.0, 1.1, box);

	// Protecao suave nas extremidades do quad apenas para sombra/halo (nunca recorta a coroa).
	float quad_fade = smoothstep(0.0, 0.032, UV.x) * smoothstep(0.0, 0.032, 1.0 - UV.x) *
			smoothstep(0.0, 0.032, UV.y) * smoothstep(0.0, 0.032, 1.0 - UV.y);
	float halo_strength = clamp(focus_amount + flare * 0.90, 0.0, 2.0);
	float halo = exp(-0.145 * max(0.0, box)) * halo_strength * (0.92 + 0.08 * breath);
	vec3 outside = mix(vec3(0.009, 0.004, 0.016), accent.rgb * (0.88 + 0.32 * flare), clamp(halo_strength, 0.0, 1.0));
	float bg_alpha = max(0.63 * exp(-0.22 * max(0.0, box)), halo) * quad_fade;

	rgb = mix(outside, rgb, inner);
	rgb = mix(rgb, trim.rgb, trim.a);

	if (flare > 0.001) {
		float border_flare = exp(-0.28 * abs(box)) * flare * 0.68;
		rgb += mix(accent.rgb, vec3(1.0, 0.97, 0.90), 0.35) * border_flare;
	}

	float shade = dot(rgb, vec3(0.26, 0.62, 0.12));
	rgb = mix(mix(rgb, vec3(shade), 0.53) * 0.70, rgb, available);
	float card_solid = clamp(max(inner, trim.a), 0.0, 1.0);
	float alpha = max(card_solid, bg_alpha);

	// Dissolucao magica direcional (bordas/base para cima e para o emblema central) com brasa incandescente.
	if (dissolve > 0.0001) {
		vec2 d_center = (uv - vec2(0.5, 0.47)) * vec2(1.0, 0.92);
		float radial = clamp(length(d_center) * 1.38, 0.0, 1.0);
		float upward = clamp((uv.y - 0.06) * 0.36, 0.0, 0.36);
		float n_coarse = fbm(uv * vec2(5.4, 7.6) + vec2(0.0, phase * 1.45));
		float n_fine = value_noise(uv * vec2(15.0, 21.0) - vec2(0.0, phase * 2.8));
		float organic = n_coarse * 0.76 + n_fine * 0.24;

		// Bordas e base possuem valores menores (queimam primeiro); o nucleo central resiste por ultimo.
		float inward = 1.0 - clamp(radial * 0.80 + upward * 0.36, 0.0, 1.0);
		float raw_burn = inward * 0.56 + organic * 0.44;
		float burn_field = clamp((raw_burn - 0.16) / 0.68, 0.0, 1.0);

		float rim_w = 0.15;
		float cut = dissolve * (1.0 + rim_w + 0.07) - rim_w;
		float body_mask = smoothstep(cut, cut + 0.042, burn_field);
		float char_band = (1.0 - smoothstep(cut + 0.035, cut + rim_w * 1.30, burn_field)) * body_mask;
		float outer_rim = (1.0 - smoothstep(cut + 0.015, cut + rim_w, burn_field)) * body_mask;
		float hot_core = (1.0 - smoothstep(cut, cut + 0.050, burn_field)) * smoothstep(cut - 0.015, cut + 0.022, burn_field);
		float ember_sparks = smoothstep(cut - 0.085, cut + 0.005, burn_field) * (1.0 - body_mask) *
				smoothstep(0.66, 0.93, n_fine) * (1.0 - smoothstep(0.84, 0.995, dissolve));

		// Apenas a silhueta real da carta e da moldura queima; o halo externo dissolve suavemente sem criar caixa.
		rgb = mix(rgb, rgb * 0.32, char_band * 0.68 * card_solid);
		vec3 burn_accent = accent.rgb * 1.95;
		vec3 white_hot = mix(accent.rgb, vec3(1.0, 0.98, 0.92), 0.78) * 2.25;
		rgb += (burn_accent * outer_rim + white_hot * hot_core + burn_accent * ember_sparks * 1.45) * card_solid;

		float vanish = 1.0 - smoothstep(0.985, 1.0, dissolve);
		float solid_dissolve = max(body_mask, clamp(hot_core * 0.95 + ember_sparks * 0.92, 0.0, 1.0)) * card_solid;
		float halo_dissolve = bg_alpha * body_mask * (1.0 - smoothstep(0.05, 0.78, dissolve));
		alpha = max(solid_dissolve, halo_dissolve) * vanish;
	}

	COLOR *= vec4(rgb, alpha);
}
