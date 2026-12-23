shader_type canvas_item;
render_mode unshaded;

uniform float ripple_speed : hint_range(0.0, 4.0) = 1.35;
uniform float ripple_amp : hint_range(0.0, 0.025) = 0.0085;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.42;
uniform float ground_uv_y : hint_range(0.5, 1.0) = 1.0;
uniform float fade_span : hint_range(0.08, 0.65) = 0.39;

varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	float distance_to_ground = max(0.0, ground_uv_y - UV.y);
	float dist_factor = smoothstep(0.0, fade_span * 0.45, distance_to_ground);
	float t = TIME * ripple_speed;
	float wave = sin(142.0 * UV.y - t * 2.15 + 0.65 * sin(41.0 * UV.y + t * 0.92));
	float micro = 0.32 * sin(260.0 * UV.y + t * 1.45);
	vec2 coord = UV;
	coord.x = clamp(coord.x + ripple_amp * (0.28 + 0.72 * dist_factor) * (wave + micro), 0.001, 0.999);
	vec4 ink = texture(TEXTURE, coord);
	float moon_sheen = 0.055 * smoothstep(0.03, fade_span * 0.78, distance_to_ground) * (0.5 + 0.5 * wave);
	ink.rgb = mix(ink.rgb, ink.rgb * vec3(0.84, 0.92, 1.12) + vec3(0.04, 0.06, 0.10) * moon_sheen, 0.36 * dist_factor);
	float edge_mask = step(UV.y, ground_uv_y + 0.008);
	ink.a *= opacity * reflection_strength * edge_mask * (1.0 - smoothstep(0.0, fade_span, distance_to_ground));
	COLOR = ink;
}


