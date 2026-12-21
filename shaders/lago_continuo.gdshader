shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled,
	diffuse_lambert_wrap, specular_schlick_ggx;

// Lago contínuo dentro da bacia escavada: uma só superfície
// polar (sem blocos), cor/alfa por profundidade no COLOR,
// UV = mundo XZ, UV2.x = profundidade normalizada,
// UV2.y = fração radial (1,0 na linha d'água).
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float opacidade : hint_range(0.0, 1.0) = 1.0;

varying vec3 mundo;
varying vec2 dados;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dados = UV2;
	// Ondulação miúda só longe da margem: a linha d'água
	// fica colada na areia, sem subir/descer na borda.
	float margem = 1.0 - smoothstep(0.90, 1.0, UV2.y);
	VERTEX.y += (sin(mundo.x * 2.1 + TIME * 1.35)
		+ sin(mundo.z * 2.7 - TIME * 1.05)) * 0.011 * margem;
}

float onda(vec2 p) {
	return sin(p.x * 3.1 + TIME * 1.5) * 0.5
		+ sin(p.y * 4.3 - TIME * 1.15) * 0.32
		+ sin((p.x + p.y) * 6.7 + TIME * 2.0) * 0.18;
}

void fragment() {
	vec3 cor = COLOR.rgb;
	float alfa = COLOR.a * opacidade;
	float prof = dados.x;
	float borda = dados.y;
	float o = onda(mundo.xz);
	// Brilho de ondulação: faixas claras móveis, mais fortes
	// no meio/fundo onde a água é escura.
	float brilho = smoothstep(0.72, 0.98, o) * (0.10 + prof * 0.16);
	cor += vec3(0.65, 0.85, 0.90) * brilho;
	// Cáustica rasa perto da margem: luz dançando sobre a areia.
	float caustica = smoothstep(0.55, 0.95,
		sin(mundo.x * 7.0 + TIME * 1.8) * sin(mundo.z * 6.2 - TIME * 1.4));
	cor += vec3(0.45, 0.55, 0.42) * caustica
		* (1.0 - smoothstep(0.05, 0.38, prof)) * 0.22;
	// Espuma da linha d'água: anéis quebrados que respiram
	// contra a margem, sem corte reto de bloco.
	float anel = sin(borda * 95.0 - TIME * 1.7
		+ sin(atan(mundo.z - 17.5, mundo.x - 19.5) * 9.0) * 1.6);
	float espuma = smoothstep(0.965, 0.992, borda)
		* smoothstep(0.15, 0.85, anel);
	cor = mix(cor, vec3(0.97, 0.99, 0.98), espuma * 0.45);
	alfa = max(alfa, espuma * 0.55);
	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = 0.08;
	SPECULAR = 0.85;
	// Fresnel suave: borda da vista clareia como água de verdade.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = cor * rim_noite * 0.35
		+ vec3(0.35, 0.55, 0.65) * fres * 0.05
		+ vec3(0.10, 0.35, 0.55) * rim_noite * prof * 0.22;
}
