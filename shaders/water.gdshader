shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

// Agua da Ilha de Aurora — folhas do Marcelo (duas imagens,
// 2026-12-13): superficie turquesa com cristas brancas, agua
// profunda, causticas rasas e bolhas, extraidas da folha de
// texturas (tools/extrair_texturas_agua.py).
// Amostragem por COORDENADAS DO MUNDO (nao UV da celula): o tile
// repete a cada ~5 m e atravessa as celulas do GridMap sem
// marcar a grelha. Duas escalas/direcoes misturadas quebram a
// repeticao obvia. Transparencia, colisao e ciclo dia/noite
// (night_factor/sunset_factor de main.gd) inalterados.

uniform sampler2D albedo_texture : source_color, repeat_enable;
uniform sampler2D deep_texture : source_color, repeat_enable;
uniform sampler2D caustics_texture : source_color, repeat_enable;
uniform sampler2D bubbles_texture : source_color, repeat_enable;
uniform sampler2D normal_texture : repeat_enable;
uniform vec4 sky_tint : source_color = vec4(0.75, 0.90, 1.0, 1.0);
uniform float wave_speed = 0.35;
uniform float wave_amount = 0.015;
uniform float alpha = 0.78;
uniform float fresnel_strength = 0.22;
uniform float side_alpha = 0.92;
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;
// Metros por repeticao da textura de superficie.
uniform float tile_meters = 5.0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	VERTEX.y += sin(VERTEX.x * 2.0 + TIME * 0.8) * 0.02
		+ cos(VERTEX.z * 2.0 + TIME * 0.6) * 0.02;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV do mundo a derivar devagar em duas direcoes.
	vec2 drift = vec2(TIME * 0.008, TIME * 0.005);
	vec2 wuv = world_pos.xz / tile_meters + drift;
	vec2 wuv2 = vec2(world_pos.z, -world_pos.x) / (tile_meters * 1.7)
		- drift * 0.7;
	vec3 surf = texture(albedo_texture, wuv).rgb;
	vec3 surf2 = texture(albedo_texture, wuv2).rgb;
	vec3 deep = texture(deep_texture, wuv * 0.6 - drift).rgb;
	// Mistura superficie/profunda por mancha lenta (gradiente da
	// folha: turquesa claro -> azul profundo).
	float patch = 0.5 + 0.5 * sin(world_pos.x * 0.11 + world_pos.z * 0.07);
	vec3 base = mix(mix(surf, surf2, 0.35), deep, patch * 0.10);
	base = mix(base, vec3(0.32, 0.82, 0.85), 0.34); // paleta rasa da folha
	// Causticas rasas a brilhar por cima, escala menor.
	vec3 caus = texture(caustics_texture,
		world_pos.xz / 2.6 + vec2(-TIME * 0.012, TIME * 0.009)).rgb;
	float caus_lum = max(max(caus.r, caus.g), caus.b);
	base += vec3(0.55, 0.75, 0.72) * smoothstep(0.72, 0.98, caus_lum) * 0.16;
	// Bolhas discretas a derivar.
	vec4 bub = texture(bubbles_texture,
		world_pos.xz / 3.4 + vec2(TIME * 0.006, -TIME * 0.004));
	base = mix(base, bub.rgb, bub.a * 0.35);
	// Normal animada em espaco tangente, tambem do mundo.
	vec3 map_n = texture(normal_texture, wuv * 2.0).rgb * 2.0 - 1.0;
	map_n.xy += vec2(sin(TIME * 0.5 + world_pos.z * 0.8),
		cos(TIME * 0.4 + world_pos.x * 0.8)) * 0.04;
	NORMAL_MAP = normalize(map_n);
	vec3 deep_night = vec3(0.05, 0.18, 0.35);
	vec3 day_col = mix(base, vec3(1.0, 0.55, 0.25), sunset_factor * 0.18);
	vec3 night_col = mix(day_col, deep_night, night_factor * 0.75);
	vec3 tint = mix(sky_tint.rgb, vec3(1.0, 0.55, 0.25), sunset_factor * 0.6);
	tint = mix(tint, deep_night, night_factor * 0.6);
	if (abs(world_normal.y) < 0.5) {
		// Face lateral: gradiente de profundidade da folha
		// (claro em cima -> profundo em baixo).
		float depth_t = clamp(0.5 - world_pos.y, 0.0, 1.0);
		vec3 side = mix(night_col, mix(deep, deep_night, night_factor * 0.7),
			depth_t * 0.65);
		ALBEDO = side;
		ALPHA = side_alpha;
		ROUGHNESS = 0.2;
		SPECULAR = 0.4 * (1.0 - night_factor * 0.5);
	} else {
		vec3 view_dir = normalize(VIEW);
		float fres = pow(1.0 - max(dot(NORMAL, view_dir), 0.0), 2.0);
		vec3 col = mix(night_col, tint,
			fres * fresnel_strength * (1.0 - night_factor * 0.6));
		ALBEDO = col;
		EMISSION = col * 0.10 * (1.0 - night_factor);
		ALPHA = alpha;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6 * (1.0 - night_factor * 0.5);
	}
}
