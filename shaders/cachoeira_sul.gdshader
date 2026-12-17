shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, diffuse_lambert_wrap,
	specular_schlick_ggx, cull_disabled;

// Cachoeira na saida sul do rio (producao, aprovada
// pelo Marcelo em 2026-12-17). Mesma agua do rio:
// celula 4 do atlas continuo,
// filter_nearest, UV.x*0.8 na largura, UV.y em metros
// de perfil x0.55 e scroll 0.22 no labio, como em
// terreno_agua_canal.gdshader. A coordenada ao longo
// da queda comprime-se depois da borda (softplus), por
// isso os tracinhos esticam e a velocidade aparente
// sobe sem salto na emenda com o rio.
uniform sampler2D albedo_texture : filter_nearest, repeat_disable;
uniform vec3 tinta_agua = vec3(0.3613, 1.1105, 1.2809);
uniform float chuva : hint_range(0.0, 1.0) = 0.0;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
// Compensa a folha vertical receber a luz de outro
// jeito que o rio horizontal e cair sobre a base
// marrom: sem isto a queda media ~10% mais escura.
uniform float compensacao = 1.16;

const vec3 TINTA_AGUA_PRIMAVERA = vec3(0.3613, 1.1105, 1.2809);

float hash_celula(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	// UV.y vem em metros de perfil (0 na sobreposicao
	// com o rio, ~4,5 no fundo da folha).
	float livre = smoothstep(0.9, 3.0, UV.y);
	VERTEX.z += sin(TIME * 2.1 + UV.x * 13.0 + UV.y * 1.4)
		* 0.010 * livre;
	VERTEX.x += sin(TIME * 1.6 + UV.y * 2.2)
		* 0.005 * livre;
}

void fragment() {
	float s = UV.y;
	// f(s): 0.55 UV/m no labio (igual ao rio), a cair
	// para ~0.30 UV/m na parte baixa; a chuva estica
	// um pouco mais. Velocidade aparente = 0.22/f'(s).
	float estica = 0.25 * (1.0 + chuva * 0.30);
	float f = 0.55 * s - estica * 0.45
		* log(1.0 + exp((s - 1.15) / 0.45));
	vec2 rolado = vec2(UV.x * 0.8, f - TIME * 0.22);
	vec2 local = fract(rolado);
	vec2 atlas_uv = vec2(
		(4.0 + 0.006 + local.x * 0.988) / 6.0,
		0.006 + local.y * 0.988);
	vec3 cor = texture(albedo_texture, atlas_uv).rgb;
	cor *= tinta_agua / TINTA_AGUA_PRIMAVERA;
	// Compensacao so na parte vertical: no labio
	// horizontal a cor fica identica a do rio.
	cor *= mix(1.0, compensacao, smoothstep(0.6, 1.7, s));

	// Espuma sem padrao proprio: clareia apenas os
	// tracinhos ja claros da celula do rio, em faixa
	// estreita no labio e outra na base. Sem hash em
	// blocos nem branco quase puro, para nao ler como
	// retangulos agrupados sobre a curva.
	float brilho_textura = dot(
		texture(albedo_texture, atlas_uv).rgb,
		vec3(0.3333));
	float tracinho_claro = smoothstep(0.54, 0.72,
		brilho_textura);
	float espuma_labio = smoothstep(0.58, 0.78, s)
		* (1.0 - smoothstep(0.96, 1.20, s))
		* tracinho_claro;
	float espuma_base = smoothstep(3.55, 3.90, s)
		* (1.0 - smoothstep(4.35, 4.72, s))
		* tracinho_claro;
	float espuma = clamp(espuma_labio * 0.85
		+ espuma_base * 0.65, 0.0, 1.0);
	cor = mix(cor, vec3(0.82, 0.96, 0.97), espuma * 0.22);

	// Bordas e dissolucao com variacao fina por coluna:
	// dentes pequenos e espacados, sem corte duro. A
	// folha desce ate perto da nevoa e o alfa some de
	// forma continua na parte baixa.
	float borda = min(UV.x, 1.0 - UV.x);
	float dente = hash_celula(vec2(0.0, floor(s * 18.0)));
	float margem = smoothstep(0.0, 0.045 + dente * 0.035,
		borda);
	float entrada = smoothstep(0.0, 0.55, s);
	float coluna = hash_celula(vec2(floor(UV.x * 72.0), 3.0));
	float dissolucao = 1.0 - smoothstep(3.72, 4.74,
		s + (coluna - 0.5) * 0.10);
	float alfa = 0.82 * (0.94 + chuva * 0.12);
	ALBEDO = cor;
	ALPHA = clamp(alfa * margem * entrada * dissolucao
		+ espuma * 0.04 * dissolucao, 0.0, 0.93);
	EMISSION = cor * noite * 0.10;
	ROUGHNESS = 0.25;
	SPECULAR = 0.65;
}
