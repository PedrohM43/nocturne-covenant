shader_type canvas_item;
render_mode unshaded;

// Óptica limitada à lâmina d'água. As coordenadas são as da composição em 1280 × 720.
uniform float seconds = 0.0;
uniform bool beach = false;
uniform bool still_frame = false;
uniform float answer = 0.0;

void fragment() {
	vec2 center = beach ? vec2(650.0,240.0) : vec2(688.0,162.0);
	vec2 axes = beach ? vec2(397.0,139.0) : vec2(139.0,69.5);
	vec2 v = UV * vec2(1280.0,720.0) - center;
	vec2 st = beach ? v : vec2(0.9004*v.x+0.435*v.y,-0.435*v.x+0.9004*v.y);
	vec2 q = st / axes;
	float radius = length(q);
	float wet = 1.0 - smoothstep(0.72,1.0,radius);
	float s = still_frame ? 0.52 : seconds;
	float pulse = smoothstep(0.04,0.21,s)*(0.38 + 0.62*exp(-0.52*s));
	float phase = (beach ? 35.0 : 25.0)*radius - (beach ? 10.0 : 16.2)*s;
	if (beach) {
		phase += 0.83*sin(v.y*0.118+sin(v.x*0.03)+s)+0.42*sin(v.x*0.103+v.y*0.27+1.8*s);
	}
	float wave = sin(phase) + 0.37*sin(0.51*phase+3.9*s);
	float front = 1.0 - smoothstep(1.45*s-0.2,1.45*s+0.035,radius);
	float swell = wet*pulse*front;
	vec2 hand = v / (0.01+length(v));
	vec2 shift = hand*wave*vec2(0.0045,0.0064)*swell;
	if (beach) {
		swell = wet*answer*front;
		shift = hand*wave*vec2(0.003,0.004)*swell;
		shift.x += (sin(v.y*0.205+2.0*s)+sin(v.y*0.28-2.7*s))*0.0013*wet;
		shift.y += sin(v.y*0.25+v.x*0.018-2.0*s)*0.0013*wet;
	}
	vec4 col = texture(TEXTURE,UV + shift);
	float rim = pow(max(cos(phase),0.0),8.0);
	float crest = max(0.0,wave*0.044+rim*(beach ? 0.28 : 0.54));
	col.rgb = col.rgb*(1.0-0.24*swell*max(0.0,-cos(phase)))
		+ (beach ? vec3(1.0,0.78,0.46) : vec3(0.53,0.91,1.0))*swell*crest;
	COLOR = col;
}
