// Fase 5.15 — compositor multicamadas em passe unico (Living Cards).
// Blends reais por camada: 0 alpha, 1 additive, 2 screen, 3 multiply
// (ponderado por alpha: pixel transparente nao escurece), 4 emission.
// Mascaras 10_light/11_emission/12_depth aplicadas de verdade:
// luz localizada reagindo ao elemento principal, emissao contida e
// deslocamento interno por profundidade. Compativel com gl_compatibility
// (Windows/Android), sem leitura de backbuffer.
shader_type canvas_item;

uniform float u_time = 0.0;
// Correção de médios exclusiva das cartas na mão. Zero mantém os outros usos.
uniform float hand_gain = 0.0;
uniform float hand_available = 1.0;
varying float hand_alpha;
uniform vec2 tilt = vec2(0.0);
uniform float activation : hint_range(0.0, 1.0) = 0.0;
uniform float quality : hint_range(0.0, 3.0) = 0.0;
uniform float layer_count : hint_range(0.0, 11.0) = 11.0; // 5.15.1: slots alem nao sao amostrados
uniform float reduced : hint_range(0.0, 1.0) = 0.0;
uniform vec3 light_color : source_color = vec3(0.62, 0.35, 1.0);
uniform float light_strength : hint_range(0.0, 1.5) = 0.5;
uniform float emission_strength : hint_range(0.0, 1.5) = 0.45;
uniform vec2 light_origin = vec2(0.5, 0.5);
uniform sampler2D light_mask : filter_linear_mipmap;
uniform sampler2D emission_mask : filter_linear_mipmap;
uniform sampler2D depth_map : filter_linear_mipmap;

uniform sampler2D layer0 : filter_linear_mipmap;
uniform vec4 p0a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p0b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer1 : filter_linear_mipmap;
uniform vec4 p1a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p1b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer2 : filter_linear_mipmap;
uniform vec4 p2a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p2b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer3 : filter_linear_mipmap;
uniform vec4 p3a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p3b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer4 : filter_linear_mipmap;
uniform vec4 p4a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p4b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer5 : filter_linear_mipmap;
uniform vec4 p5a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p5b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer6 : filter_linear_mipmap;
uniform vec4 p6a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p6b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer7 : filter_linear_mipmap;
uniform vec4 p7a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p7b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer8 : filter_linear_mipmap;
uniform vec4 p8a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p8b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer9 : filter_linear_mipmap;
uniform vec4 p9a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p9b = vec4(0.0); // speed, phase, curve, intensity
uniform sampler2D layer10 : filter_linear_mipmap;
uniform vec4 p10a = vec4(0.0); // blend, opacity, depth, parallax
uniform vec4 p10b = vec4(0.0); // speed, phase, curve, intensity

float pulse_of(float speed, float phase, float curve) {
	if (speed <= 0.0 || reduced > 0.5) return 1.0;
	float w = u_time * speed * 1.005 + phase;
	if (curve > 2.5) return 0.88 + 0.12 * sin(w * 1.7 + 0.6);            // rise
	if (curve > 1.5) return 0.82 + 0.18 * sin(w);                        // pulse
	if (curve > 0.5) return 0.86 + 0.14 * sin(w * 2.3) + 0.08 * sin(w * 5.1 + 1.7); // flame
	return 0.92 + 0.08 * sin(w);
}

vec3 blend_layer(vec3 dst, vec4 src, vec4 pa, vec4 pb, float order, vec2 p_uv) {
	float blend = pa.x;
	float qmul = quality < 0.5 ? 0.72 : (quality < 1.5 ? 0.9 : (quality < 2.5 ? 1.0 : 1.3));
	// Repouso economico: camadas frontais (ordem > 7) atenuadas, nao removidas.
	float front = (quality < 0.5 && order > 7.0) ? 0.55 : 1.0;
	float pulse = pulse_of(pb.x, pb.y, pb.z);
	float act = 1.0 + activation * 0.55;
	float a = clamp(src.a * pa.y * qmul * front * act, 0.0, 1.0);
	vec3 rgb = src.rgb * pb.w;
	if (blend < 0.5) {                       // alpha
		return mix(dst, rgb, a);
	} else if (blend < 1.5) {                // additive (teto suave)
		vec3 add = rgb * a * pulse;
		return dst + add * (1.0 - dst * 0.55);
	} else if (blend < 2.5) {                // screen real
		vec3 scr = 1.0 - (1.0 - dst) * (1.0 - clamp(rgb * pulse, 0.0, 1.0));
		return mix(dst, scr, a);
	} else if (blend < 3.5) {                // multiply ponderado por alpha
		vec3 factor = mix(vec3(1.0), clamp(rgb, 0.0, 1.0), a);
		return dst * factor;
	}
	// emission localizada: aditiva contida pela mascara de emissao
	float em = texture(emission_mask, p_uv).r;
	vec3 add = rgb * a * pulse * (0.35 + 0.65 * em);
	return dst + add * (1.0 - dst * 0.6);
}

vec2 layer_uv(vec4 pa, vec4 pb, float depth, vec2 base_uv) {
	vec2 drift = reduced > 0.5 ? vec2(0.0)
		: vec2(sin(u_time * 0.21 + pb.y), cos(u_time * 0.17 + pb.y * 1.3)) * 0.0016 * pa.w;
	vec2 par = tilt * 0.006 * pa.w * (0.4 + pa.z);
	vec2 internal = tilt * 0.010 * (depth - 0.5) * step(0.01, pa.w);
	vec2 uv = base_uv + par + drift + internal;
	if (pb.z > 0.5 && pb.z < 1.5 && reduced < 0.5) {  // flame: ondulacao ascendente
		uv.x += sin(base_uv.y * 16.0 - u_time * 2.6 * max(pb.x, 0.4) + pb.y) * 0.0022 * (1.0 - base_uv.y) * pb.w;
	}
	if (pb.z > 2.5 && reduced < 0.5) {                // rise: subida lenta
		uv.y += sin(u_time * 0.5 * max(pb.x, 0.4) + pb.y) * 0.0025;
	}
	return clamp(uv, vec2(0.001), vec2(0.999));
}

void vertex() {
	hand_alpha = COLOR.a;
}

void fragment() {
	float depth = texture(depth_map, UV).r;
	vec3 col = vec3(0.0);

	if (layer_count > 0.5) col = blend_layer(col, texture(layer0, layer_uv(p0a, p0b, depth, UV)), p0a, p0b, 1.0, UV);
	if (layer_count > 1.5) col = blend_layer(col, texture(layer1, layer_uv(p1a, p1b, depth, UV)), p1a, p1b, 2.0, UV);
	if (layer_count > 2.5) col = blend_layer(col, texture(layer2, layer_uv(p2a, p2b, depth, UV)), p2a, p2b, 3.0, UV);
	if (layer_count > 3.5) col = blend_layer(col, texture(layer3, layer_uv(p3a, p3b, depth, UV)), p3a, p3b, 4.0, UV);
	if (layer_count > 4.5) col = blend_layer(col, texture(layer4, layer_uv(p4a, p4b, depth, UV)), p4a, p4b, 5.0, UV);
	if (layer_count > 5.5) col = blend_layer(col, texture(layer5, layer_uv(p5a, p5b, depth, UV)), p5a, p5b, 6.0, UV);
	if (layer_count > 6.5) col = blend_layer(col, texture(layer6, layer_uv(p6a, p6b, depth, UV)), p6a, p6b, 7.0, UV);
	if (layer_count > 7.5) col = blend_layer(col, texture(layer7, layer_uv(p7a, p7b, depth, UV)), p7a, p7b, 8.0, UV);
	if (layer_count > 8.5) col = blend_layer(col, texture(layer8, layer_uv(p8a, p8b, depth, UV)), p8a, p8b, 9.0, UV);
	if (layer_count > 9.5) col = blend_layer(col, texture(layer9, layer_uv(p9a, p9b, depth, UV)), p9a, p9b, 10.0, UV);
	if (layer_count > 10.5) col = blend_layer(col, texture(layer10, layer_uv(p10a, p10b, depth, UV)), p10a, p10b, 11.0, UV);

	// Iluminacao dinamica localizada: a mascara diz ONDE a luz do elemento
	// principal pousa (mao/cabelo da Sera, escudo da Rinne, lamina do
	// Kaelen, adaga da Vex); pulso irregular + queda com distancia da origem.
	float lm = texture(light_mask, UV).r;
	float em = texture(emission_mask, UV).r;
	float lpulse = reduced > 0.5 ? 0.85
		: 0.78 + 0.22 * sin(u_time * 1.9) + 0.12 * sin(u_time * 4.7 + 1.3);
	float dist_fall = clamp(1.25 - distance(UV, light_origin) * 1.15, 0.25, 1.0);
	float qlight = quality < 0.5 ? 0.65 : (quality < 1.5 ? 0.9 : 1.15);
	vec3 light_add = light_color * lm * light_strength * lpulse * dist_fall * qlight
		* (1.0 + activation * 0.8);
	col += light_add * (1.0 - col);
	col += light_color * em * emission_strength * lpulse * qlight * 0.55 * (1.0 - col);
	// Compressao suave de highlights: sem nucleos brancos grandes.
	float l = max(col.r, max(col.g, col.b));
	float knee = 0.86;
	float soft = l > knee ? knee + (l - knee) * 0.35 : l;
	col *= (l > 0.001 ? soft / l : 1.0);
	float opacity = 1.0;
	if (hand_gain > 0.0) {
		vec3 lifted = pow(clamp(col, 0.0, 1.0), vec3(0.82));
		lifted += (hand_gain - 0.78) * lifted * (1.0 - lifted);
		float y = dot(lifted, vec3(0.2126, 0.7152, 0.0722));
		col = mix(vec3(y), lifted, mix(0.58, 1.18, hand_available)) * mix(0.83, 1.0, hand_available);
		opacity = hand_alpha;
	}
	COLOR = vec4(clamp(col, 0.0, 1.0), opacity);
}
