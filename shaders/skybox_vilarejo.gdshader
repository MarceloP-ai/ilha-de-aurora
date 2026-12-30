shader_type sky;
render_mode disable_fog;

// Skybox do vilarejo v3 (PRÉVIA isolada, 2026-12-29 — não
// está na base). Itens 1–3 sobre a v2 (≈8,9/10):
// - Presença nas bordas da câmara de jogo: colinas e
//   nuvens descem só junto às laterais/cantos, sem entrar
//   no centro nem competir com a vila.
// - Sol toy com disco legível de dia, núcleo claro, anel
//   quente, halo contido e 8 raios curtos estilizados na
//   mesma posição coerente com a luz da cena.
// - Nuvens com barriga sombreada consistente (topo claro,
//   underside azul/rosada/noite) e deriva lenta numa única
//   direção horizontal nas três camadas, sem deriva vertical.
// Base herdada da v2:
// - Nuvens toy com leitura real de dia: massas maiores,
//   alfa e contraste de barriga maiores, crista iluminada
//   pelo lado do sol; continuam só na faixa superior e
//   nas bordas, sem cobrir a vila em gameplay.
// - Colinas distantes de maquete nos cantos superiores
//   (silhueta suave fundida na névoa): profundidade atrás
//   da vila na panorâmica e ganho nas bordas em gameplay,
//   onde a v1 era gradiente chapado.
// - Cantos inferiores assentados: sombra suave elíptica
//   sob a maquete + mar de nuvens baixo e contido, em vez
//   do gradiente pálido que fazia a base flutuar no vazio.
// - Sol/lua coerentes com a luz da cena: sol à esquerda
//   (yaw -38° do DirectionalLight; sombras caem para a
//   direita), descendo e aquecendo ao entardecer; lua à
//   direita à noite (yaw +35°). Posições vêm dos uniformes
//   pos_sol/pos_lua, calculados do relógio na receita de
//   integração — nunca atrás da catedral nos horários de
//   captura porque o arco fica nas bordas superiores.
// - Transição sem salto: estrelas só com noite fechada
//   (smoothstep sobre fator_noite; na v1 já liam às 18h),
//   lua entra por fade, cobertura de nuvens contínua.
// - Estrelas menores, menos densas e com brilho variado.
// - Uniforme "nublado" (0 = céu limpo): dessatura e
//   escurece gradiente/nuvens e vela sol/lua/estrelas.
//   O vilarejo NÃO tem sistema de clima hoje (chuva é da
//   ilha arquivada, day_night.gd); isto só deixa o shader
//   pronto para um fator de cobertura futuro, sem inventar
//   sistema nenhum. Chuva em si não entra no skybox.
//
// Otimizações (Mobile):
// - Sem divisão por pixel: inv_resolucao/aspeto são
//   uniformes calculados na CPU ao redimensionar.
// - Saídas antecipadas por faixa: nuvens/colinas só
//   calculam acima de y=0,60; mar de nuvens só abaixo de
//   y=0,62; estrelas só com fator_noite > 0,02.
// - fbm de 2 oitavas nas duas camadas (v1: frente 3+2
//   amostras de ruído para luz; v2: 2+1), hash mais curto,
//   sem exp()/pow() no caminho quente (aproximações
//   racionais/quadráticas).
// - Sem TIME (deriva pelo uniforme tempo a 2 Hz) e passe
//   de cubemap só gradiente, como na v1: radiância 64
//   incremental, ambiente por cor.
//
// UV de tela exato via FRAGCOORD*inv_resolucao, como na v1
// (confirmar no renderer Mobile do S24).

uniform vec3 cor_topo : source_color = vec3(0.30, 0.55, 0.85);
uniform vec3 cor_meio : source_color = vec3(0.52, 0.70, 0.90);
uniform vec3 cor_horizonte : source_color = vec3(0.78, 0.88, 0.94);
uniform vec3 cor_chao : source_color = vec3(0.24, 0.34, 0.26);
uniform vec3 cor_nevoa : source_color = vec3(0.72, 0.84, 0.92);
uniform vec3 cor_sol : source_color = vec3(1.0, 0.85, 0.55);
uniform float fator_noite : hint_range(0.0, 1.0) = 0.0;
uniform float fator_quente : hint_range(0.0, 1.0) = 0.0;
uniform float cobertura_nuvem : hint_range(0.0, 1.0) = 0.32;
uniform float nublado : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
uniform vec2 inv_resolucao = vec2(0.00078125, 0.00138889);
uniform float aspeto = 1.7778;
uniform vec2 pos_sol = vec2(0.20, 0.13);
uniform float sol_visivel : hint_range(0.0, 1.0) = 1.0;
uniform vec2 pos_lua = vec2(0.82, 0.11);
uniform float lua_visivel : hint_range(0.0, 1.0) = 0.0;


float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 2 oitavas chegam para massas toy; a v1 usava 3 na frente.
float fbm2(vec2 p) {
	return 0.62 * ruido(p)
			+ 0.38 * ruido(p * 2.13 + vec2(7.7, 3.1));
}

vec3 gradiente_tela(vec2 uv) {
	vec3 c = mix(cor_topo, cor_meio, smoothstep(0.0, 0.42, uv.y));
	c = mix(c, cor_horizonte, smoothstep(0.38, 0.64, uv.y));
	// Faixa quente centrada no sol, sem exp(): sino
	// quadrático contido (1-d²)².
	vec2 d = vec2((uv.x - pos_sol.x) * 1.6, (uv.y - 0.58) * 3.0);
	float faixa = clamp(1.0 - dot(d, d), 0.0, 1.0);
	c = mix(c, vec3(0.99, 0.55, 0.30),
			faixa * faixa * fator_quente * 0.60);
	// Horizonte funde na névoa; em baixo, chão da maquete
	// um pouco mais fundo que na v1 (cantos assentados).
	c = mix(c, cor_nevoa, smoothstep(0.56, 0.78, uv.y) * 0.60);
	c = mix(c, cor_chao, smoothstep(0.76, 1.0, uv.y) * 0.92);
	// Nublado: cinza-azulado dessaturado, sem sistema novo.
	float cinza = dot(c, vec3(0.3333));
	c = mix(c, vec3(cinza) * vec3(0.92, 0.97, 1.05),
			nublado * 0.55);
	return c;
}

vec3 colinas(vec2 uv, vec3 cor) {
	// Silhueta de colinas distantes só nos cantos
	// superiores: duas cristas suaves fundidas na névoa.
	// No centro some (atrás da catedral não compete) e em
	// gameplay só aparece nas bordas do quadro.
	float lado = smoothstep(0.24, 0.62, abs(uv.x - 0.5) * 2.0);
	if (lado <= 0.001 || uv.y > 0.60) {
		return cor;
	}
	// v3: junto às laterais a crista desce (y maior), para
	// a colina participar das bordas do gameplay; no centro
	// continua alta/escondida atrás da vila.
	float crista = 0.24 + lado * 0.13
			+ 0.055 * sin(uv.x * 9.0 + 1.7)
			+ 0.035 * sin(uv.x * 23.0);
	float dentro = smoothstep(crista - 0.012, crista + 0.012, uv.y)
			* smoothstep(0.60, 0.46, uv.y) * lado;
	vec3 tom = mix(cor_nevoa, cor_chao, 0.42);
	tom = mix(tom, vec3(0.98, 0.62, 0.42), fator_quente * 0.35);
	tom = mix(tom, vec3(0.05, 0.09, 0.17), fator_noite * 0.85);
	return mix(cor, tom, dentro * 0.82);
}

vec4 nuvens_fundo(vec2 uv) {
	// Deriva única: amostragem avança em +x nas 3 camadas
	// (massas deslizam para a esquerda), sem movimento em y.
	vec2 p = vec2(uv.x * 2.3 + tempo * 0.0022, uv.y * 1.55);
	float n = fbm2(p);
	float borda = smoothstep(0.56, 0.98, abs(uv.x - 0.5) * 2.0);
	float limiar = mix(0.54, 0.30, cobertura_nuvem) - borda * 0.05;
	float alfa = smoothstep(limiar, limiar + 0.30, n);
	alfa *= smoothstep(mix(0.58, 0.72, borda),
			mix(0.30, 0.42, borda), uv.y);
	alfa *= 0.55 + 0.40 * cobertura_nuvem + 0.25 * nublado;
	// Janela suave para o sol toy não sumir sob a massa.
	float dist_sol = length((uv - pos_sol) * vec2(aspeto, 1.0));
	alfa *= mix(1.0, mix(0.38, 1.0,
			smoothstep(0.05, 0.13, dist_sol)), sol_visivel);
	vec3 cor = mix(vec3(1.0, 0.98, 0.94),
			vec3(0.62, 0.72, 0.88),
			clamp(uv.y * 1.35 - 0.08, 0.0, 1.0) * 0.55);
	cor = mix(cor_horizonte, cor, 0.72);
	cor = mix(cor, vec3(1.0, 0.72, 0.54), fator_quente * 0.45);
	cor = mix(cor, vec3(0.13, 0.17, 0.30), fator_noite * 0.85);
	cor = mix(cor, vec3(0.55, 0.60, 0.68), nublado * 0.6);
	return vec4(cor, clamp(alfa, 0.0, 0.72));
}

vec4 nuvens_frente(vec2 uv) {
	// Massas toy maiores e com leitura: deformação de
	// domínio leve, barriga mais escura, crista quente do
	// lado do sol (luz falsa por amostragem deslocada).
	vec2 p = vec2(uv.x * 3.0 + tempo * 0.0048, uv.y * 2.2);
	vec2 deform = vec2(ruido(p * 1.6 + 3.1),
			ruido(p * 1.6 + 7.7)) - 0.5;
	vec2 q = p + deform * 0.75;
	float n = fbm2(q);
	float borda = smoothstep(0.56, 0.98, abs(uv.x - 0.5) * 2.0);
	float limiar = mix(0.53, 0.32, cobertura_nuvem) - borda * 0.06;
	float d = smoothstep(limiar, limiar + 0.20, n);
	// Só nas laterais a camada desce até ~0,68 do quadro.
	d *= smoothstep(mix(0.54, 0.68, borda),
			mix(0.32, 0.44, borda), uv.y);
	float alfa = d * (0.72 + 0.28 * cobertura_nuvem);
	float dist_sol = length((uv - pos_sol) * vec2(aspeto, 1.0));
	alfa *= mix(1.0, mix(0.22, 1.0,
			smoothstep(0.05, 0.14, dist_sol)), sol_visivel);
	float n_cima = ruido(q + vec2(-0.08, -0.38));
	float luz = clamp(0.50 + (n - n_cima) * 2.6, 0.0, 1.0);
	vec3 topo = mix(vec3(1.0, 0.99, 0.96), cor_horizonte, 0.15);
	topo = mix(topo, vec3(1.0, 0.70, 0.50), fator_quente * 0.55);
	topo = mix(topo, vec3(0.34, 0.40, 0.56), fator_noite * 0.88);
	vec3 barriga = mix(vec3(0.34, 0.46, 0.72), cor_horizonte, 0.08);
	barriga = mix(barriga, vec3(0.50, 0.38, 0.52),
			fator_quente * 0.50);
	barriga = mix(barriga, vec3(0.08, 0.11, 0.22),
			fator_noite * 0.90);
	// Barriga consistente: underside (luz baixa e borda da
	// massa) sempre no tom sombreado; crista ganha calor.
	float barriga_f = clamp((1.0 - luz) * 0.86
			+ (1.0 - d) * 0.20, 0.0, 1.0);
	vec3 cor = mix(topo, barriga, barriga_f);
	cor += vec3(1.0, 0.82, 0.58) * smoothstep(0.74, 1.0, luz)
			* d * (0.10 + fator_quente * 0.12)
			* (1.0 - fator_noite) * (1.0 - nublado);
	cor = mix(cor, vec3(0.48, 0.53, 0.62), nublado * 0.65);
	cor *= 0.84 + 0.24 * d;
	return vec4(cor, clamp(alfa, 0.0, 0.96));
}

vec3 mar_nuvens(vec2 uv, vec3 cor) {
	// Assentamento inferior: sombra elíptica suave sob a
	// maquete + mar de nuvens baixo nos cantos. Só faixa
	// inferior; em gameplay é o triângulo da borda sul.
	if (uv.y < 0.62) {
		return cor;
	}
	vec2 e = vec2((uv.x - 0.5) * 1.55, (uv.y - 0.86) * 3.4);
	float sombra = clamp(1.0 - dot(e, e), 0.0, 1.0);
	cor *= 1.0 - sombra * sombra * 0.30 * (1.0 - fator_noite * 0.6);
	vec2 p = vec2(uv.x * 3.4 + tempo * 0.0032, uv.y * 3.2);
	float n = fbm2(p);
	float borda = smoothstep(0.48, 0.98, abs(uv.x - 0.5) * 2.0);
	float alfa = smoothstep(0.58 - borda * 0.10, 0.82, n)
			* smoothstep(mix(0.68, 0.60, borda), 0.92, uv.y)
			* mix(0.50, 0.72, borda);
	vec3 tom = mix(vec3(0.66, 0.76, 0.90),
			vec3(1.0, 0.98, 0.94),
			smoothstep(0.62, 0.96, uv.y) * 0.55);
	tom = mix(cor_horizonte, tom, 0.68);
	tom = mix(tom, vec3(1.0, 0.70, 0.52), fator_quente * 0.4);
	tom = mix(tom, vec3(0.10, 0.14, 0.26), fator_noite * 0.88);
	tom = mix(tom, vec3(0.52, 0.57, 0.65), nublado * 0.6);
	return mix(cor, tom, alfa);
}

float estrelas(vec2 uv) {
	// Menores e menos densas que na v1; brilho variado.
	vec2 grade = vec2(90.0, 52.0);
	vec2 celula = floor(uv * grade);
	float h = hash12(celula);
	if (h < 0.86) {
		return 0.0;
	}
	vec2 centro = (celula + 0.5
			+ (vec2(hash12(celula + 7.0),
			hash12(celula + 13.0)) - 0.5) * 0.6) / grade;
	vec2 d = (uv - centro) * vec2(aspeto, 1.0);
	float raio = h > 0.975 ? 0.0042 : 0.0026;
	float ponto = smoothstep(raio, raio * 0.2, length(d));
	float cintila = 0.78 + 0.22 * sin(tempo * 1.4 + h * 40.0);
	return ponto * cintila * (0.35 + 0.65 * h);
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		float t = clamp(EYEDIR.y * 0.5 + 0.5, 0.0, 1.0);
		COLOR = mix(cor_chao, cor_nevoa, smoothstep(0.32, 0.52, t));
		COLOR = mix(COLOR, cor_topo, smoothstep(0.52, 0.95, t));
	} else {
		vec2 uv = FRAGCOORD.xy * inv_resolucao;
		vec3 cor = gradiente_tela(uv);
		cor = colinas(uv, cor);

		// Estrelas só com noite fechada: sem salto nem
		// leitura às 18h; nublado/chuva velam.
		if (fator_noite > 0.02 && uv.y < 0.62) {
			float noite_fechada = smoothstep(0.35, 1.0, fator_noite);
			float est = estrelas(uv) * noite_fechada
					* (1.0 - cobertura_nuvem * 0.8)
					* (1.0 - nublado * 0.9)
					* smoothstep(0.62, 0.24, uv.y);
			cor += vec3(0.90, 0.94, 1.0) * est * 0.85;
		}

		float borda_quadro = smoothstep(0.56, 0.98,
				abs(uv.x - 0.5) * 2.0);
		if (uv.y < 0.60 || (uv.y < 0.72 && borda_quadro > 0.03)) {
			vec4 nf = nuvens_fundo(uv);
			cor = mix(cor, nf.rgb, nf.a);
		}
		// Astros entre as camadas: fundo não apaga o disco;
		// a frente ainda vela parcialmente (ceu no nublado).
		float veu = (1.0 - cobertura_nuvem * 0.45)
				* (1.0 - nublado * 0.85);
		// Sol toy v3: disco legível de dia, núcleo claro,
		// anel quente, halo contido e 8 raios curtos. atan
		// só perto do sol; resto continua sem pow/exp.
		if (sol_visivel > 0.003) {
			vec2 d_sol = (uv - pos_sol) * vec2(aspeto, 1.0);
			float dist_sol = length(d_sol);
			float halo = clamp(1.0 - dist_sol * 2.7, 0.0, 1.0);
			halo *= halo * (0.42 + 0.36 * fator_quente);
			cor += cor_sol * halo * sol_visivel * veu;
			if (dist_sol < 0.140) {
				float ang = atan(d_sol.y, d_sol.x)
						+ tempo * 0.012;
				float raio_ang = smoothstep(0.82, 0.985,
						abs(sin(ang * 4.0)));
				float raio_rad = smoothstep(0.040, 0.052, dist_sol)
						* smoothstep(0.134, 0.078, dist_sol);
				float raios = raio_ang * raio_rad
						* (0.44 + 0.30 * fator_quente);
				cor = mix(cor, cor_sol * 1.18,
						clamp(raios * sol_visivel * veu, 0.0, 1.0));
			}
			float disco = smoothstep(0.046, 0.041, dist_sol);
			float nucleo = smoothstep(0.030, 0.012, dist_sol);
			float anel = smoothstep(0.046, 0.043, dist_sol)
					- smoothstep(0.040, 0.037, dist_sol);
			vec3 tom_sol = mix(cor_sol * 1.30,
					vec3(1.0, 0.96, 0.78), nucleo * 0.82);
			tom_sol = mix(tom_sol, vec3(0.98, 0.52, 0.20),
					clamp(anel, 0.0, 1.0) * 0.72);
			cor = mix(cor, tom_sol,
					clamp(disco * sol_visivel * veu, 0.0, 1.0));
		}
		// Lua crescente com fade de entrada (lua_visivel).
		if (lua_visivel > 0.003) {
			vec2 d_lua = (uv - pos_lua) * vec2(aspeto, 1.0);
			float lua = smoothstep(0.032, 0.027, length(d_lua))
					- smoothstep(0.028, 0.023,
					length(d_lua - vec2(0.015, 0.006)));
			lua = clamp(lua, 0.0, 1.0) * lua_visivel * veu;
			float halo = clamp(1.0 - length(d_lua) * 3.2, 0.0, 1.0);
			cor = mix(cor, vec3(0.96, 0.97, 0.90), lua);
			cor += vec3(0.75, 0.82, 1.0) * halo * halo
					* 0.20 * lua_visivel * veu;
		}

		if (uv.y < 0.60 || (uv.y < 0.72 && borda_quadro > 0.03)) {
			vec4 nv = nuvens_frente(uv);
			cor = mix(cor, nv.rgb, nv.a);
		}
		cor = mar_nuvens(uv, cor);
		COLOR = cor;
	}
}
