shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

// LAB Opcao A — shader atual refinado (2026-12-13): mesmas
// texturas da folha, mistura mais calma e, o principal,
// profundidade da cena (hint_depth_texture) para desvanecer
// junto a margem e desenhar a faixa de espuma onde a agua
// encontra a areia — sem depender das celulas de espuma.

uniform sampler2D albedo_texture : source_color, repeat_enable;
uniform sampler2D deep_texture : source_color, repeat_enable;
uniform sampler2D caustics_texture : source_color, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform float alpha = 0.82;
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;
uniform float tile_meters = 11.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 drift = vec2(TIME * 0.006, TIME * 0.004);
	vec2 wuv = world_pos.xz / tile_meters + drift;
	vec2 wuv2 = vec2(world_pos.z, -world_pos.x) / (tile_meters * 1.7) - drift * 0.7;
	vec3 surf = texture(albedo_texture, wuv).rgb;
	vec3 surf2 = texture(albedo_texture, wuv2).rgb;
	vec3 deep = texture(deep_texture, wuv * 0.6 - drift).rgb;
	float patch = 0.5 + 0.5 * sin(world_pos.x * 0.11 + world_pos.z * 0.07);
	vec3 base = mix(mix(surf, surf2, 0.35), deep, patch * 0.14);
	base = mix(base, vec3(0.30, 0.80, 0.84), 0.62);
	vec3 caus = texture(caustics_texture,
		world_pos.xz / 2.6 + vec2(-TIME * 0.010, TIME * 0.008)).rgb;
	float caus_lum = max(max(caus.r, caus.g), caus.b);
	base += vec3(0.55, 0.75, 0.72) * smoothstep(0.74, 0.98, caus_lum) * 0.12;
	vec3 deep_night = vec3(0.05, 0.18, 0.35);
	vec3 day_col = mix(base, vec3(1.0, 0.55, 0.25), sunset_factor * 0.16);
	vec3 night_col = mix(day_col, deep_night, night_factor * 0.75);
	if (abs(world_normal.y) < 0.5) {
		float depth_t = clamp(0.5 - world_pos.y, 0.0, 1.0);
		ALBEDO = mix(night_col, mix(deep, deep_night, night_factor * 0.7),
			depth_t * 0.65);
		ALPHA = 0.92;
		ROUGHNESS = 0.2;
		SPECULAR = 0.4 * (1.0 - night_factor * 0.5);
	} else {
		float sd = texture(depth_texture, SCREEN_UV).r;
		vec4 sview = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, sd, 1.0);
		sview.xyz /= sview.w;
		float diff = (-sview.z) - (-VERTEX.z);
		// Margem: alfa desvanece nos ultimos ~0.9 m de
		// profundidade; espuma branca na faixa rasa, a pulsar.
		float shore = smoothstep(0.02, 1.6, diff);
		float foam_band = (1.0 - smoothstep(0.05, 1.1, diff))
			* smoothstep(0.0, 0.08, diff);
		float foam_wave = 0.65 + 0.35 * sin(diff * 22.0 - TIME * 1.6
			+ sin(world_pos.x * 0.8 + world_pos.z * 0.6) * 1.5);
		vec3 col = mix(night_col, vec3(0.98, 1.0, 1.0),
			clamp(foam_band * foam_wave, 0.0, 1.0) * (1.0 - night_factor * 0.45));
		ALBEDO = col;
		EMISSION = col * 0.08 * (1.0 - night_factor);
		ALPHA = alpha * mix(0.25, 1.0, shore);
		ROUGHNESS = 0.12;
		SPECULAR = 0.6 * (1.0 - night_factor * 0.5);
	}
}
