shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Terreno do vilarejo. Correção 2026-12-20 (texturas chapadas):
// detalhe por pixel em duas escalas + normal + paralelepípedo
// com junta na praça, em espaço de mundo (sem costura de UV).
// Correção vegetação 2026-12-20 (chão liso, falta grama): o
// gramado ganha lâminas desenhadas por pixel em duas rotações,
// manchas secas/trevo em macro escala, seixos e sulcos na terra
// dos caminhos, musgo nas juntas da praça e faixa úmida escura
// na margem do lago. A geometria de tufos/flores/arbustos vem
// fundida por setor em main.gd (_vegetacao_vila).
// Lago 2026-12-20: fundo em gradiente de profundidade
// (areia clara só na rasa, lama escura no centro), sem
// lâminas de grama debaixo d'água e cáusticas na rasa.

uniform sampler2D detalhe : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detalhe_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Corte da catedral: 1 só com Nino dentro (interior/cripta).
// Descarta o terreno sob o corpo para a cripta não ficar
// tapada pela colina; fora, 0 e o terreno é íntegro.
uniform float corte_catedral = 0.0;
// Corte da taberna: 1 só com Nino dentro; descarta o terreno
// sob o corpo para a adega não ficar tapada pelo platô.
uniform float corte_taberna = 0.0;

varying vec3 mundo;
varying vec4 cor_vertice;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Lâmina de grama por pixel: célula estreita e alta, traço que
// afina para a ponta; devolve 0 fora, 0..1 ao longo da lâmina.
float lamina(vec2 p, vec2 celula, float semente) {
	vec2 q = p / celula;
	vec2 id = floor(q);
	vec2 f = fract(q);
	float h = hash21(id + semente);
	if (h < 0.30) {
		return 0.0;
	}
	float centro = 0.5 + (h - 0.5) * 0.36;
	float largura = 0.20 * (1.0 - f.y * 0.82);
	if (abs(f.x - centro) > largura || f.y > 0.35 + h * 0.65) {
		return 0.0;
	}
	return f.y;
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cor_vertice = COLOR;
}

void fragment() {
	if (corte_catedral > 0.5) {
		vec2 rel_cat = mundo.xz - vec2(-17.6, -16.6);
		vec2 local_cat = vec2(
			rel_cat.x * 0.9131 - rel_cat.y * 0.4078,
			rel_cat.x * 0.4078 + rel_cat.y * 0.9131);
		if (abs(local_cat.x) < 6.78 && local_cat.y > -10.55
				&& local_cat.y < 8.88) {
			discard;
		}
	}
	if (corte_taberna > 0.5) {
		vec2 local_tab = mundo.xz - vec2(-10.6, 18.0);
		if (abs(local_tab.x) < 4.72 && abs(local_tab.y) < 4.92) {
			discard;
		}
	}
	vec2 uv_grande = mundo.xz / 2.6;
	vec2 uv_fino = vec2(mundo.x * 0.83 - mundo.z * 0.55,
		mundo.x * 0.55 + mundo.z * 0.83) / 0.72;
	float det_g = texture(detalhe, uv_grande).r;
	float det_f = texture(detalhe, uv_fino).r;
	float relevo = (0.80 + 0.28 * det_g) * (0.90 + 0.16 * det_f);
	vec3 base = cor_vertice.rgb * relevo;

	// Lago: distância elíptica e batimetria iguais às de main.gd.
	vec2 rel_lago = vec2((mundo.x - 19.5) / 1.22, mundo.z - 17.5);
	float d_lago = length(rel_lago);
	// Margem orgânica igual à do script (_margem_lago_delta):
	// sem isto fundo/faixa úmida/grama deslocavam ~0,9 m da
	// linha d'água real.
	float ang_lago = atan(rel_lago.y, rel_lago.x);
	d_lago -= 0.42 * sin(ang_lago * 3.0 + 0.7)
		+ 0.28 * sin(ang_lago * 5.0 - 1.3)
		+ 0.16 * sin(ang_lago * 8.0 + 2.1);
	float prof_lago = 0.22
		+ 0.55 * (1.0 - smoothstep(4.9, 6.7, d_lago))
		+ 0.65 * (1.0 - smoothstep(3.7, 5.2, d_lago))
		+ 0.75 * (1.0 - smoothstep(2.4, 4.0, d_lago))
		+ 0.55 * (1.0 - smoothstep(0.8, 2.6, d_lago));
	float peso_fundo = 1.0 - smoothstep(6.85, 7.55, d_lago);

	// Máscaras por substância a partir da cor de vértice (linear).
	// Dentro do lago não há lâmina de grama nem seixo de caminho:
	// o fundo azul-esverdeado disparava a máscara de gramado.
	float verde = smoothstep(0.02, 0.10,
		cor_vertice.g - max(cor_vertice.r, cor_vertice.b))
		* (1.0 - peso_fundo);
	float terra = smoothstep(0.015, 0.07, cor_vertice.r - cor_vertice.g)
		* (1.0 - verde) * (1.0 - peso_fundo);

	// Gramado: manchas macro (seco/trevo/sombra) + lâminas.
	if (verde > 0.003) {
		float mancha = ruido(mundo.xz / 3.9);
		float mancha2 = ruido(mundo.xz / 1.45 + 7.3);
		vec3 grama = base;
		grama = mix(grama, vec3(0.30, 0.34, 0.10),
			smoothstep(0.62, 0.92, mancha) * 0.42);
		grama = mix(grama, vec3(0.015, 0.10, 0.025),
			smoothstep(0.38, 0.10, mancha) * 0.45);
		grama *= 0.88 + 0.24 * mancha2;
		vec2 rot1 = vec2(mundo.x * 0.86 - mundo.z * 0.51,
			mundo.x * 0.51 + mundo.z * 0.86);
		vec2 rot2 = vec2(mundo.x * 0.34 + mundo.z * 0.94,
			-mundo.x * 0.94 + mundo.z * 0.34);
		float lam1 = lamina(rot1, vec2(0.17, 0.46), 3.1);
		float lam2 = lamina(rot2 + 11.7, vec2(0.13, 0.34), 8.4);
		vec3 cor_lam1 = mix(vec3(0.012, 0.09, 0.02),
			vec3(0.16, 0.42, 0.10), lam1);
		vec3 cor_lam2 = mix(vec3(0.02, 0.12, 0.03),
			vec3(0.24, 0.50, 0.13), lam2);
		grama = mix(grama, cor_lam1, step(0.001, lam1) * 0.55);
		grama = mix(grama, cor_lam2, step(0.001, lam2) * 0.45);
		// Trevo: pontinhos claros/escuros esparsos, em coordenadas
		// rodadas para não ler grade de losangos.
		vec2 cel_t = floor(rot1 / 0.31);
		float ht = hash21(cel_t + 21.0);
		if (ht > 0.965) {
			grama = mix(grama, vec3(0.20, 0.48, 0.16), 0.34);
		} else if (ht < 0.03) {
			grama = mix(grama, vec3(0.05, 0.16, 0.04), 0.34);
		}
		base = mix(base, grama, verde);
	}

	// Caminhos de terra: seixos, grão grosso e manchas de uso.
	if (terra > 0.003) {
		vec2 cel_s = vec2(mundo.x * 0.86 - mundo.z * 0.51,
			mundo.x * 0.51 + mundo.z * 0.86) / 0.38;
		vec2 id_s = floor(cel_s);
		vec2 f_s = fract(cel_s);
		float hs = hash21(id_s + 5.0);
		vec2 centro_s = vec2(0.25 + hs * 0.5, 0.25 + fract(hs * 7.0) * 0.5);
		float d_seixo = length((f_s - centro_s) * vec2(1.0, 1.35));
		vec3 caminho = base * (0.86 + 0.28 * ruido(mundo.xz / 1.1 + 3.0));
		caminho = mix(caminho, vec3(0.30, 0.25, 0.19),
			smoothstep(0.24, 0.12, d_seixo) * step(0.55, hs) * 0.45);
		caminho = mix(caminho, vec3(0.10, 0.07, 0.04),
			smoothstep(0.75, 0.95, ruido(mundo.xz / 0.55 + 9.0)) * 0.35);
		base = mix(base, caminho, terra);
	}

	// Praça central remodelada: paralelepípedo com junta e
	// musgo + padrão cívico legível em espaço de mundo —
	// anéis de pedra clara/escura, faixas das ruas convergindo
	// ao marco, canal de drenagem anelar úmido, xadrez da
	// borda, medalhão central e desgaste polido de rodas/pés.
	float d_praca = length(mundo.xz);
	float peso_praca = 1.0 - smoothstep(8.9, 9.9, d_praca);
	if (peso_praca > 0.001) {
		vec2 cel = mundo.xz / 0.74;
		cel.x += mod(floor(cel.y), 2.0) * 0.5;
		vec2 f = fract(cel);
		float borda = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float tom = 0.80 + hash21(floor(cel)) * 0.30;
		vec3 pedra = vec3(0.58, 0.53, 0.44) * tom * (0.88 + 0.18 * det_f);
		float junta = 1.0 - smoothstep(0.02, 0.13, borda);
		pedra *= mix(0.68, 1.0, smoothstep(0.02, 0.13, borda));
		pedra *= 0.92 + 0.16 * smoothstep(0.13, 0.30, borda);
		float musgo = junta * smoothstep(4.5, 8.6, d_praca)
			* smoothstep(0.45, 0.8, ruido(mundo.xz / 1.3 + 4.0));
		pedra = mix(pedra, vec3(0.03, 0.14, 0.04), musgo * 0.8);
		float ang_praca = atan(mundo.z, mundo.x);
		// Anéis concêntricos: faixas claras com filete escuro.
		float anel = smoothstep(0.30, 0.12, abs(d_praca - 5.65))
			+ smoothstep(0.34, 0.14, abs(d_praca - 8.55))
			+ smoothstep(0.26, 0.10, abs(d_praca - 3.05));
		pedra = mix(pedra, vec3(0.72, 0.66, 0.54) * (0.90 + 0.16 * det_f),
			clamp(anel, 0.0, 1.0) * 0.75);
		float filete = smoothstep(0.07, 0.02, abs(d_praca - 5.28))
			+ smoothstep(0.07, 0.02, abs(d_praca - 6.02))
			+ smoothstep(0.07, 0.02, abs(d_praca - 8.16));
		pedra *= 1.0 - clamp(filete, 0.0, 1.0) * 0.42;
		// Faixas das 5 ruas convergindo (sul/oeste/leste/NW/NE):
		// pedra clara com bordas escuras de drenagem lateral.
		float faixa = 0.0;
		float borda_faixa = 0.0;
		for (int i = 0; i < 5; i++) {
			vec2 dir_rua = vec2(0.0, 1.0);
			if (i == 1) { dir_rua = normalize(vec2(-1.0, 0.05)); }
			if (i == 2) { dir_rua = normalize(vec2(1.0, 0.14)); }
			if (i == 3) { dir_rua = normalize(vec2(-0.71, -0.71)); }
			if (i == 4) { dir_rua = normalize(vec2(0.71, -0.71)); }
			float proj = dot(mundo.xz, dir_rua);
			float lateral = abs(mundo.x * dir_rua.y
				- mundo.z * dir_rua.x);
			float dentro = smoothstep(2.45, 3.05, proj)
				* (1.0 - smoothstep(8.95, 9.45, proj));
			faixa = max(faixa, dentro
				* (1.0 - smoothstep(0.78, 0.95, lateral)));
			borda_faixa = max(borda_faixa, dentro
				* smoothstep(0.72, 0.86, lateral)
				* (1.0 - smoothstep(0.92, 1.05, lateral)));
		}
		pedra = mix(pedra, vec3(0.76, 0.70, 0.57) * (0.90 + 0.15 * det_f),
			faixa * 0.72);
		pedra *= 1.0 - borda_faixa * 0.38;
		// Canal de drenagem anelar: escuro e úmido.
		float canal = 1.0 - smoothstep(0.14, 0.24, abs(d_praca - 7.95));
		pedra = mix(pedra, vec3(0.10, 0.12, 0.11), canal * 0.82);
		// Xadrez da borda externa (anel de fecho da praça).
		float xadrez = step(0.5, fract(ang_praca * 7.639
			+ step(8.78, d_praca) * 0.5));
		float peso_xadrez = smoothstep(8.55, 8.72, d_praca)
			* (1.0 - smoothstep(9.05, 9.30, d_praca));
		pedra = mix(pedra, mix(vec3(0.30, 0.32, 0.34),
			vec3(0.78, 0.72, 0.60), xadrez), peso_xadrez * 0.80);
		// Medalhao central sob a fonte + desgaste de circulação.
		float medalhao = 1.0 - smoothstep(2.55, 2.85, d_praca);
		float raios = step(0.5, fract(ang_praca * 3.8197));
		pedra = mix(pedra, mix(vec3(0.05, 0.30, 0.34),
			vec3(0.62, 0.30, 0.16), raios), medalhao * 0.55);
		float desgaste = smoothstep(0.55, 0.15, abs(d_praca - 6.52))
			* (0.45 + 0.55 * ruido(mundo.xz / 1.7 + 9.0));
		pedra *= 1.0 - desgaste * 0.20;
		float pisado = smoothstep(3.4, 4.4, d_praca)
			* (1.0 - smoothstep(6.8, 8.2, d_praca))
			* ruido(mundo.xz / 2.3 + 15.0);
		pedra *= 0.94 + pisado * 0.12;
		base = mix(base, pedra, peso_praca);
	}

	// Fundo do lago: gradiente areia -> silte -> lama escura,
	// grão/seixo submerso e cáusticas só onde a água é rasa
	// (no fundo o sinal some, como na água de verdade).
	if (peso_fundo > 0.001) {
		vec3 fundo = vec3(0.42, 0.30, 0.13);
		fundo = mix(fundo, vec3(0.15, 0.17, 0.06),
			smoothstep(0.25, 0.95, prof_lago));
		fundo = mix(fundo, vec3(0.027, 0.11, 0.06),
			smoothstep(0.95, 1.80, prof_lago));
		fundo = mix(fundo, vec3(0.004, 0.022, 0.027),
			smoothstep(1.80, 2.65, prof_lago));
		float grao_fundo = ruido(mundo.xz / 0.55 + 13.0);
		fundo *= 0.82 + 0.36 * grao_fundo;
		float seixo_fundo = smoothstep(0.72, 0.95,
			ruido(mundo.xz / 0.34 + 27.0))
			* (1.0 - smoothstep(0.8, 1.7, prof_lago));
		fundo = mix(fundo, vec3(0.16, 0.15, 0.12), seixo_fundo * 0.55);
		float caustica = pow(max(sin(mundo.x * 4.6 + TIME * 0.9
			+ sin(mundo.z * 3.1) * 1.6)
			* sin(mundo.z * 5.3 - TIME * 0.7
			+ sin(mundo.x * 2.7) * 1.6), 0.0), 3.0);
		fundo += vec3(0.10, 0.13, 0.10) * caustica
			* (1.0 - smoothstep(0.35, 1.45, prof_lago));
		base = mix(base, fundo, peso_fundo);
	}
	// Margem fora da água: faixa úmida escura e saturada,
	// seguindo a elipse (antes era círculo deslocado do centro).
	float umido = smoothstep(6.85, 7.45, d_lago)
		* (1.0 - smoothstep(7.9, 9.3, d_lago));
	base = mix(base, base * vec3(0.52, 0.58, 0.50), umido * 0.85);

	ALBEDO = base;
	NORMAL_MAP = texture(detalhe_normal, uv_grande).rgb;
	NORMAL_MAP_DEPTH = 0.45 + verde * 0.35;
	ROUGHNESS = mix(0.96, 0.55, peso_fundo);
	SPECULAR = mix(0.12, 0.35, peso_fundo);
}
