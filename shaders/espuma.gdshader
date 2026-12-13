shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert;

// Espuma da margem — faixa de onda branca da folha de texturas do
// Marcelo (2026-12-13). Amostragem por coordenadas do mundo: a
// faixa atravessa as celulas da beira sem repetir por celula e
// deriva devagar. Alfa e escurecimento noturno seguem o ciclo
// (night_factor de main.gd); antes era StandardMaterial3D com
// uv1_offset por celula.

uniform sampler2D foam_texture : source_color, repeat_enable;
uniform float alpha = 0.85;
uniform float night_factor = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Faixa longa no eixo x do mundo, a derivar; segunda camada
	// cruzada mais fraca para nao ler como padrao unico.
	vec2 uv1 = vec2(world_pos.x / 9.0 + TIME * 0.01,
		world_pos.z / 2.4);
	vec2 uv2 = vec2(world_pos.z / 8.0 - TIME * 0.008,
		world_pos.x / 2.8 + 0.37);
	float a1 = texture(foam_texture, uv1).a;
	float a2 = texture(foam_texture, uv2).a;
	float pulse = 0.82 + 0.18 * sin(TIME * 0.7 + world_pos.x * 0.35
		+ world_pos.z * 0.28);
	float foam_a = clamp(a1 + a2 * 0.55, 0.0, 1.0) * pulse;
	vec3 day_col = vec3(0.98, 1.0, 1.0);
	vec3 night_col = vec3(0.45, 0.55, 0.70);
	ALBEDO = mix(day_col, night_col, night_factor);
	ALPHA = foam_a * alpha * mix(1.0, 0.7, night_factor);
	ROUGHNESS = 0.4;
	SPECULAR = 0.3;
	EMISSION = ALBEDO * 0.05 * (1.0 - night_factor);
}
