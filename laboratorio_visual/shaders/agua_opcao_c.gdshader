shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled;

// LAB Opcao C — agua de brinquedo/diorama (2026-12-13): plano
// subdividido com ondas suaves de vertice (Gerstner leve,
// amplitude de centimetros), cor em faixas escalonadas
// (cel) turquesa -> azul, cristas brancas onde a onda
// culmina. Sem texturas, sem leitura de profundidade:
// a essencia maquete/plastico do jogo.

uniform vec3 shallow_color : source_color = vec3(0.35, 0.86, 0.88);
uniform vec3 mid_color : source_color = vec3(0.16, 0.72, 0.82);
uniform vec3 deep_color : source_color = vec3(0.06, 0.50, 0.68);
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;

varying vec3 world_pos;
varying float crest;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wp.x * 0.85 + TIME * 0.9);
	float w2 = sin((wp.x * 0.7 + wp.z * 1.1) * 0.42 - TIME * 0.7);
	float w3 = cos(wp.z * 0.8 - TIME * 0.55);
	float h = (w1 + w2 + w3) / 3.0;
	VERTEX.y += h * 0.055;
	// Deslocamento horizontal leve tipo Gerstner (crista aguda).
	VERTEX.x += cos(wp.x * 0.85 + TIME * 0.9) * 0.03;
	VERTEX.z += sin(wp.z * 0.8 - TIME * 0.55) * 0.03;
	crest = h * 0.5 + 0.5;
	world_pos = wp;
}

void fragment() {
	// Faixas escalonadas por ruido lento + altura da onda.
	float band = crest * 0.65
		+ 0.35 * (0.5 + 0.5 * sin(world_pos.x * 0.42 + world_pos.z * 0.30
		+ TIME * 0.05));
	vec3 col = deep_color;
	col = mix(col, mid_color, step(0.38, band));
	col = mix(col, shallow_color, step(0.62, band));
	// Crista branca fina no topo da onda.
	float foam = smoothstep(0.93, 0.99, crest
		+ 0.08 * sin(world_pos.x * 1.7 + world_pos.z * 1.3));
	col = mix(col, vec3(0.98, 1.0, 1.0), foam * (1.0 - night_factor * 0.4));
	vec3 deep_night = vec3(0.04, 0.15, 0.32);
	col = mix(col, vec3(1.0, 0.55, 0.25), sunset_factor * 0.14);
	col = mix(col, deep_night, night_factor * 0.72);
	ALBEDO = col;
	EMISSION = col * 0.10 * (1.0 - night_factor);
	ALPHA = 0.94;
	ROUGHNESS = 0.35;
}
