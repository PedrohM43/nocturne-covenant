// Vidro fumê do chrome: o painel mostra o cenário atrás, desfocado e escurecido.
// Sem o desfoque o texto de 12 px brigava com a arte; sem a transparência o
// painel virava capa preta em cima do castelo.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec4 tint : source_color = vec4(0.055, 0.049, 0.078, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.78;
uniform float blur : hint_range(0.0, 6.0) = 2.4;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur;
	vec3 s = texture(screen_tex, SCREEN_UV).rgb * 0.20;
	s += texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.12;
	s += texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.12;
	s += texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.12;
	s += texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.12;
	s += texture(screen_tex, SCREEN_UV + px).rgb * 0.08;
	s += texture(screen_tex, SCREEN_UV - px).rgb * 0.08;
	s += texture(screen_tex, SCREEN_UV + vec2(px.x, -px.y)).rgb * 0.08;
	s += texture(screen_tex, SCREEN_UV + vec2(-px.x, px.y)).rgb * 0.08;
	COLOR = vec4(mix(s, tint.rgb, strength), COLOR.a);
}
