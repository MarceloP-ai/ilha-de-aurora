shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Vento + textura do arbusto (prévia fidelidade máxima).
// UV vem contínuo em metros; UV2.x é o destino no atlas
// (0 folha, 1 galho, 2 fruta). A repetição acontece dentro
// da célula, com margem, sem sangrar para a célula vizinha
// e sem retalho aleatório por face.

global uniform float clima_vento;
uniform sampler2D albedo_texture : filter_nearest, repeat_disable;
uniform float roughness = 0.95;
uniform float specular = 0.18;
uniform float wind_strength = 0.7;
uniform float wind_speed = 1.2;
uniform float wind_amplitude = 0.05;
uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float altura = 1.6;
uniform float base_y = 0.0;
uniform float uv_escala = 1.0;
varying vec3 normal_mundo;

void vertex() {
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float h = clamp((VERTEX.y - base_y) / altura, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = wp.x * 0.35 + wp.z * 0.27;
	float rajada = 0.65 + 0.35 * sin(TIME * wind_speed * (1.0 + clima_vento * 1.8) + fase);
	vec2 dir = normalize(wind_direction);
	VERTEX.xz += dir * wind_amplitude * wind_strength * (1.0 + clima_vento * 2.4) * h * h * rajada;
}

void fragment() {
	float celula = floor(UV2.x + 0.5);
	vec2 local = fract(UV * uv_escala);
	// Margem de ~1,5 px na célula de 256: sem sangrar para a
	// célula vizinha e sem quebrar a costura da amostra.
	vec2 atlas_uv = vec2((celula + 0.006 + local.x * 0.988) / 3.0,
		0.006 + local.y * 0.988);
	vec3 cor = texture(albedo_texture, atlas_uv).rgb;
	if (celula < 0.5) {
		// Vãos escuros da amostra suavizados só nas laterais
		// (no topo leem como sombra entre copas; de lado
		// leriam como buracos). Cor original no topo.
		float lum = dot(cor, vec3(0.299, 0.587, 0.114));
		float escuro = smoothstep(0.34, 0.16, lum);
		float lateral = 1.0 - smoothstep(0.35, 0.75, abs(normal_mundo.y));
		cor = mix(cor, cor * 1.30 + vec3(0.020, 0.026, 0.006),
			escuro * lateral * 0.65);
	}
	ALBEDO = cor * COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
