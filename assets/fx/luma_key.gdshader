// Assets de inimigo vieram em RGB sem alfa e fundo preto puro. A luminancia
// vira alfa para o bicho flutuar no palco. O corte e baixo de proposito: com
// 0.015..0.11 o corpo do bicho sumia e so o brilho do olho sobrava na tela.
shader_type canvas_item;

uniform float key_low : hint_range(0.0, 0.2) = 0.004;
uniform float key_high : hint_range(0.0, 0.3) = 0.055;
// Sombra levantada so o suficiente para o corpo nao virar buraco puro: com o
// piso claro do cenario o bicho escuro e que faz a silhueta.
uniform vec3 lift = vec3(0.014, 0.013, 0.020);
// A arte do inimigo e fumaca: o quadro inteiro tem luma 0.01-0.03, e o corte de
// luminancia nao consegue separar corpo de fundo. Esta borda suave dissolve os
// 8% externos do quadro, matando a aresta reta do card sem cortar o bicho.
// Desligada por padrao: o retrato de heroi usa o mesmo shader.
uniform float frame_fade : hint_range(0.0, 0.25) = 0.0;
// Mascara oval para retrato com fundo fotografico: o retangulo some e a figura
// assenta na neblina. 0.0 = desligada; 0.6 mantem o miolo e apaga as quinas.
uniform float oval_fade : hint_range(0.0, 1.0) = 0.0;
// Mesma interface do hero_fade: o palco reage a dano e foco por uniforme, e o
// retrato sem cutout (Vex) precisa dos mesmos canais. Defaults neutros.
uniform float dim : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 2.0) = 1.0;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = max(c.r, max(c.g, c.b));
	float a = smoothstep(key_low, key_high, lum);
	if (frame_fade > 0.0) {
		vec2 edge = min(UV, vec2(1.0) - UV);
		a *= smoothstep(0.0, frame_fade, min(edge.x, edge.y));
	}
	if (oval_fade > 0.0) {
		float r = length((UV - 0.5) * 2.0);
		a *= 1.0 - smoothstep(oval_fade, 1.0, r);
	}
	vec3 rgb = c.rgb + lift * a;
	rgb = mix(rgb * tint.rgb * dim, vec3(1.0), flash);
	COLOR = vec4(rgb, a * c.a * COLOR.a * alpha_mul);
}
