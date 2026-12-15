shader_type spatial;
// Setor da ilha (laboratorio): textura CONTINUA
// triplanar em espaco de mundo a partir do atlas
// 4x3 das amostras das folhas 390781/390782.
// Regioes: 0 grama, 1 terra, 2 agua, 3 espuma,
// 4 caminho, 5 pedra da falesia, 6 pedra de
// escadaria, 7 tronco, 8 folhagem, 9 cogumelos,
// 10 lanterna. Uma regiao por material; a cor de
// instancia (COLOR) da variacao de tom por peca.
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D atlas : source_color,
		filter_linear_mipmap_anisotropic, repeat_disable;
uniform float regiao = 0.0;
uniform float escala = 0.35;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float emissao = 0.0;

varying vec3 pos_mundo;
varying vec3 normal_mundo;
varying vec4 cor_instancia;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(
			(MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cor_instancia = COLOR;
}

vec3 amostrar(vec2 f) {
	vec2 dentro = vec2(0.02) + fract(f) * 0.96;
	vec2 celula = vec2(mod(regiao, 4.0),
			floor(regiao / 4.0));
	vec2 uv = (celula + dentro) / vec2(4.0, 3.0);
	return texture(atlas, uv).rgb;
}

void fragment() {
	vec3 pesos = pow(abs(normal_mundo), vec3(4.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	vec3 cor = amostrar(pos_mundo.zy * escala) * pesos.x
			+ amostrar(pos_mundo.xz * escala) * pesos.y
			+ amostrar(pos_mundo.xy * escala) * pesos.z;
	cor *= tinta.rgb * cor_instancia.rgb;
	ALBEDO = cor;
	EMISSION = cor * emissao;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
