shader_type canvas_item;
render_mode unshaded;

// One light direction per stage. Actor modulation still owns damage and fades.
uniform vec3 moon = vec3(0.66, 0.83, 1.0);
uniform vec3 fire = vec3(1.0, 0.64, 0.33);
uniform float accent = 0.0;
uniform float edge_gain = 1.0;
uniform bool portrait = false;
uniform vec4 eye_a = vec4(0.0);
uniform vec4 eye_b = vec4(0.0);
uniform vec2 slant = vec2(0.0);
uniform float closure = 0.0;
uniform float attention = 0.0;
varying vec4 ink;

void vertex(){
	ink = COLOR;
}

vec3 eyelid(vec3 base, vec2 texel, vec4 area, float slope, vec3 skin) {
	vec2 p = texel - area.xy;
	p.y -= p.x * slope;
	p /= max(area.zw, vec2(1.0));
	float mask = 1.0 - smoothstep(0.89, 1.19, length(p));
	float arch = 0.30 * p.x * p.x;
	float h = mix(-0.65 + arch, 0.48 - arch, closure);
	float cover = smoothstep(-0.10, 0.23, h - p.y) * mask;
	float lash = (1.0 - smoothstep(0.09, 0.31, abs(p.y-h))) * mask;
	float eye = max(0.0, 1.0 - dot(p,p));
	vec3 c = base * (1.0 + (0.09 + attention * 0.18) * eye);
	c = mix(c, skin * vec3(0.94,0.86,0.86), cover * smoothstep(0.0,0.6,closure));
	return mix(c, vec3(0.102,0.051,0.080),lash * smoothstep(0.06,0.58,closure));
}

void fragment() {
	// Negative bias restores fine ornaments while keeping trilinear filtering.
	vec4 c = texture(TEXTURE, UV, portrait ? -0.60 : -0.38);
	// A small diamond footprint softens subpixel chain mail without blurring eyes.
	vec2 dx = dFdx(UV)*0.32;
	vec2 dy = dFdy(UV)*0.32;
	vec4 cover = (texture(TEXTURE,UV+dx,-0.35)+texture(TEXTURE,UV-dx,-0.35)
		+texture(TEXTURE,UV+dy,-0.35)+texture(TEXTURE,UV-dy,-0.35))*0.25;
	c = mix(c,cover,portrait ? 0.26 : 0.68);
	vec2 step_x = vec2(max(fwidth(UV.x)*0.86,TEXTURE_PIXEL_SIZE.x),0.0);
	vec2 step_y = vec2(0.0,max(fwidth(UV.y)*0.86,TEXTURE_PIXEL_SIZE.y));
	vec4 left = texture(TEXTURE, UV-step_x);
	vec4 right = texture(TEXTURE, UV+step_x);
	vec4 up = texture(TEXTURE, UV-step_y);
	vec4 down = texture(TEXTURE, UV+step_y);
	vec4 avg = (left + right + up + down)*0.25;
	vec3 detail = clamp(c.rgb-avg.rgb,vec3(-0.115),vec3(0.115));
	vec3 rgb = c.rgb + detail * (portrait ? 0.32 : 0.19) * smoothstep(0.64,1.0,avg.a);
	float lum = dot(c.rgb, vec3(0.25,0.61,0.14));
	float middle = smoothstep(0.05,0.24,lum)*(1.0-smoothstep(0.44,0.91,lum));
	rgb += (vec3(0.029,0.026,0.033)+moon*0.014 + accent*vec3(0.021,0.003,0.035))*middle;
	float cool = max(c.a - min(right.a, up.a),0.0);
	float warm = max(c.a - left.a,0.0);
	vec3 rim = (moon*cool*0.33+fire*warm*0.19)*edge_gain;
	rgb += rim*(1.0-0.48*lum)*(1.0+0.40*attention);
	if (portrait) {
		vec2 texel = UV/TEXTURE_PIXEL_SIZE;
		vec3 skin = texture(TEXTURE, (eye_a.xy + vec2(0.0,eye_a.w*1.55))*TEXTURE_PIXEL_SIZE).rgb;
		rgb = eyelid(rgb, texel, eye_a, slant.x, skin);
		rgb = eyelid(rgb, texel, eye_b, slant.y, skin);
	}
	COLOR = vec4(rgb,c.a) * ink;
}
