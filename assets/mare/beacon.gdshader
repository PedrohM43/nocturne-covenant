shader_type canvas_item;
render_mode unshaded;

// Composição do menu. A posição de cada personagem e a do cais são fixas.
// O farol incide sobre as nuvens e a água. As janelas acendem em grupos.
uniform float seconds = 0.0;
// Só a passagem da costa à cozinha ativa esta abertura.
uniform float depart : hint_range(0.0, 1.0) = 0.0;
uniform float movement : hint_range(0.0, 1.0) = 1.0;

float noise_cell(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 u = UV;
	vec3 painting = texture(TEXTURE, u).rgb;
	float t = seconds;
	float side = 1.0 - smoothstep(0.30, 0.495, u.x);
	float lower = smoothstep(0.36, 0.9, u.y);
	float edge = pow(length((u-0.5)*vec2(1.03,1.04)),3.0);
	vec3 c = painting * (1.0 - edge * 0.52);
	c = mix(c,vec3(0.012,0.026,0.057),side*(0.33 + 0.38*lower));
	vec2 p = (u-vec2(0.5496,0.1655))*vec2(1.77778,1.0);
	float radius = length(p);
	float pulse = 0.67 + movement*(0.16*sin(t*1.46)+0.064*sin(t*2.91));
	float ray = 0.106 + movement*0.083*sin(0.59*t);
	float below = p.y + p.x*ray;
	float axis = abs(below)/(max(0.0,-p.x)*0.134 + 0.005);
	float cloud = smoothstep(0.08,0.44,painting.b);
	float cone = exp(-axis*axis*1.77)*smoothstep(0.0,0.018,-p.x)*(1.0-smoothstep(0.05,0.44,-p.x));
	c += vec3(1.0,0.641,0.313)*pulse*(0.56*exp(-radius*51.0)+0.34*cone*(0.35+cloud));
	float flare = exp(-abs(p.y)*670.0-abs(p.x)*22.0);
	c += vec3(0.84,0.57,0.32)*pulse*flare;
	// A máscara se fecha antes da rocha onde Rinne está em pé.
	float bay = smoothstep(0.471,0.502,u.y)*(1.0-smoothstep(0.675,0.767,u.y));
	bay *= (1.0-smoothstep(0.458,0.492,u.x))*smoothstep(0.2,0.34,u.x);
	float surf = sin(u.y*339.0+u.x*23.0-t*3.1)+sin(u.y*613.0+sin(u.x*87.0+t)+t*1.9);
	float reflection = exp(-abs(u.x-0.415+0.015*sin(u.y*170.0+t*1.4))*21.0);
	float glitter = smoothstep(1.065,1.92,surf);
	c += movement*bay*(0.175*surf*painting+reflection*glitter*vec3(0.23,0.14,0.049));
	float harbor = smoothstep(0.24,0.326,u.y)*(1.0-smoothstep(0.435,0.463,u.y))*(1.0-smoothstep(0.465,0.49,u.x));
	float gold = smoothstep(0.12,0.46,painting.r-painting.b);
	float phase = noise_cell(floor(u*vec2(119.0,64.0)))*6.283;
	c += harbor*gold*movement*(sin(t*0.83+phase)*0.12+0.02)*vec3(1.0,0.68,0.38);
	float visibility = COLOR.a;
	if (depart > 0.0) {
		// O facho no cais reaparece na janela da cozinha, ligeiramente à direita.
		vec2 lens = mix(vec2(0.5496,0.1655),vec2(0.7258,0.1347),smoothstep(0.0,0.75,depart));
		vec2 dist = (u-lens)*vec2(1.77778,1.0);
		float pool = length(dist);
		float glow = sin(3.14159*depart);
		c *= 1.0 - 0.84*smoothstep(0.0,0.48,depart);
		c += glow * vec3(1.0,0.685,0.33) * (0.77*exp(-pool*18.0)+0.28*exp(-abs(dist.y)*69.0-abs(dist.x)*3.8));
		float edge_t = 0.11 + 0.42*min(1.0,pool*0.92);
		visibility *= 1.0-smoothstep(edge_t,edge_t+0.46,depart);
	}
	COLOR = vec4(c,visibility);
}
