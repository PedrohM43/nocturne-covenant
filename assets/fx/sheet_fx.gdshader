// Folha de VFX com fundo preto puro: soma a luz da celula e o preto nao altera
// o cenario, entao nao precisa recortar nada. O alfa do draw controla o fade.
shader_type canvas_item;
render_mode blend_add;

void fragment() {
	vec3 tex = texture(TEXTURE, UV).rgb;
	// Remove brilho residual de borda de celula (ate ~7/255) em composicao aditiva.
	tex = max(tex - vec3(0.028), vec3(0.0)) / 0.972;
	COLOR = vec4(tex * COLOR.rgb, COLOR.a);
}
