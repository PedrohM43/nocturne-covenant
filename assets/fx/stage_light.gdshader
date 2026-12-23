// Palco: luz de piso com queda nas quatro bordas. A textura de gradiente so
// desvanecia em cima e embaixo, e a faixa virava um painel cinza com aresta
// reta no meio da tela.
shader_type canvas_item;

uniform float edge_x : hint_range(0.0, 0.5) = 0.07;
uniform float edge_y : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	vec2 uv = UV;
	float mx = smoothstep(0.0, edge_x, uv.x) * (1.0 - smoothstep(1.0 - edge_x, 1.0, uv.x));
	float my = smoothstep(0.0, edge_y, uv.y) * (1.0 - smoothstep(1.0 - edge_y, 1.0, uv.y));
	COLOR.a *= mx * my;
}
