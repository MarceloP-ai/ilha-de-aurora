shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;

// Agua B enriquecida (producao, 2026-12-13): plano unico sobre a
// maquete com o maximo recomendado no renderer Mobile —
// cor raso->profundo por profundidade real (hint_depth_texture)
// com absorcao Beer-Lambert, refracao pela textura de tela, dois
// normais em scroll cruzado, Fresnel para o ceu, glitter do sol,
// ondas Gerstner leves de vertice, espuma por profundidade +
// ruido, causticas no raso e cristas da folha do Marcelo
// discretas. Recorte ao footprint da maquete (ilha + setor) com
// saia lateral em gradiente (modo_saia). Colisao/limites continuam
// nas celulas invisiveis do GridMap; celulas de espuma mantidas.
// Dia/noite por night_factor/sunset_factor (agua_plano.gd).

global uniform float clima_chuva;
global uniform float clima_vento;
uniform sampler2D crest_texture : source_color, repeat_enable;
uniform sampler2D caustics_texture : source_color, repeat_enable;
uniform sampler2D normal_texture : repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 shallow_color : source_color = vec3(0.45, 0.92, 0.90);
uniform vec3 mid_color : source_color = vec3(0.16, 0.72, 0.78);
uniform vec3 deep_color : source_color = vec3(0.03, 0.38, 0.58);
uniform vec3 sky_color : source_color = vec3(0.62, 0.85, 0.98);
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;
uniform float modo_saia = 0.0;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Distancia com sinal a uma caixa 2D (negativo dentro).
float sd_caixa(vec2 p, vec2 centro, vec2 meia) {
	vec2 d = abs(p - centro) - meia;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Ondas Gerstner leves: 2 componentes, amplitude total ~0.05 m
// (essencia brinquedo; a margem nao salta por cima da areia).
vec3 gerstner(vec2 p, float t) {
	vec3 disp = vec3(0.0);
	// [direcao, comprimento de onda, amplitude, velocidade]
	vec2 dir1 = normalize(vec2(1.0, 0.35));
	float k1 = 6.28318 / 6.5;
	float f1 = k1 * (dot(dir1, p) - t * 0.55);
	disp.y += 0.030 * (1.0 + clima_vento * 1.7) * sin(f1);
	disp.xz += dir1 * (0.35 * 0.030 * cos(f1));
	vec2 dir2 = normalize(vec2(-0.55, 1.0));
	float k2 = 6.28318 / 3.9;
	float f2 = k2 * (dot(dir2, p) - t * 0.42);
	disp.y += 0.020 * (1.0 + clima_vento * 1.7) * sin(f2);
	disp.xz += dir2 * (0.35 * 0.020 * cos(f2));
	return disp;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (modo_saia < 0.5) {
		vec3 disp = gerstner(wp.xz, TIME);
		VERTEX += disp;
		wp += disp;
	}
	world_pos = wp;
}

void fragment() {
	vec3 deep_night = vec3(0.03, 0.13, 0.30);
	if (modo_saia > 0.5) {
		// Saia lateral: gradiente claro em cima -> profundo em
		// baixo, como a face lateral da folha da agua.
		float t = clamp((0.52 - world_pos.y) / 1.54, 0.0, 1.0);
		vec3 col = mix(shallow_color, deep_color, t * t * 0.9 + t * 0.1);
		col = mix(col, vec3(1.0, 0.55, 0.25), sunset_factor * 0.10);
		col = mix(col, deep_night, night_factor * 0.78);
		ALBEDO = col;
		EMISSION = col * 0.05 * (1.0 - night_factor);
		ALPHA = 0.97;
		ROUGHNESS = 0.25;
		SPECULAR = 0.4 * (1.0 - night_factor * 0.5);
	} else {
		// Recorte ao footprint da maquete: ilha (73x73) unida ao
		// setor das ruinas (x 36,5..56,2, z -16,6..16,6).
		float sd = min(sd_caixa(world_pos.xz, vec2(0.0), vec2(36.5)),
			sd_caixa(world_pos.xz, vec2(46.35, 0.0), vec2(9.85, 16.6)));
		if (sd > 0.0) {
			discard;
		}
		float edge = smoothstep(0.0, -1.6, sd);
		// Profundidade real: distancia ao longo da vista ate ao
		// fundo; vertical aprox. x cos(45) da camara orto.
		float d = texture(depth_texture, SCREEN_UV).r;
		vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		view.xyz /= view.w;
		float diff = (-view.z) - (-VERTEX.z);
		if (diff < -0.06) {
			discard; // terra/objeto a frente do plano
		}
		float prof_real = max(diff, 0.0) * 0.7071;
		// Distancia aprox. a terra (elipse da ilha + caixa do setor):
		// o fundo da maquete e plano, por isso a cor profunda vem
		// da distancia a margem somada a profundidade real.
		float r_ilha = length(world_pos.xz / 30.0);
		float dist_ilha = max(r_ilha - 1.0, 0.0) * 30.0;
		float dist_setor = max(sd_caixa(world_pos.xz, vec2(47.0, 0.0),
			vec2(8.5, 16.0)), 0.0);
		float dist_terra = min(dist_ilha, dist_setor);
		float prof = clamp(prof_real * 0.45 + dist_terra * 0.30, 0.0, 7.0);
		// Beer-Lambert por canal: o vermelho absorve primeiro.
		vec3 trans = exp(-prof * vec3(0.55, 0.25, 0.15));
		vec3 agua = mix(deep_color, mid_color, trans.g);
		agua = mix(agua, shallow_color, trans.r * 0.75);
		// Faixa turquesa rasa junto a margem.
		agua = mix(agua, shallow_color, exp(-dist_terra * 0.55) * 0.45);
		// Ondulacao fina procedural (duas oitavas a derivar).
		float n = noise(world_pos.xz * 0.55 + vec2(TIME * 0.05, TIME * 0.03)) * 0.6
			+ noise(world_pos.xz * 1.4 - vec2(TIME * 0.04, 0.0)) * 0.4;
		agua += (n - 0.5) * 0.12;
		// Cristas da folha do Marcelo, discretas.
		vec3 crest = texture(crest_texture, world_pos.xz / 5.0
			+ vec2(TIME * 0.006, TIME * 0.004)).rgb;
		float crest_lum = max(max(crest.r, crest.g), crest.b);
		agua = mix(agua, crest, 0.30 * trans.g);
		// Dois normais em scroll cruzado (nrm_agua da folha).
		vec3 n1 = texture(normal_texture, world_pos.xz / 3.2
			+ vec2(TIME * 0.014, TIME * 0.009)).rgb * 2.0 - 1.0;
		vec3 n2 = texture(normal_texture, vec2(world_pos.z, -world_pos.x) / 2.1
			- vec2(TIME * 0.011, TIME * 0.007)).rgb * 2.0 - 1.0;
		vec3 map_n = normalize(vec3(n1.xy * 0.65 + n2.xy * 0.45, 1.0));
		NORMAL_MAP = map_n;
		// Refracao: fundo distorcido pelo normal, pesado pela
		// transmitancia (no raso ve-se a areia; ao largo, nao).
		vec2 refr_uv = SCREEN_UV + map_n.xy * 0.012 * clamp(prof_real, 0.0, 1.5);
		vec3 fundo = texture(screen_texture, refr_uv).rgb;
		vec3 col = mix(agua, fundo, trans.g * 0.24);
		// Causticas no fundo raso.
		vec3 caus = texture(caustics_texture, world_pos.xz / 2.6
			+ vec2(-TIME * 0.012, TIME * 0.009)).rgb;
		float caus_lum = max(max(caus.r, caus.g), caus.b);
		col += vec3(0.55, 0.78, 0.74)
			* smoothstep(0.70, 0.98, caus_lum) * trans.r * 0.22
			* (1.0 - night_factor);
		// Fresnel para o ceu (pouco em orto 45, mas presente).
		vec3 view_dir = normalize(VIEW);
		float fres = pow(1.0 - max(dot(NORMAL, view_dir), 0.0), 3.0);
		vec3 sky = mix(sky_color, vec3(1.0, 0.55, 0.25), sunset_factor * 0.55);
		sky = mix(sky, deep_night, night_factor * 0.7);
		col = mix(col, sky, fres * 0.38 * (1.0 - night_factor * 0.5));
		// Glitter do sol nas cristas.
		float glitter = pow(noise(world_pos.xz * 3.1
			+ vec2(TIME * 0.22, -TIME * 0.17)), 9.0);
		col += vec3(1.0, 0.97, 0.88) * glitter * 0.55
			* (1.0 - night_factor) * smoothstep(0.75, 0.98, crest_lum + 0.25);
		// Espuma por profundidade + ruido animado na margem
		// (as celulas de espuma continuam por cima disto).
		float foam_band = (1.0 - smoothstep(0.25, 1.15, prof_real))
			* (1.0 - smoothstep(0.4, 2.2, dist_terra));
		float foam_n = noise(world_pos.xz * 1.9
			+ vec2(TIME * 0.07, -TIME * 0.05));
		float foam = foam_band
			* smoothstep(0.30, 0.68, foam_n
				+ 0.28 * sin(dist_terra * 5.5 - TIME * 1.7));
		col = mix(col, vec3(0.98, 1.0, 1.0),
			clamp(foam, 0.0, 1.0) * (1.0 - night_factor * 0.45));
		// Ciclo dia/noite.
		col = mix(col, vec3(1.0, 0.55, 0.25), sunset_factor * 0.12);
		col = mix(col, deep_night, night_factor * 0.68);
		// Chuva: água mais cinzenta e picada por anéis de ruído.
		float picos = smoothstep(0.72, 0.98, noise(world_pos.xz * 4.2 + vec2(TIME * 0.35, -TIME * 0.27)));
		col = mix(col, vec3(0.42, 0.56, 0.66), clima_chuva * 0.34);
		col += vec3(0.20, 0.26, 0.30) * picos * clima_chuva;
		ALBEDO = col;
		EMISSION = col * 0.05 * (1.0 - night_factor);
		ALPHA = mix(0.86, 0.97, 1.0 - trans.g)
			* smoothstep(0.0, 0.35, prof_real + 0.18) * edge;
		ROUGHNESS = 0.07;
		SPECULAR = 0.8 * (1.0 - night_factor * 0.5);
}
}
