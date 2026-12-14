shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_disabled;

// Chama pixel da folha do Marcelo (2026-12-14): a textura da
// amostra rola para cima dentro de uma silhueta de chama em
// degraus (pixel), com tremeluzir por tempo. Sem luz propria:
// a OmniLight da fogueira continua a iluminar a volta.
uniform sampler2D textura_chama : source_color, filter_linear_mipmap;
uniform float velocidade : hint_range(0.0, 3.0) = 0.85;
uniform float energia : hint_range(0.0, 3.0) = 1.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Degraus pixel: quantiza a silhueta em celulas grossas.
	vec2 celula = floor(uv * vec2(14.0, 18.0)) / vec2(14.0, 18.0);
	float t = TIME * velocidade;
	// Largura da chama afunila com a altura e ondula.
	float altura = 1.0 - celula.y;
	float ondula = sin(t * 6.0 + altura * 9.0) * 0.05 * altura
		+ (hash(vec2(floor(t * 7.0), altura * 18.0)) - 0.5) * 0.06 * altura;
	float centro = abs(celula.x - 0.5 + ondula);
	float largura = mix(0.46, 0.03, pow(altura, 1.35));
	float dentro = step(centro, largura);
	// Ponta irregular: celulas do topo apagam ao acaso.
	float ponta = step(altura, 0.82 + hash(vec2(floor(t * 9.0), celula.x * 14.0)) * 0.18);
	vec2 uv_tex = vec2(uv.x, fract(uv.y * 0.85 - t * 0.55));
	vec3 cor = texture(textura_chama, uv_tex).rgb;
	// Nucleo quente em baixo, pontas laranja/vermelho.
	cor = mix(cor, vec3(1.0, 0.92, 0.55), (1.0 - altura) * 0.45);
	if (dentro * ponta < 0.5) {
		discard;
	}
	ALBEDO = cor * energia;
	ALPHA = 0.96;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	EMISSION = cor * energia;
}
