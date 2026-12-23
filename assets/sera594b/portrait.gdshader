shader_type canvas_item;
render_mode unshaded;
#include "res://assets/sera594b/moonlight.gdshaderinc"
uniform float exposure = 1.0;
uniform float flash = 0.0;
varying vec2 pose;

void vertex() {
	pose = VERTEX;
}

void fragment() {
	vec4 ink = COLOR;
	ink.rgb = sera_moonlight(ink.rgb, sera_hair_zone(pose));
	float base = 1.0 - smoothstep(-273.0, -209.0, pose.y);
	float edge = smoothstep(-164.0, -110.0, pose.x);
	ink.rgb = ink.rgb * exposure + vec3(0.45, 0.22, 0.38) * flash;
	ink.a *= base * edge;
	COLOR = ink;
}
