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

uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;

varying vec4 cor_vertice;

void vertex() {
	cor_vertice = COLOR;
}

void fragment() {
	vec2 uv32 = (floor(UV * 128.0) + 0.5) / 128.0;
	vec3 tex = texture(atlas, uv32).rgb;

	// Relevo falso por gradiente do atlas (correção 2026-12-20):
	// junta/canal/crista ganham luz e sombra sem custo de malha.
	float lum_c = dot(tex, vec3(0.35, 0.50, 0.15));
	float lum_x = dot(texture(atlas, uv32 + vec2(0.0078125, 0.0)).rgb, vec3(0.35, 0.50, 0.15));
	float lum_y = dot(texture(atlas, uv32 + vec2(0.0, 0.0078125)).rgb, vec3(0.35, 0.50, 0.15));
	tex = clamp((tex - 0.5) * 1.14 + 0.5, 0.0, 1.0);
	tex *= clamp(1.0 + ((lum_c - lum_x) + (lum_c - lum_y)) * 2.0, 0.78, 1.24);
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
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim_noite * 0.18
		+ vec3(0.30, 0.42, 0.66) * fres * rim_noite * 0.18;
}
