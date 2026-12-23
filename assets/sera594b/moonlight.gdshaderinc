// Sera, paleta do conceito gótico. O peso espacial usa o pivô da pose,
// nunca a posição na tela ou a UV absoluta de uma página do atlas.
vec3 sera_moonlight(vec3 ink, float hair_zone) {
	float blue = ink.b - ink.g;
	float violet = smoothstep(0.035, 0.145, blue) * smoothstep(-0.105, -0.010, ink.b - ink.r);
	float value = dot(ink, vec3(0.32, 0.42, 0.26));
	// A rosa preta, a renda e as raízes precisam reter seus tons escuros.
	float strand = smoothstep(0.16, 0.58, value);
	float pearl = value + 0.47 * (1.0 - value) * strand;
	vec3 silver = pearl * mix(vec3(0.88, 0.80, 1.12), vec3(1.00, 0.975, 1.045), strand);
	// Violeta contido nas dobras de cetim. A pele e os rubis ficam fora da máscara.
	float sheen = smoothstep(0.28, 0.68, value);
	vec3 velvet = mix(vec3(0.57, 0.52, 0.62) * value, ink * 0.58, 0.22);
	velvet += vec3(0.10, 0.055, 0.19) * sheen;
	float lock = hair_zone * smoothstep(0.09, 0.21, value);
	return mix(ink, mix(velvet, silver, lock), violet);
}

// Espaço do atlas h512, com a origem na sola. A mecha solta à esquerda
// desce abaixo dos ombros. A região do corpete permanece escura.
float sera_hair_zone(vec2 foot_space) {
	float shoulder = smoothstep(-90.0, -47.0, foot_space.x);
	float edge = mix(-218.0, -304.0, shoulder);
	float tips = 1.0 - smoothstep(-181.0, -97.0, foot_space.x);
	return (1.0 - smoothstep(edge - 17.0, edge + 14.0, foot_space.y)) * (1.0 - 0.16 * tips);
}
