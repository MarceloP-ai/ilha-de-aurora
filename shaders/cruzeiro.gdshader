shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

// Bote e destrocos do cruzeiro (producao 2026-12-16, ciclo
// novo aprovado pelo Marcelo): GLB sem texturas embutidas;
// cada destino (nome do material no GLB) liga a uma celula
// do atlas partilhado 4x4. UV continuo em metros repete
// dentro da celula; amostra no miolo de 192 px da celula
// de 256 (gutter com wrap), mipmaps sem sangrar vizinhos.
// COLOR e a sombra por peca do modelo.

uniform sampler2D atlas : filter_nearest_mipmap, repeat_disable;
uniform vec2 celula = vec2(0.0, 0.0);
uniform float roughness = 0.88;
uniform float specular = 0.05;

void fragment() {
	vec2 local = fract(UV);
	vec2 atlas_uv = (celula + vec2(0.125) + local * 0.75) * 0.25;
	ALBEDO = texture(atlas, atlas_uv).rgb * COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
