shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_schlick_ggx;

// LAB Opcao B — plano unico de agua sobre a ilha (2026-12-13):
// sem texturas, cor por profundidade real da cena
// (hint_depth_texture): raso turquesa claro junto a areia,
// profundo azul ao largo, espuma procedural na linha de
// margem, brilho especular do sol. Um draw call.

uniform sampler2D crest_texture : source_color, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 shallow_color : source_color = vec3(0.38, 0.87, 0.88);
uniform vec3 deep_color : source_color = vec3(0.05, 0.45, 0.62);
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;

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

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = texture(depth_texture, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	view.xyz /= view.w;
	float diff = (-view.z) - (-VERTEX.z);
	if (diff < 0.0) {
		discard;
	}
	float depth_t = smoothstep(1.4, 9.0, diff);
	vec3 base = mix(shallow_color, deep_color, depth_t);
	// Ondulacao fina procedural (duas oitavas a derivar).
	float n = noise(world_pos.xz * 0.55 + vec2(TIME * 0.05, TIME * 0.03)) * 0.6
		+ noise(world_pos.xz * 1.4 - vec2(TIME * 0.04, 0.0)) * 0.4;
	base += (n - 0.5) * 0.10;
	// Cristas da folha do Marcelo, discretas, para manter a essencia.
	vec3 crest = texture(crest_texture, world_pos.xz / 7.0
		+ vec2(TIME * 0.006, TIME * 0.004)).rgb;
	base = mix(base, crest, 0.20 * (1.0 - depth_t * 0.5));
	NORMAL_MAP = normalize(vec3((n - 0.5) * 0.55, (noise(world_pos.xz * 0.9
		+ vec2(0.0, TIME * 0.045)) - 0.5) * 0.55, 1.0));
	// Espuma na margem: faixa por profundidade + ruido.
	float foam = (1.0 - smoothstep(0.9, 2.3, diff))
		* smoothstep(0.22, 0.62, n + 0.30 * sin(diff * 14.0 - TIME * 1.8));
	vec3 col = mix(base, vec3(0.98, 1.0, 1.0), clamp(foam, 0.0, 1.0)
		* (1.0 - night_factor * 0.4));
	vec3 deep_night = vec3(0.04, 0.15, 0.32);
	col = mix(col, vec3(1.0, 0.55, 0.25), sunset_factor * 0.14);
	col = mix(col, deep_night, night_factor * 0.72);
	ALBEDO = col;
	EMISSION = col * 0.06 * (1.0 - night_factor);
	float edge = smoothstep(37.5, 35.5, abs(world_pos.z))
		* smoothstep(-37.5, -35.5, world_pos.x)
		* smoothstep(57.0, 55.0, world_pos.x);
	ALPHA = mix(0.72, 0.94, depth_t) * smoothstep(0.0, 0.8, diff) * edge;
	ROUGHNESS = 0.08;
	SPECULAR = 0.75 * (1.0 - night_factor * 0.5);
}
