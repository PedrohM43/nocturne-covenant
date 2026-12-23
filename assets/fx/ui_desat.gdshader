// Dessaturacao controlada por uniforme, usada na mao: em repouso as cartas
// perdem 20% de cor para o campo de batalha continuar sendo o objeto mais
// saturado da tela; no hover o valor volta a 0 e a carta acende por inteiro.
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	c.rgb = mix(c.rgb, vec3(lum), amount);
	COLOR = c * COLOR;
}
