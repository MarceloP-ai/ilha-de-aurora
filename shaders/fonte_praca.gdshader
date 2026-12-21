shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled,
	diffuse_lambert_wrap, specular_schlick_ggx;

// Água da fonte-poço da praça: superfície polar sobre bacia
// oca de verdade. COLOR traz cor/alfa por profundidade,
// UV = mundo XZ em metros, UV2.x = profundidade normalizada,
// UV2.y = fração radial do anel (0 no pilar, 1 na parede).
// Ondulação, cáustica, espuma de borda/pilar e anéis nos
// quatro pontos onde os jatos caem; sem disco chapado.
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float opacidade : hint_range(0.0, 1.0) = 1.0;

varying vec3 mundo;
varying vec2 dados;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dados = UV2;
	// Respiração vertical mínima, presa na parede e no pilar:
	// a linha d'água não sobe na pedra nem abre fresta.
	float livre = smoothstep(0.04, 0.30, UV2.y)
		* (1.0 - smoothstep(0.86, 1.0, UV2.y));
	VERTEX.y += (sin(mundo.x * 5.2 + TIME * 2.1)
		+ sin(mundo.z * 6.1 - TIME * 1.7)) * 0.006 * livre;
}

float onda(vec2 p) {
	return sin(p.x * 7.3 + TIME * 2.0) * 0.42
		+ sin(p.y * 8.9 - TIME * 1.6) * 0.34
		+ sin((p.x + p.y) * 12.7 + TIME * 2.8) * 0.24;
}

void fragment() {
	vec3 cor = COLOR.rgb;
	float alfa = COLOR.a * opacidade;
	float prof = dados.x;
	float radial = dados.y;
	vec2 p = mundo.xz;
	float o = onda(p);

	// Normal perturbada por duas famílias de onda: o brilho
	// do sol quebra em faixas móveis em vez de pintar o disco.
	vec2 inclinacao = vec2(
		cos(p.x * 7.3 + TIME * 2.0) * 0.055
			+ cos((p.x + p.y) * 12.7 + TIME * 2.8) * 0.035,
		cos(p.y * 8.9 - TIME * 1.6) * 0.055
			+ cos((p.x + p.y) * 12.7 + TIME * 2.8) * 0.035);
	NORMAL = normalize(NORMAL + TANGENT * inclinacao.x
		+ BINORMAL * inclinacao.y);

	// Faixas claras de ondulação, mais visíveis no fundo.
	float brilho = smoothstep(0.68, 0.98, o) * (0.08 + prof * 0.15);
	cor += vec3(0.62, 0.84, 0.88) * brilho;

	// Cáustica no raso: luz dançando sobre o mosaico do fundo,
	// some onde a água aprofunda junto ao pilar.
	float caustica = smoothstep(0.42, 0.96,
		sin(p.x * 13.0 + TIME * 2.2) * sin(p.y * 11.0 - TIME * 1.8)
		+ sin((p.x - p.y) * 17.0 - TIME * 2.6) * 0.45);
	cor += vec3(0.42, 0.52, 0.40) * caustica
		* (1.0 - smoothstep(0.25, 0.72, prof)) * 0.28;
	alfa = max(alfa, caustica * 0.10);

	// Anéis onde cada jato cai (cardeais, raio 1,08 m) e
	// espuma fina contra parede interna e base do pilar.
	float espuma = 0.0;
	for (int i = 0; i < 4; i++) {
		float ang = float(i) * 1.5707963;
		vec2 impacto = vec2(cos(ang), sin(ang)) * 1.08;
		float d = distance(p, impacto);
		float anel = sin(d * 42.0 - TIME * 5.2 + float(i) * 1.7);
		espuma = max(espuma, smoothstep(0.30, 0.05, d)
			* smoothstep(0.25, 0.92, anel));
	}
	float borda = smoothstep(0.955, 0.995, radial)
		* smoothstep(0.10, 0.85, sin(atan(p.y, p.x) * 18.0
			+ TIME * 1.4));
	float pilar = (1.0 - smoothstep(0.015, 0.075, radial))
		* smoothstep(0.05, 0.85, sin(atan(p.y, p.x) * 14.0
			- TIME * 1.1));
	espuma = max(espuma, max(borda, pilar) * 0.72);
	cor = mix(cor, vec3(0.96, 0.99, 0.98), espuma * 0.52);
	alfa = max(alfa, espuma * 0.58);

	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = 0.07;
	SPECULAR = 0.88;
	// Fresnel suave + reflexo quente das lanternas à noite,
	// dosado para não virar gelatina luminosa.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float tremor = 0.5 + 0.5 * sin(p.x * 19.0 - TIME * 3.0)
		* sin(p.y * 16.0 + TIME * 2.4);
	EMISSION = cor * rim_noite * 0.20
		+ vec3(0.34, 0.54, 0.64) * fres * 0.045
		+ vec3(0.95, 0.58, 0.24) * rim_noite * tremor * 0.055;
}
