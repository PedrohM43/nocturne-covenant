shader_type canvas_item;
render_mode unshaded;

// Um único plano de vidro. O tempo vem do palco para respeitar pausas e movimento reduzido.
uniform sampler2D other_side : source_color, filter_linear, repeat_disable;
uniform int effect = 0;
uniform float clock = 0.0;
uniform float clear_salt : hint_range(0.0, 1.0) = 1.0;
uniform float current : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float gleam : hint_range(0.0, 1.0) = 0.0;
uniform float glimpse = 0.5;

float seed(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 t = fract(uv);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(seed(cell), seed(cell + vec2(1.0, 0.0)), t.x),
		mix(seed(cell + vec2(0.0, 1.0)), seed(cell + vec2(1.0)), t.x), t.y);
}

float water(vec2 p, float t) {
	p += 0.29 * sin(p.yx * 1.32 + vec2(t, -t * 0.72));
	float v = sin(p.x + sin(p.y * 1.48 + t)) + sin(1.33 * p.y - 0.85 * t) * 0.81;
	return pow(1.0 - smoothstep(0.0, 0.45, abs(v)), 2.0);
}

void fragment() {
	vec2 p = UV;
	vec3 base = texture(TEXTURE, p).rgb;
	vec3 blue = vec3(0.33, 0.84, 1.0);
	float t = clock * 0.81;
	if (effect == 1) {
		// O sal sai a partir do punho. A família fica imóvel nas duas tomadas.
		float ice = grain(p * vec2(17.0, 10.0)) * 0.6 + grain(p * vec2(83.0, 47.0)) * 0.4;
		float grit = seed(floor(p * vec2(1250.0, 704.0)));
		float edge = smoothstep(0.32, 0.56, length((p - vec2(0.50, 0.41)) * vec2(0.9, 1.23)));
		if (gleam > 0.0 && p.x > 0.72) {
			// A mão solta a alça antes do corte para debaixo do tampo.
			float arm = smoothstep(0.743, 0.762, p.x) * smoothstep(0.45, 0.566, p.y);
			base = mix(base, texture(other_side, p).rgb, arm);
		}
		if (gone > 0.0 && p.x > 0.69) {
			// Limita a troca à cadeira. Não há corte de câmera, nem trepidação da família.
			float fade = (1.0 - p.x) * 1.44 + (1.0 - p.y) * 0.27 + (ice - 0.5) * 0.35 + grit * 0.024;
			float line = gone * 1.18 - 0.17;
			float chair = smoothstep(0.693, 0.717, p.x);
			float gap = 1.0 - smoothstep(0.0, 0.08, abs(fade - line));
			base = mix(base, texture(other_side, p).rgb, chair * (1.0 - smoothstep(line - 0.076, line + 0.028, fade)));
			base += (0.30 + 0.45 * grit) * chair * gap * blue;
		}
		float tint = current * (0.8 + 0.2 * ice);
		vec3 cool = base * vec3(0.45, 0.76, 1.13) + blue * (0.12 + 0.14 * water(p * vec2(21.0, 13.0), t));
		// A xícara conserva o calor depois que o resto da cozinha esfria.
		float cup = 1.0 - smoothstep(0.045, 0.153, distance(p * vec2(1.0, 0.74), vec2(0.742, 0.485)));
		base = mix(base, cool, tint * (1.0 - 0.91 * cup));
		float y = p.y - 0.43 - 0.065 * sin(p.x * 3.35 + 0.65);
		float sweep = 0.87 - p.x + abs(y) * 1.47 + 0.14 * ice + 0.025 * grit;
		float front = clear_salt * 2.12 - 0.27;
		float salt = smoothstep(front - 0.066, front + 0.035, sweep);
		vec3 film = vec3(0.035, 0.102, 0.17) + blue * (ice * 0.32 + grit * 0.07);
		base = mix(base, film + base * 0.093, max(salt, edge * (0.29 + 0.38 * ice)));
		float rim = 1.0 - smoothstep(0.0, 0.07, abs(sweep - front));
		base += blue * rim * (0.16 + grit * 0.33);
		base += blue * edge * smoothstep(0.73, 0.90, ice) * (0.16 + 0.43 * grit);
	} else if (effect == 2) {
		// O fluxo descreve a queda do jato. Apenas a água refrata a imagem.
		float h = p.y - 0.21;
		float radius = 0.048 + h * 0.083;
		float jet = (1.0 - smoothstep(radius, radius + 0.024, abs(p.x - (0.201 + 0.63 * h - 0.34 * h * h)))) * smoothstep(0.0, 0.046, h);
		float surf = smoothstep(0.53, 0.63, p.y + 0.02 * sin(18.0 * p.x));
		float volume = max(jet, surf);
		if (volume > 0.0) {
			vec2 flow = mix(vec2(0.45, 1.0), vec2(0.06, 0.41), surf);
			vec2 local = (p - flow * t * 0.74) * vec2(63.0, 33.0);
			float ripple = grain(local) - 0.5;
			float reflection = grain(local * 1.7 + vec2(2.0, 4.0)) - 0.5;
			vec2 uv = p + vec2(ripple * 0.012, reflection * 0.017) * volume;
			base = texture(TEXTURE, clamp(uv, 0.001, 0.999)).rgb;
			base += volume * vec3(0.70, 0.84, 1.0) * smoothstep(0.22, 0.51, reflection) * (0.25 + 0.18 * jet);
		}
	} else if (effect == 3) {
		vec2 spot = (p - vec2(0.798, 0.441)) * vec2(3.45, 1.92);
		float frazil = grain(p * vec2(32.0, 20.0)) * 0.10;
		float inside = 1.0 - smoothstep(0.13, 0.66, length(spot) + frazil);
		vec2 reflection = vec2(glimpse, 0.46) + spot * vec2(0.58, 0.78) + vec2(0.0, 0.007 * sin(17.0 * p.x + t));
		base = mix(base, texture(other_side, clamp(reflection, 0.001, 0.999)).rgb, inside * gleam);
	} else if (effect == 4) {
		float edge = smoothstep(0.13, 0.50, length((p - vec2(0.59, 0.37)) * vec2(1.0, 0.83)));
		base += blue * water(p * vec2(12.0, 8.0), t) * (edge + 0.02) * 0.12;
		base = mix(base, base * vec3(0.45, 0.78, 1.17) + blue * 0.10, gleam * edge);
	}
	COLOR = vec4(base, 1.0);
}
