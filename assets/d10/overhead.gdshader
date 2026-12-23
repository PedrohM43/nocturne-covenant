shader_type canvas_item;
render_mode unshaded;
uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform float exposure = 1.0;
uniform float heat = 0.0;
varying float energy;

void vertex() {
	energy = COLOR.a;
}

void fragment() {
	// A malha fornece a idade do rastro em x e a distância da guarda em y.
	// Ler o arco pintado em coordenadas polares, acompanhando o metal.
	float u = clamp(UV.x,0.0,1.0);
	float v = clamp(UV.y,0.0,1.0);
	float phi = mix(0.75,-1.32,u);
	vec2 offset = vec2(0.466*cos(phi), 0.301*sin(phi));
	vec2 uv = vec2(0.285,0.503) + offset*(1.0+0.92*(v-0.812));
	vec4 paint = texture(pigment,uv);
	float fall = (1.0-smoothstep(0.14,0.98,u))*smoothstep(0.0,0.05,u);
	float radial = smoothstep(0.08,0.48,v)*(1.0-smoothstep(0.935,1.0,v));
	float glint = smoothstep(0.25,0.82,v)*exp(-abs(u-0.038)*25.0);
	float brush = 0.75 + 0.25*smoothstep(0.0,0.4,paint.g);
	float mask = max(paint.a*brush*fall,glint)*energy*radial;
	vec3 color = mix(paint.rgb*vec3(1.23,1.02,1.05),vec3(1.0,0.78,0.53),glint);
	COLOR = vec4(color*(1.0+heat*0.20),mask*exposure);
}
