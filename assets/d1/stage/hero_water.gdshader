shader_type canvas_item;
render_mode unshaded;

// Height of each fragment above the actor's floor, in stage pixels.
uniform vec3 height_map = vec3(0.0);
uniform vec4 bounds = vec4(0.0,0.0,1.0,1.0);
uniform float seconds = 0.0;
uniform vec3 water = vec3(0.72,0.81,1.0);
varying float distance_up;
varying float opacity;

void vertex(){
	distance_up = height_map.z-dot(VERTEX,height_map.xy);
	opacity = COLOR.a;
}
void fragment(){
	float d = max(0.0,distance_up);
	float wave = sin(0.83*d+seconds*1.5+0.8*sin(d*0.21-seconds*0.68));
	float streak = sin(d*2.04+seconds*0.87);
	float blur = smoothstep(3.0,95.0,d);
	vec2 p = UV + vec2((wave+streak*0.35)*(0.20+blur*2.1)*fwidth(UV.x),0.0);
	vec2 margin = 0.5*TEXTURE_PIXEL_SIZE;
	vec4 pixel = texture(TEXTURE,clamp(p,bounds.xy+margin,bounds.zw-margin),0.65);
	float m = smoothstep(-3.0,0.0,distance_up)*(1.0-smoothstep(0.0,154.0,d));
	float ripples = 0.83 + 0.11*wave + 0.06*streak;
	vec3 col = pixel.rgb*water + water*(0.045+0.03*wave);
	COLOR = vec4(col, pixel.a*opacity*m*ripples);
}
