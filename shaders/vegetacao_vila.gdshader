shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

// Vegetação baixa do vilarejo (2026-12-20): tufos de grama,
// flores, arbustos de folhas sobrepostas, samambaias, juncos e
// hera fundidos por setor 18x18 m numa malha só por setor.
// Cor de vértice com AO base->ponta; UV.x = peso do vento,
// UV.y = fase. Sem textura: a leitura vem da geometria.

void vertex() {
	float peso = UV.x;
	float fase = UV.y * 6.28318;
	float balanco = sin(TIME * 1.7 + fase) + 0.55 * sin(TIME * 2.9 + fase * 1.7);
	VERTEX.x += balanco * 0.030 * peso;
	VERTEX.z += balanco * 0.018 * peso;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.92;
	SPECULAR = 0.10;
}
