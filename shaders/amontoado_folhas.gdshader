shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

// Amontoado de folhas caidas (producao 2026-12-16, ciclo novo):
// GLB do Blender por script sem texturas embutidas; cada destino
// (nome do material no GLB) liga a uma celula do atlas
// partilhado 2x2. UV vem continuo em metros e repete dentro
// da celula; a amostra ocupa o miolo de 192 px da celula de
// 256 (gutter de 32 px com wrap da propria amostra), por isso
// os mipmaps nao sangram para a celula vizinha. COLOR e a
// tinta por camada do modelo (sombra da base, topo claro) e
// a cor da instancia MultiMesh multiplica por cima.
// cull_disabled: as abas de folhas sao placas finas ancoradas
// no monte; de costas nao podem sumir.

uniform sampler2D atlas : filter_nearest_mipmap, repeat_disable;
uniform vec2 celula = vec2(0.0, 0.0);
uniform float roughness = 0.95;
uniform float specular = 0.06;

void fragment() {
	vec2 local = fract(UV);
	// Miolo da celula: 32..224 de 256 px.
	vec2 atlas_uv = (celula + vec2(0.125) + local * 0.75) * 0.5;
	vec3 cor = texture(atlas, atlas_uv).rgb;
	ALBEDO = cor * COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
