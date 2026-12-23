// Heroi solto no palco: o corte da arte termina em linha reta no quadril e
// denuncia o retangulo de novo. Dissolve so a base do quadro; o alfa de cima
// vem da textura (cutout do rembg).
//
// dim/flash/tint existem porque o modulate do no NAO chega a figura quando ha
// material proprio: o shader devolve a textura e ignora a cor herdada. Dano
// (clarao), foco (escurecer o resto do esquadrao) e tinta do eco passam por aqui.
shader_type canvas_item;
#include "res://assets/sera594b/moonlight.gdshaderinc"
uniform bool sera_silver = false;

uniform float bottom_fade : hint_range(0.0, 0.5) = 0.21;
uniform vec4 light_color : source_color = vec4(0.0);
uniform vec4 accent : source_color = vec4(0.0);
uniform float focus = 0.0;
uniform float lift = 0.0;
// Rotação no pescoço, inércia do tecido e abertura do recorte de ação.
uniform vec3 gesture = vec3(0.0);
uniform sampler2D action_art : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 0.0;
uniform vec4 fabric = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 fabric_b = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 rigid_mask = vec4(-2.0, -2.0, 0.1, 0.1);
uniform bool restore_cloak = false;
uniform bool restore_sera_face = false;
uniform float midtone_gain : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D source_art : source_color, filter_linear_mipmap;

uniform sampler2D face_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_face_atlas = false;
uniform int face_index = 0;
uniform int face_index_prev = 0;
uniform float face_blend : hint_range(0.0, 1.0) = 1.0;

uniform sampler2D blink_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_blink_atlas = false;
uniform int blink_cell = 0;
uniform float blink : hint_range(0.0, 1.0) = 0.0;

uniform vec2 portrait_size = vec2(600.0, 804.0);
uniform vec2 face_origin = vec2(282.0, 234.0);
uniform vec2 face_scale = vec2(1.06, 1.04);
uniform vec2 cell_anchor = vec2(205.0, 205.0);
uniform vec2 cell_size = vec2(443.5, 443.5);

uniform vec2 face_mask_center = vec2(282.0, 250.0);
uniform vec2 face_mask_radii = vec2(101.0, 92.0);
uniform float face_mask_angle = 0.0;
uniform float face_mask_inner = 0.77;

uniform vec2 eye_center = vec2(212.0, 206.0);
uniform vec2 eye_radii = vec2(70.0, 24.0);
uniform float eye_angle = 0.0;

uniform float breath_val = 0.0;
uniform float breath_amp = 0.0046;
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;
uniform bool node_rig = false;

uniform float dim : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_mul : hint_range(0.0, 2.0) = 1.0;
uniform vec4 tint : source_color = vec4(1.0);

float rot_ellipse_dist(vec2 p, vec2 center, vec2 radii, float angle) {
	vec2 d = p - center;
	float c = cos(-angle);
	float s = sin(-angle);
	vec2 r = vec2(d.x * c - d.y * s, d.x * s + d.y * c);
	return length(r / max(radii, vec2(1.0)));
}

vec3 sample_face_cell(int idx, vec2 local) {
	vec2 cell = vec2(float(idx % 4), float(idx / 4));
	vec2 atlas_uv = (cell + clamp(local / cell_size, vec2(0.02), vec2(0.98))) / vec2(4.0, 2.0);
	return texture(face_atlas, atlas_uv).rgb;
}

vec3 sample_blink_cell(vec2 local) {
	vec2 cell = vec2(float(blink_cell % 2), float(blink_cell / 2));
	vec2 atlas_uv = (cell + clamp(local / vec2(444.0, 444.0), vec2(0.02), vec2(0.98))) / vec2(2.0, 2.0);
	return texture(blink_atlas, atlas_uv).rgb;
}

void fragment() {
	vec2 uv = UV;
	float mscale = motion_scale;
	float warp_scale = node_rig ? 0.0 : mscale;
	if (abs(gesture.x) > 0.0001 && warp_scale > 0.001) {
		vec2 neck = face_mask_center + vec2(0.0, face_mask_radii.y * 1.32);
		vec2 relative = UV * portrait_size - neck;
		float angle = gesture.x * (1.0 - smoothstep(-18.0, 60.0, relative.y)) * warp_scale;
		float cs = cos(angle);
		float sn = sin(angle);
		uv = (neck + mat2(vec2(cs, -sn), vec2(sn, cs)) * relative) / portrait_size;
	}

	// Respiracao organica localizada no torso e ombros; cabeca/rosto quase imoveis.
	float torso_w = smoothstep(0.34, 0.50, UV.y) * (1.0 - 0.35 * smoothstep(0.84, 1.0, UV.y));
	float shoulder_expand = sin(UV.y * 3.14159) * (UV.x - 0.5) * 0.65;
	float head_follow = (1.0 - torso_w) * 0.16;
	float b_shift = breath_val * breath_amp * warp_scale;
	uv.y += b_shift * (torso_w + head_follow);
	uv.x -= b_shift * shoulder_expand * torso_w;

	// Escudo protetor no rosto e nas partes rigidas (armadura/ombreira/adagas).
	vec2 pt_raw = uv * portrait_size;
	float face_dist_raw = rot_ellipse_dist(pt_raw, face_mask_center, face_mask_radii * 1.18, face_mask_angle);
	float face_shield = 1.0 - smoothstep(0.75, 1.15, face_dist_raw);
	float rigid_d = length((UV - rigid_mask.xy) / max(rigid_mask.zw, vec2(0.01)));
	float rigid_shield = 1.0 - smoothstep(0.45, 1.0, rigid_d);

	if (light_color.a > 0.0 && warp_scale > 0.001) {
		float loose_a = 1.0 - smoothstep(0.0, 1.0, length((UV - fabric.xy) / max(fabric.zw, vec2(0.01))));
		float loose_b = 1.0 - smoothstep(0.0, 1.0, length((UV - fabric_b.xy) / max(fabric_b.zw, vec2(0.01))));
		float phase_a = wind * 2.4 - UV.y * 6.0;
		float phase_b = wind * 1.85 - UV.y * 4.5 + 1.2;
		vec2 sway_a = vec2(sin(phase_a), 0.50 * sin(phase_a + 1.4)) * loose_a * (0.011 + 0.008 * focus);
		vec2 sway_b = vec2(sin(phase_b), 0.45 * sin(phase_b + 1.1)) * loose_b * (0.008 + 0.006 * focus);
		float shield = (1.0 - face_shield) * (1.0 - rigid_shield);
		vec2 follow = vec2(-0.035, 0.016) * gesture.y * (loose_a + 0.65 * loose_b);
		uv += (sway_a + sway_b + follow) * shield * warp_scale;
	}

	vec4 c = texture(TEXTURE, uv);
	// O recorte da cabeca perdeu mechas e abriu lacunas nas temporas.
	// Recompor o interior antes de aplicar as expressoes e a piscada.
	float portrait_mask = 0.0;
	if (restore_sera_face) {
		float head_dist = rot_ellipse_dist(uv * portrait_size, vec2(277.0, 183.0),
			vec2(112.0, 139.0), face_mask_angle);
		portrait_mask = 1.0 - smoothstep(0.83, 1.0, head_dist);
		c.rgb = mix(c.rgb, texture(source_art, uv, -0.65).rgb, portrait_mask);
		c.a = max(c.a, portrait_mask);
	}
	if (restore_cloak) {
		float left = mix(0.25, 0.05, smoothstep(0.43, 0.72, uv.y));
		float right = mix(0.77, 0.95, smoothstep(0.41, 0.71, uv.y));
		float mask = smoothstep(0.36, 0.50, uv.y) * smoothstep(left - 0.08, left, uv.x)
			* (1.0 - smoothstep(right, right + 0.045, uv.x));
		c.rgb = mix(c.rgb, texture(source_art, uv).rgb, mask);
		c.a = max(c.a, mask);
	}

	float blink_w = smoothstep(0.0, 1.0, blink) * mscale;
	bool need_face = has_face_atlas && (face_index > 0 || (face_index_prev > 0 && face_blend < 0.999) || (has_blink_atlas && blink_w > 0.001));
	if (need_face) {
		vec2 point = uv * portrait_size;
		vec2 local = (point - face_origin) * face_scale + cell_anchor;
		vec3 face_curr = face_index > 0 ? sample_face_cell(face_index, local) : c.rgb;
		vec3 face_rgb = face_curr;
		if (face_blend < 0.999 && face_index_prev != face_index) {
			vec3 face_prev = face_index_prev > 0 ? sample_face_cell(face_index_prev, local) : c.rgb;
			face_rgb = mix(face_prev, face_curr, smoothstep(0.0, 1.0, face_blend));
		}
		if (has_blink_atlas && blink_w > 0.001) {
			float ed = rot_ellipse_dist(local, eye_center, eye_radii, eye_angle);
			float em = (1.0 - smoothstep(0.68, 1.0, ed)) * blink_w;
			if (em > 0.001) {
				vec3 b_rgb = sample_blink_cell(local);
				face_rgb = mix(face_rgb, b_rgb, em);
			}
		}
		float dist = rot_ellipse_dist(point, face_mask_center, face_mask_radii, face_mask_angle);
		float blend = 1.0 - smoothstep(face_mask_inner, 1.0, dist);
		c.rgb = mix(c.rgb, face_rgb, blend);
	}

	if (restore_sera_face) {
		// Luz quente nos meios-tons, preservando o contraste dos cilios.
		float skin = 1.0 - smoothstep(0.67, 1.09, face_dist_raw);
		vec3 lit = c.rgb * vec3(1.24, 1.26, 1.16);
		float ruby = smoothstep(0.09, 0.32, c.r - max(c.g, c.b));
		lit.r += 0.14 * ruby;
		c.rgb = mix(c.rgb, lit, skin * portrait_mask);
	}
	c.rgb += midtone_gain * c.rgb * (1.0 - c.rgb);
	if (sera_silver) {
		// Retrato de movimento reduzido e alternativa durante a carga do atlas.
		c.rgb = sera_moonlight(c.rgb, 1.0 - smoothstep(0.36, 0.67, uv.y));
	}
	float a = c.a;
	if (bottom_fade > 0.0) {
		a *= smoothstep(0.0, bottom_fade, 1.0 - UV.y);
	}
	float side = min(UV.x, 1.0 - UV.x);
	a *= smoothstep(0.0, 0.012 + 0.09 * smoothstep(0.36, 0.95, UV.y), side);
	vec2 ray = vec2(0.007, -0.005);
	float edge = max(c.a - texture(TEXTURE, uv + ray).a, 0.0);
	float wrap = max(c.a - texture(TEXTURE, uv + ray * 3.0).a, 0.0);
	if (restore_cloak) {
		float hair = 1.0 - smoothstep(0.35, 0.48, uv.y);
		edge *= hair;
		wrap *= hair;
	}
	vec3 light = mix(light_color.rgb, accent.rgb, focus * 0.60);
	vec3 rgb = c.rgb * tint.rgb;
	// Em rig articulado por camadas, evita contorno luminoso nas emendas internas (queixo/pescoco/franja).
	float rim_w = node_rig ? 0.0 : 1.0;
	rgb += light * ((edge * 0.47 + wrap * 0.19) * rim_w + lift * (1.0 - UV.y));
	rgb = mix(rgb * dim, vec3(1.0), flash);
	// Pose original em recorte diagonal sem sobrepor dois rostos semitransparentes.
	if (gesture.z > 0.001) {
		float x = UV.x + (UV.y - 0.48) * 0.16;
		float d = abs(x - 0.5);
		float edge_x = 0.465 * gesture.z;
		float reveal = 1.0 - smoothstep(edge_x - 0.028, edge_x, d);
		float feather = smoothstep(0.01, 0.14, UV.y) * (1.0 - smoothstep(0.73, 0.98, UV.y));
		float opacity = smoothstep(0.15, 0.85, gesture.z) * feather;
		// Na area facial evita mistura 50/50 de dois rostos simultaneos.
		float face_zone = 1.0 - smoothstep(0.85, 1.15, face_dist_raw);
		float sharp_mix = mix(reveal * opacity, step(0.45, reveal * opacity), face_zone);
		vec3 pose = texture(action_art, UV).rgb;
		if (sera_silver) {
			pose = sera_moonlight(pose, 1.0 - smoothstep(0.36, 0.67, UV.y));
		}
		float rim = 1.0 - smoothstep(0.002, 0.012, abs(d - edge_x + 0.018));
		rgb = mix(rgb, pose, sharp_mix);
		rgb += rim * opacity * mix(light, vec3(1.0), 0.42);
		a = max(a, opacity * max(reveal, rim));
	}
	COLOR = vec4(rgb, a * alpha_mul);
}
