// Ilustracao viva em camadas + materialidade (Fase 5.12).
// Grade 5.7 preservado. Por cima, tres camadas com ciclos independentes:
//  L1 atmosfera (fundo): deriva lenta de nevoa/luz nas areas escuras, 5-12 s.
//  L2 energia (meio): mascara medida da pintura (saturacao x brilho x foco,
//     regiao protegida) com fluxo localizado por identidade, 1,5-4 s.
//  L3 frente: linguas de chama / brasas / veus / centelhas subindo, continuo.
// Estados: repouso economico (quality 0), hover (1), inspecao/ativacao (2).
// activation_amt concentra a energia no foco (showcase); inspect_amt amplia
// a expressividade. Nao movimenta a imagem inteira nem deforma anatomia:
// todo deslocamento e proporcional as mascaras e anulado na regiao protegida.
shader_type canvas_item;

uniform float exposure : hint_range(0.5, 2.2) = 1.26;
uniform float gamma : hint_range(0.5, 1.5) = 0.84;
uniform float midtone_lift : hint_range(0.0, 0.4) = 0.12;
uniform float shadow_lift : hint_range(0.0, 0.15) = 0.032;
uniform float contrast : hint_range(0.7, 1.5) = 1.06;
uniform float saturation : hint_range(0.5, 1.6) = 1.12;
uniform float highlight_rolloff : hint_range(0.75, 1.0) = 0.96;
uniform float desat : hint_range(0.0, 1.0) = 0.0;
uniform float sheen_pos : hint_range(-1.5, 2.0) = -1.5;
uniform vec4 sheen_col : source_color = vec4(1.0, 0.95, 0.82, 0.28);
uniform vec4 card_tint : source_color = vec4(1.0);
uniform vec2 tilt = vec2(0.0);
uniform float hover_amt : hint_range(0.0, 1.0) = 0.0;
uniform float living_amt : hint_range(0.0, 1.6) = 0.25;
uniform int mode = 4;
uniform vec4 energy_col : source_color = vec4(0.65, 0.85, 1.0, 1.0);
uniform vec2 focus = vec2(0.5, 0.45);
uniform vec4 protect_rect = vec4(0.30, 0.02, 0.40, 0.34);
uniform vec2 flow = vec2(0.3, -0.6);
uniform float seed = 0.0;
uniform float dissolve_amt : hint_range(0.0, 1.2) = 0.0;
uniform float activation_amt : hint_range(0.0, 1.0) = 0.0;
uniform float inspect_amt : hint_range(0.0, 1.0) = 0.0;
uniform float quality : hint_range(0.0, 2.0) = 1.0;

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
	vec2 uv = UV;
	vec2 c = uv - vec2(0.5);
	float denom = 1.0 + tilt.x * c.x * 0.60 + tilt.y * c.y * 0.60;
	vec2 puv = vec2(0.5) + c / max(0.55, denom);
	vec4 probe = texture(TEXTURE, clamp(puv, 0.001, 0.999));
	float depth = clamp(dot(probe.rgb, vec3(0.333)) * 1.4, 0.0, 1.0);
	puv += tilt * (0.003 + 0.012 * depth) * (0.35 + hover_amt);

	float mx = max(probe.r, max(probe.g, probe.b));
	float mn = min(probe.r, min(probe.g, probe.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float emask = smoothstep(0.28, 0.72, sat) * smoothstep(0.22, 0.75, mx);
	float fdist = distance(uv * vec2(0.75, 1.0), focus * vec2(0.75, 1.0));
	emask *= 0.45 + 0.85 * exp(-fdist * fdist * 7.0);
	vec2 pin = smoothstep(protect_rect.xy - vec2(0.06), protect_rect.xy + vec2(0.05), uv)
		* (1.0 - smoothstep(protect_rect.xy + protect_rect.zw - vec2(0.05),
			protect_rect.xy + protect_rect.zw + vec2(0.06), uv));
	float protect = pin.x * pin.y;
	emask *= 1.0 - protect * 0.92;
	float bgmask = (1.0 - smoothstep(0.15, 0.55, mx)) * (1.0 - protect * 0.85);

	float amp_scale = living_amt * (1.0 + inspect_amt * 0.55 + activation_amt * 0.7);
	float t_atm = TIME * 0.11 + seed * 23.0;
	float t_mid = TIME * (0.55 + 0.45 * hover_amt) + seed * 17.0;
	float t_fast = TIME * (0.9 + 0.6 * hover_amt) + seed * 41.0;

	vec2 disp = vec2(0.0);
	if (quality > 0.5) {
		float atm = vnoise(uv * 3.0 + vec2(t_atm * 0.7, -t_atm * 0.45));
		disp += vec2(atm - 0.5, (atm - 0.5) * 0.6) * 0.006 * amp_scale * bgmask;
	}
	vec2 dir = normalize(flow + vec2(0.0001));
	vec2 perp = vec2(-dir.y, dir.x);
	float wave = sin(dot(uv, perp) * 26.0 - t_mid * 3.2 + vnoise(uv * 7.0 + t_mid * 0.35) * 5.0);
	float wave2 = sin(dot(uv, dir) * 18.0 + t_mid * 2.1);
	float amp = 0.0042 * amp_scale;
	if (mode == 0) { amp *= 0.8; }
	else if (mode == 2) { amp *= 1.45; }
	else if (mode == 3) { amp *= 1.2; }
	else if (mode == 5) { amp *= 1.5; }
	disp += (perp * wave + dir * wave2 * 0.6) * amp * emask;
	if (mode == 1 || mode == 2) {
		disp.y -= (0.5 + 0.5 * sin(t_mid * 1.7 + uv.x * 22.0)) * amp * 0.9 * emask;
	}
	disp += (focus - uv) * activation_amt * emask * 0.045;

	vec4 src = texture(TEXTURE, clamp(puv + disp, 0.001, 0.999));
	vec3 col = src.rgb;

	col = pow(max(col * exposure, vec3(0.0)), vec3(gamma));
	vec3 mid_curve = 4.0 * col * max(vec3(0.0), vec3(1.0) - col);
	col += mid_curve * midtone_lift;
	float lum0 = dot(src.rgb, vec3(0.2126, 0.7152, 0.0722));
	float detail_mask = smoothstep(0.015, 0.14, lum0);
	col += vec3(shadow_lift * detail_mask) * (1.0 - col);
	col = (col - 0.5) * contrast + 0.5;
	col = clamp(col, vec3(0.0), vec3(1.2));
	col = col / (1.0 + max(col - vec3(highlight_rolloff), vec3(0.0)) * 2.5);
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, saturation * (1.0 - desat * 0.65));

	if (quality > 0.5) {
		float atm_glow = vnoise(uv * 2.2 + vec2(-t_atm * 0.5, t_atm * 0.3));
		col += energy_col.rgb * bgmask * smoothstep(0.45, 0.85, atm_glow)
			* 0.055 * amp_scale;
	}
	float pulse = 0.68 + 0.20 * sin(t_mid * 2.6 + fdist * 9.0)
		+ 0.12 * sin(t_mid * 4.13 + seed * 20.0);
	col += energy_col.rgb * emask * pulse * 0.17 * amp_scale * (0.45 + hover_amt);
	col += energy_col.rgb * exp(-fdist * fdist * 10.0) * pulse
		* 0.10 * amp_scale * (0.4 + activation_amt);

	if (quality > 0.5) {
		if (mode == 2) {
			float tongue = vnoise(vec2(uv.x * 20.0 + seed * 30.0,
				uv.y * 5.0 + t_fast * 1.9));
			tongue *= vnoise(vec2(uv.x * 9.0 - seed * 12.0, uv.y * 3.0 + t_fast * 1.15));
			float flame = smoothstep(0.16, 0.42, tongue) * emask;
			col += energy_col.rgb * flame * 0.34 * amp_scale * (0.5 + hover_amt);
			col += vec3(1.0, 0.85, 1.0) * smoothstep(0.34, 0.52, tongue) * emask
				* 0.16 * amp_scale;
		} else if (mode == 1) {
			float ember = step(0.978, vnoise(uv * vec2(52.0, 70.0)
				+ vec2(sin(t_fast * 1.3 + uv.y * 9.0) * 1.5, t_fast * 3.4) + seed * 7.0));
			col += energy_col.rgb * ember * emask * amp_scale * 0.85;
			float fissure = smoothstep(0.62, 0.78, vnoise(uv * 11.0 + seed * 5.0))
				* (0.5 + 0.5 * sin(t_mid * 3.1 + uv.x * 14.0));
			col += energy_col.rgb * fissure * emask * 0.20 * amp_scale;
		} else if (mode == 0) {
			float sweep = exp(-pow((uv.x - (0.5 + 0.42 * sin(t_atm * 2.4))) * 5.5, 2.0));
			col += energy_col.rgb * sweep * emask * 0.22 * amp_scale;
			float ring = exp(-pow((fdist - 0.30 - 0.05 * sin(t_mid * 1.8)) * 16.0, 2.0));
			col += energy_col.rgb * ring * 0.13 * amp_scale * (0.4 + hover_amt);
		} else if (mode == 3) {
			float veil = 0.5 + 0.5 * sin(uv.y * 34.0 + vnoise(uv * 5.0 + t_fast * 0.6) * 7.0
				- t_fast * 2.6);
			col += energy_col.rgb * veil * emask * 0.16 * amp_scale;
			float frag = step(0.985, vnoise(uv * vec2(60.0, 60.0)
				+ vec2(-t_fast * 2.2, t_fast * 0.8) + seed * 3.0));
			col += energy_col.rgb * frag * (0.35 + emask) * amp_scale * 0.6;
		} else if (mode == 4) {
			vec2 rel = (uv - focus) * vec2(0.75, 1.0);
			float ang = atan(rel.y, rel.x);
			float orbit = exp(-pow((length(rel) - 0.34) * 18.0, 2.0))
				* smoothstep(0.55, 0.95, sin(ang * 7.0 - t_mid * 2.2));
			col += energy_col.rgb * orbit * 0.20 * amp_scale * (0.4 + hover_amt);
		} else if (mode == 5) {
			vec4 ghost = texture(TEXTURE, clamp(puv + vec2(0.012, -0.006)
				* sin(t_fast * 2.7), 0.001, 0.999));
			col = mix(col, ghost.rgb * vec3(0.9, 0.75, 1.1), emask * 0.30 * amp_scale);
		}
		float spark = step(0.986 - activation_amt * 0.012,
			vnoise(uv * vec2(46.0, 64.0) + vec2(0.0, t_fast * 2.6) + seed));
		col += energy_col.rgb * spark * emask * amp_scale * 0.55;
	}

	float spec_pos = 0.5 + tilt.x * 0.55 + tilt.y * 0.30;
	float diag = uv.x * 0.72 + uv.y * 0.45;
	float spec = exp(-pow((diag - spec_pos) * 4.2, 2.0)) * (0.05 + 0.20 * hover_amt);
	col += sheen_col.rgb * spec;
	if (sheen_pos > -1.0 && sheen_pos < 1.8) {
		float band = 1.0 - smoothstep(0.0, 0.16, abs(diag - sheen_pos));
		col += sheen_col.rgb * band * sheen_col.a;
	}
	float edge = smoothstep(0.36, 0.5, max(abs(c.x), abs(c.y)));
	col += energy_col.rgb * edge * length(tilt) * 0.10 * (0.4 + hover_amt);

	col *= card_tint.rgb;
	float alpha = src.a * COLOR.a * card_tint.a;

	if (dissolve_amt > 0.001) {
		float n = vnoise(uv * 26.0 + seed * 31.0) * 0.72 + vnoise(uv * 64.0) * 0.28;
		float field = n * 0.78 + (1.0 - uv.y) * 0.30;
		float th = dissolve_amt;
		if (field < th - 0.055) {
			alpha = 0.0;
		} else if (field < th + 0.02) {
			col = mix(energy_col.rgb * 1.6, col, smoothstep(th - 0.055, th + 0.02, field));
		}
	}
	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), alpha);
}
