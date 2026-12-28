shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Borda de corte do diorama (ajustes finos 2026-12-28):
// as faces laterais da base eram marrom-claro retas/lisas.
// Estratificacao em espaco de mundo, sem geometria nova e
// sem draw calls novos (mesmas 6 caixas, 1 material):
// solo no topo, 2 niveis de rocha com fronteira ondulada e
// tercio inferior escurecendo para assentar o bloco.

uniform sampler2D detalhe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 mundo;
varying vec3 normal_mundo;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec3 srgb(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Grao da textura procedural de chao, em metros de mundo.
	vec2 uv_lado = vec2(mundo.x + mundo.z, mundo.y) * 0.55;
	float grao = texture(detalhe, uv_lado).r;
	float relevo = 0.86 + 0.26 * grao;
	vec3 cor;
	if (normal_mundo.y > 0.5) {
		// Topo (frisa visivel): solo quente como antes.
		float grao_topo = texture(detalhe, mundo.xz * 0.55).r;
		cor = srgb(vec3(0.64, 0.54, 0.43)) * (0.86 + 0.26 * grao_topo);
	} else if (normal_mundo.y < -0.5) {
		cor = srgb(vec3(0.30, 0.25, 0.20)) * relevo;
	} else {
		// Fronteiras onduladas: a faixa nao le regua reta.
		float onda = (ruido(vec2((mundo.x + mundo.z) * 0.08, 3.7)) - 0.5) * 0.55
			+ (ruido(vec2((mundo.x - mundo.z) * 0.23, 9.1)) - 0.5) * 0.22;
		float y = mundo.y + onda;
		vec3 solo = srgb(vec3(0.60, 0.50, 0.40));
		vec3 rocha1 = srgb(vec3(0.56, 0.47, 0.37));
		vec3 rocha2 = srgb(vec3(0.49, 0.41, 0.33));
		vec3 fundo = srgb(vec3(0.31, 0.26, 0.21));
		cor = solo;
		cor = mix(cor, rocha1, smoothstep(-0.70, -1.05, y));
		cor = mix(cor, rocha2, smoothstep(-2.40, -2.80, y));
		// Tercico inferior escurece ate a base (-6,45 m).
		cor = mix(cor, fundo, smoothstep(-4.30, -6.45, y) * 0.85);
		// Linhas de estratificacao: filete escuro nas fronteiras
		// e estratos finos intercalados, sempre subtis.
		float filete = smoothstep(0.10, 0.02, abs(y + 0.88))
			+ smoothstep(0.10, 0.02, abs(y + 2.60))
			+ smoothstep(0.12, 0.03, abs(y + 4.35));
		cor *= 1.0 - clamp(filete, 0.0, 1.0) * 0.20;
		float estrato = sin(y * 7.4 + ruido(vec2(mundo.x + mundo.z, 1.3)) * 2.2);
		cor *= 0.97 + 0.03 * estrato;
		// Manchas de rocha e escorrimento vertical muito leve.
		float mancha = ruido(vec2((mundo.x + mundo.z) * 0.16, mundo.y * 0.55));
		cor *= 0.90 + 0.18 * mancha;
		float escorre = ruido(vec2((mundo.x - mundo.z) * 1.35, 4.2));
		cor *= 1.0 - smoothstep(0.72, 0.95, escorre) * 0.07;
		cor *= relevo;
	}
	ALBEDO = cor;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
