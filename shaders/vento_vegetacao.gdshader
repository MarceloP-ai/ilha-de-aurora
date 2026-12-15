shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

// Vento leve para vegetação — Item 8 (laboratório).
// Só deslocamento de VÉRTICE (sem custo por pixel): a base fica presa
// ao chão e o topo balança mais. Amplitude máxima 0.06 m com força 1.0
// — subtil, nunca deforma a planta. A fase vem da posição no mundo,
// por isso cada planta balança com um ritmo diferente. A inclinação
// tem sempre uma parte constante (0.65): o vento lê-se nas capturas
// paradas, nunca fica a zero no instante da foto.
// Aplicar SÓ a grama, arbustos, flores e copas de árvores — NUNCA a
// pedras, terreno, troncos ou objetos estáticos. O aspeto base replica
// o material_vegetacao_folha (cor, normal e rugosidade), por isso o
// lado "sem vento" (StandardMaterial) e o lado "com vento" são
// comparáveis. Custo: ~2 sin por vértice, só na vegetação.

global uniform float clima_vento;
uniform vec4 albedo_color : source_color = vec4(0.32, 0.58, 0.18, 1.0);
uniform sampler2D normal_texture;
uniform sampler2D roughness_texture;
uniform float roughness = 0.9;
uniform float specular = 0.5;
uniform bool usar_cor_vertice = false; // flores/arbustos/copas (ARRAY_COLOR)
uniform float wind_strength = 0.5; // 0 = parado, 1 = máximo
uniform float wind_speed = 1.2; // oscilações por segundo (rad/s)
uniform float wind_amplitude = 0.06; // metros no topo, com força 1.0
uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float altura = 0.5; // altura total da malha (m)
uniform float base_y = -0.25; // y local da base da malha

void vertex() {
	// 0 na base, 1 no topo: a base fica presa ao chão.
	float h = clamp((VERTEX.y - base_y) / altura, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = wp.x * 0.35 + wp.z * 0.27;
	// Rajada: 0.65 de inclinação constante + 0.35 de oscilação.
	float rajada = 0.65 + 0.35 * sin(TIME * wind_speed * (1.0 + clima_vento * 1.8) + fase);
	vec2 dir = normalize(wind_direction);
	VERTEX.xz += dir * wind_amplitude * wind_strength * (1.0 + clima_vento * 2.4) * h * rajada;
}

void fragment() {
	vec3 base = albedo_color.rgb;
	if (usar_cor_vertice) {
		base *= COLOR.rgb;
	}
	ALBEDO = base;
	NORMAL_MAP = texture(normal_texture, UV).rgb * 2.0 - 1.0;
	ROUGHNESS = texture(roughness_texture, UV).r * roughness;
	SPECULAR = specular;
}
