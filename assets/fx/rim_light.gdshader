// Rim light de retrato: a arte do Muse vem em fundo preto puro, sem alfa.
// O fio claro nasce onde a luminancia da direcao da luz (superior-esquerda)
// encontra o vazio; assim o contorno segue a silhueta em vez de virar borda reta.
shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(0.949, 0.925, 0.886, 0.70);
uniform vec2 light_dir = vec2(-1.0, -1.0);
uniform float thickness : hint_range(0.5, 4.0) = 1.2;
uniform float floor_luma : hint_range(0.0, 0.4) = 0.07;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 step_px = TEXTURE_PIXEL_SIZE * thickness;
	vec2 dir = normalize(light_dir);
	float here = dot(base.rgb, vec3(0.2126, 0.7152, 0.0722));

	// Amostra o vizinho na direcao da luz: se ele e vazio, este pixel e contorno.
	float near_l = 0.0;
	for (int i = 1; i <= 2; i++) {
		vec4 s = texture(TEXTURE, UV + dir * step_px * float(i));
		float l = dot(s.rgb, vec3(0.2126, 0.7152, 0.0722));
		near_l = max(near_l, l);
	}

	float mask = smoothstep(floor_luma, floor_luma + 0.05, here);
	float edge = 1.0 - smoothstep(floor_luma, floor_luma + 0.08, near_l);
	float a = base.a * mask * edge;
	COLOR = vec4(rim_color.rgb, a * rim_color.a);
}
