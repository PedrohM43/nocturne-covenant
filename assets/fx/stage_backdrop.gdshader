// Fundo da arena: le como lugar — castelo ao longe — e nao como papel de parede.
// A arte perde matiz (o acento e da UI) mas conserva contraste local: sem isso o
// castelo virava mancha cinza. O piso recebe uma clareira de luar no miolo: e o
// que separa combate de margem e o que da silhueta as cartas escuras.
shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.60, 0.58, 0.72, 1.0);
uniform vec4 fog_color : source_color = vec4(0.62, 0.60, 0.70, 1.0);
uniform float value_scale : hint_range(0.0, 1.5) = 1.00;
uniform float contrast : hint_range(0.5, 3.0) = 1.85;
uniform vec2 pool_center = vec2(0.5, 0.52);
uniform float pool_reach : hint_range(0.2, 1.2) = 0.50;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	// Contraste local antes de tingir: a silhueta do castelo vem disso.
	lum = clamp((lum - 0.09) * contrast, 0.0, 1.0);
	vec3 base = tint.rgb * (0.04 + lum * 1.12) * value_scale;
	// Clareira: luar no piso onde as unidades ficam, sem aresta de retangulo.
	// Elipse larga, achatada em y: cobre a fileira inteira sem virar parede.
	vec2 q = (UV - pool_center) * vec2(0.50, 1.20);
	float pool = 1.0 - smoothstep(pool_reach * 0.34, pool_reach, length(q));
	vec3 fog = fog_color.rgb * (0.82 + lum * 0.18);
	base = mix(base, fog, pool * 0.94);
	// Vinheta: os cantos recuam e o miolo do palco fica.
	vec2 d = (UV - vec2(0.5, 0.40)) * vec2(0.72, 1.10);
	base *= mix(0.86, 1.0, smoothstep(1.02, 0.34, length(d)));
	COLOR = vec4(base, 1.0);
}
