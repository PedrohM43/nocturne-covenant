// Grading reutilizavel para ilustracoes das cartas (Etapa 5.7):
// Eleva legibilidade dos tons medios e sombras sem lavar pretos nem estourar brancos,
// com dessaturacao parcial para cartas indisponiveis e reflexo diagonal sob demanda.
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

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 c = src.rgb;

	// 1. Exposicao e gamma nos tons medios preservando pretos profundos.
	c = pow(max(c * exposure, vec3(0.0)), vec3(gamma));
	// 2. Curva em sino nos tons medios (zero em preto puro e branco puro).
	vec3 mid_curve = 4.0 * c * max(vec3(0.0), vec3(1.0) - c);
	c += mid_curve * midtone_lift;
	// 3. Elevacao sutil de sombras apenas onde ja existe detalhe (evita preto acinzentado).
	float lum0 = dot(src.rgb, vec3(0.2126, 0.7152, 0.0722));
	float detail_mask = smoothstep(0.015, 0.14, lum0);
	c += vec3(shadow_lift * detail_mask) * (1.0 - c);
	// 4. Contraste centrado e roll-off suave nos destaques.
	c = (c - 0.5) * contrast + 0.5;
	c = clamp(c, vec3(0.0), vec3(1.2));
	c = c / (1.0 + max(c - vec3(highlight_rolloff), vec3(0.0)) * 2.5);
	// 5. Saturacao moderada e dessaturacao parcial para carta indisponivel.
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(luma), c, saturation * (1.0 - desat * 0.65));
	// 6. Reflexo diagonal discreto durante compra, hover ou selecao.
	if (sheen_pos > -1.0 && sheen_pos < 1.8) {
		float diag = UV.x * 0.72 + UV.y * 0.45;
		float band = 1.0 - smoothstep(0.0, 0.16, abs(diag - sheen_pos));
		c += sheen_col.rgb * band * sheen_col.a;
	}
	c *= card_tint.rgb;
	COLOR = vec4(clamp(c, vec3(0.0), vec3(1.0)), src.a * COLOR.a * card_tint.a);
}
