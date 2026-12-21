shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back, depth_prepass_alpha;

// Fade do interior das casas com telhado (2026-12-20):
// frente, lateral leste e telhado desvanecem com o Nino
// dentro (main.gd _update_roof_fade escreve "alfa"). So
// entra em cena durante o fade; fora dele a malha usa a
// variante opaca casas_telhado.gdshader.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;

varying vec4 cor_vertice;

void vertex() {
	cor_vertice = COLOR;
}

void fragment() {
	vec3 tex = texture(atlas, UV).rgb;
	// Reboco quente (melhoria 2026-12-20): células parede/parede-areia
	// do atlas (linha 2, colunas 0 e 3) menos claras de perto, com
	// mancha suave por UV local para não ler branco liso.
	vec2 celula = floor(UV * 4.0);
	if (celula.y == 2.0 && (celula.x == 0.0 || celula.x == 3.0)) {
		vec2 local = fract(UV * 4.0);
		float mancha = sin(local.x * 21.0 + local.y * 7.0) * 0.5
			+ sin(local.y * 27.0 - local.x * 5.0) * 0.5;
		tex *= vec3(0.80, 0.73, 0.62) * (0.94 + mancha * 0.05);
	}
	ALBEDO = tex * cor_vertice.rgb;
	ALPHA = alfa;
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim_noite * 0.18
		+ vec3(0.30, 0.42, 0.66) * fres * rim_noite * 0.18;
}
