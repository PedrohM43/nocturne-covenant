// Shader leve para retratos em close-up na Cidade (AtlasTexture 4x2):
// respiracao sutil dos ombros, brisa leve em mechas laterais, transicao suave
// entre expressoes e piscada natural com olhos fechados dedicados.
shader_type canvas_item;

uniform sampler2D face_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell_uv_rect = vec4(0.0, 0.0, 0.25, 0.5);
uniform vec2 grid_size = vec2(4.0, 2.0);
uniform vec2 cell_size = vec2(444.0, 444.0);
uniform int face_index = 0;
uniform int face_index_prev = 0;
uniform float face_blend : hint_range(0.0, 1.0) = 1.0;

uniform sampler2D blink_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_blink_atlas = false;
uniform int blink_cell = 0;
uniform float blink : hint_range(0.0, 1.0) = 0.0;

uniform vec2 eye_center = vec2(222.0, 200.0);
uniform vec2 eye_radii = vec2(62.0, 24.0);
uniform float eye_angle = 0.0;

uniform float breath_val = 0.0;
uniform float breath_amp = 0.0046;
uniform float wind = 0.0;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;

float rot_ellipse_dist(vec2 p, vec2 center, vec2 radii, float angle) {
	vec2 d = p - center;
	float c = cos(-angle);
	float s = sin(-angle);
	vec2 r = vec2(d.x * c - d.y * s, d.x * s + d.y * c);
	return length(r / max(radii, vec2(1.0)));
}

vec3 sample_cell(int idx, vec2 local_01) {
	vec2 cell = vec2(float(idx % int(grid_size.x)), float(idx / int(grid_size.x)));
	vec2 atlas_uv = (cell + clamp(local_01, vec2(0.008), vec2(0.992))) / grid_size;
	return texture(face_atlas, atlas_uv).rgb;
}

vec3 sample_blink(vec2 local_01) {
	vec2 cell = vec2(float(blink_cell % 2), float(blink_cell / 2));
	vec2 atlas_uv = (cell + clamp(local_01, vec2(0.008), vec2(0.992))) / vec2(2.0, 2.0);
	return texture(blink_atlas, atlas_uv).rgb;
}

void fragment() {
	vec2 local_01 = clamp((UV - cell_uv_rect.xy) / max(cell_uv_rect.zw, vec2(0.001)), vec2(0.0), vec2(1.0));
	float mscale = motion_scale;

	// Respiracao discreta no terco inferior (ombros/gola) e leve acomodacao na cabeca.
	float shoulder_w = smoothstep(0.68, 0.92, local_01.y);
	float b_shift = breath_val * breath_amp * 1.45 * mscale;
	vec2 anim_01 = local_01;
	anim_01.y += b_shift * (shoulder_w + (1.0 - shoulder_w) * 0.14);
	anim_01.x -= b_shift * (local_01.x - 0.5) * 0.45 * shoulder_w;

	// Brisa suave apenas nas bordas laterais de cabelo/fita, mantendo rosto rigido.
	vec2 local_px = anim_01 * cell_size;
	float face_d = rot_ellipse_dist(local_px, vec2(222.0, 218.0), vec2(112.0, 128.0), eye_angle);
	float side_hair = smoothstep(0.85, 1.35, face_d) * (1.0 - smoothstep(0.75, 0.98, local_01.y));
	float sway_phase = wind * 2.1 - local_01.y * 5.0;
	anim_01.x += sin(sway_phase) * 0.0042 * side_hair * mscale;
	anim_01.y += sin(sway_phase + 1.3) * 0.0022 * side_hair * mscale;
	local_px = anim_01 * cell_size;

	vec3 col = sample_cell(face_index, anim_01);
	if (face_blend < 0.999 && face_index_prev != face_index) {
		vec3 prev_col = sample_cell(face_index_prev, anim_01);
		col = mix(prev_col, col, smoothstep(0.0, 1.0, face_blend));
	}

	float blink_w = smoothstep(0.0, 1.0, blink) * mscale;
	if (has_blink_atlas && blink_w > 0.001) {
		float ed = rot_ellipse_dist(local_px, eye_center, eye_radii, eye_angle);
		float em = (1.0 - smoothstep(0.68, 1.0, ed)) * blink_w;
		if (em > 0.001) {
			col = mix(col, sample_blink(anim_01), em);
		}
	}

	COLOR = vec4(col, COLOR.a);
}
