shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Casas com telhado (2026-12-20): atlas 4x4 pintado por
// codigo + cor de vertice, rim azul da noite como nos
// muros/blocos. Variante OPACA: nao escreve ALPHA, fica
// na fila opaca com profundidade (licao da cabana no S24:
// ALPHA sempre escrito punha a malha na fila transparente
// sem escrita de profundidade e lados sumiam no aparelho).
// O fade do interior usa casas_telhado_fade.gdshader, que
// so entra com o Nino dentro (main.gd _update_roof_fade).

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;

varying vec4 cor_vertice;

void vertex() {
	cor_vertice = COLOR;
}

void fragment() {
	vec3 tex = texture(atlas, UV).rgb;
	ALBEDO = tex * cor_vertice.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim_noite * 0.18
		+ vec3(0.30, 0.42, 0.66) * fres * rim_noite * 0.18;
}
