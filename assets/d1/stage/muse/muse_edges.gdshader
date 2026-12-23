shader_type canvas_item;
render_mode unshaded;
// Material local somente para os quadros que encostam na célula ou
// cuja máscara de recorte confundiu o metal escuro com o fundo.
uniform vec2 limits = vec2(0.0,1.0);
uniform vec2 feather = vec2(0.0);
uniform sampler2D original : source_color, filter_linear_mipmap, repeat_disable;
uniform bool rescue_armor = false;
uniform vec3 tint = vec3(0.75,0.83,1.0);
varying vec4 ink;

void vertex() {
	ink = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE,UV,-0.32);
	if (rescue_armor) {
		vec3 metal = texture(original,UV,-0.28).rgb;
		vec3 near_color = texture(original,UV,0.85).rgb;
		float peak = max(metal.r,max(metal.g,metal.b));
		float density = dot(near_color,vec3(0.28,0.56,0.16));
		float body = smoothstep(0.005,0.034,max(peak*0.87,density));
		c.a = max(c.a,body);
		c.rgb = metal + (vec3(0.036)+0.026*tint) * smoothstep(0.0,0.13,peak) * (1.0-smoothstep(0.28,0.88,peak));
	} else {
		float middle = smoothstep(0.045,0.21,c.r+c.b)*(1.0-smoothstep(0.70,1.48,c.r+c.b));
		c.rgb += 0.032*tint*middle;
	}
	vec2 ramp = vec2(UV.x-limits.x,limits.y-UV.x)/max(feather,vec2(0.0001));
	vec2 mask = smoothstep(vec2(0.0),vec2(1.0),ramp);
	c.a *= mask.x * mask.y;
	COLOR = vec4(c.rgb*ink.rgb,clamp(c.a*ink.a,0.0,1.0));
}
