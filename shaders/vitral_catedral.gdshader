shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Vitral da catedral: a cor da célula vem do vértice e a
// emissão é POR CÉLULA (antes a emissão era azul uniforme do
// material: de dia lavava, à noite estourava branco-azulado e
// apagava rubi/ouro). O chumbo é geometria (fundo escuro entre
// células recuadas), não losango de textura por cima do desenho.
uniform float emissao = 0.50;
uniform vec3 tinta_emissao : source_color = vec3(1.0, 0.96, 0.90);
uniform float noite = 0.0;

void fragment() {
	// Variação fina do vidro soprado, em metros (UV local do
	// painel): cada pedaço de ~14 cm varia um pouco de tom,
	// sem virar ruído nem pastel.
	vec2 celula = floor(UV * vec2(7.0, 5.0));
	float h = fract(sin(dot(celula, vec2(12.9898, 78.233)))
		* 43758.5453);
	float variacao = 0.90 + h * 0.18;
	vec3 base = COLOR.rgb * variacao;
	// Difusa contida: quem manda é a luz que atravessa o vidro
	// (emissão por célula), igual de fora e de dentro.
	ALBEDO = base * 0.52;
	EMISSION = base * tinta_emissao * emissao;
	ROUGHNESS = 0.38;
	SPECULAR = 0.62;
	// Brilho rasante discreto na borda do painel.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += vec3(0.50, 0.62, 0.85) * fres * 0.08
		* (1.0 - noite * 0.55);
}
