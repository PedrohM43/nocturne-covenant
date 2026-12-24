shader_type canvas_item;
render_mode unshaded;

// Piso e reflexos da nave. O tempo vem do palco e congela na pausa de impacto.
uniform float seconds = 0.0;
uniform float strike = 0.0;
uniform float damage = 0.0;
uniform float freedom = 0.0;
uniform float radius = 0.0;

void fragment() {
	vec2 uv = UV;
	vec2 point = uv * vec2(1920.0,1080.0);
	float floor_mix = smoothstep(0.493,0.555,uv.y);
	float fall = smoothstep(0.21,0.396,uv.y)*(1.0-smoothstep(0.428,0.51,uv.y));
	float col = 0.5+0.5*sin(uv.x*81.0+seconds*0.6);
	float spray = max(0.0,sin(point.y*0.29+1.7*sin(point.x*0.067)-seconds*6.0));
	spray *= fall*(0.52+0.48*col);
	vec2 coord = (point-vec2(965.0,574.0))*vec2(1.0,5.8);
	float dist = length(coord);
	float band = pow(max(0.0,1.0-abs(dist-radius)*0.011),2.0)*strike;
	vec2 surface = vec2(0.00093*sin(point.y*0.37+0.014*point.x-2.2*seconds),
		0.00082*sin(0.23*point.y+0.01*point.x-seconds)+0.0005*sin(point.y*0.086+2.45*seconds));
	vec2 refract_uv = surface*floor_mix+floor_mix*band*vec2(0.0,0.006);
	vec3 art = texture(TEXTURE,clamp(uv+refract_uv,0.0,1.0)).rgb;
	art += spray*vec3(0.031,0.069,0.072);
	// Os dois grupos precisam recortar contra o fundo iluminado.
	float abyss = smoothstep(1055.0,1515.0,point.x);
	float vignette = smoothstep(0.09,0.51,abs(uv.x-0.5));
	art *= 1.0-0.34*vignette-0.07*floor_mix;
	art *= mix(vec3(0.81,0.92,1.0),vec3(1.17,0.72,0.93),abyss*(1.0-freedom));
	art += vec3(0.87,0.08,0.19)*exp(-length((point-vec2(1503.0,257.0))/vec2(191.0,247.0)))*0.28*(1.0-freedom);
	float ray = smoothstep(0.40,0.97,sin(uv.x*97.0+sin(uv.x*254.0)+seconds*0.44-uv.y*4.0));
	float center = max(0.0,1.0-length((point-vec2(959.0,380.0))/vec2(462.0,551.0)));
	art += center*ray*vec3(0.055,0.095,0.102)*(1.0-floor_mix);
	art += mix(vec3(0.38,0.92,1.0),vec3(1.0,0.63,0.23),damage)*band*floor_mix*0.58;
	vec3 warm = vec3(1.0,0.62,0.21);
	art += freedom*(center*center+0.23*ray*center)*warm*0.68;
	art += floor_mix*center*warm*0.14*(damage+freedom);
	COLOR = vec4(art,1.0);
}
