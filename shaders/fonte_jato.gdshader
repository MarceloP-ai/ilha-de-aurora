shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled,
	diffuse_lambert_wrap, specular_schlick_ggx;

// Jatos, gotas e espuma da fonte: COLOR traz cor/alfa,
// UV.y corre ao longo do arco (0 na bica, 1 no impacto) e
// UV2.x marca o papel (0 jato, 1 gota, 2 espuma). Faixas de
// fluxo descem pelo arco; nada de caixa reta translúcida.
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;

varying vec3 mundo;
varying vec2 dados;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dados = UV2;
}

void fragment() {
	vec3 cor = COLOR.rgb;
	float alfa = COLOR.a;
	float fluxo = 0.5 + 0.5 * sin(UV.y * 46.0 - TIME * 13.0
		+ sin(UV.x * 12.566) * 1.4);
	if (dados.x < 0.5) {
		// Jato: núcleo claro com faixas rápidas; afina o alfa
		// na saída da bica e abre no impacto.
		cor += vec3(0.55, 0.72, 0.74) * fluxo * 0.34;
		alfa *= 0.72 + fluxo * 0.38;
		alfa *= smoothstep(0.0, 0.10, UV.y)
			* (1.0 - smoothstep(0.92, 1.0, UV.y) * 0.35);
	} else if (dados.x < 1.5) {
		// Gotas: cintilam fora de fase umas das outras.
		float cintila = 0.55 + 0.45 * sin(TIME * 7.0 + UV.x * 39.0);
		cor += vec3(0.50, 0.68, 0.70) * cintila * 0.30;
		alfa *= cintila;
	} else {
		// Espuma: anéis quebrados respirando no impacto/borda.
		float anel = 0.5 + 0.5 * sin(UV.y * 34.0 - TIME * 4.6
			+ UV.x * 25.0);
		cor = mix(cor, vec3(0.97, 0.99, 0.98), anel * 0.45);
		alfa *= 0.45 + anel * 0.55;
	}
	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = 0.08;
	SPECULAR = 0.85;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = cor * rim_noite * 0.22
		+ vec3(0.34, 0.54, 0.64) * fres * 0.05;
}
