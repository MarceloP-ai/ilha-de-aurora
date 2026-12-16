shader_type sky;
render_mode disable_fog;

// Skybox diorama (produção, 2026-12-16; aprovado pelo Marcelo,
// nuvens em bloco mantidas por cima).
// Abordagem leve para o S24, depois de comparar as opções
// do Godot 4: PanoramaSkyMaterial (textura grande, céu
// estático, não segue dia/noite/chuva), PhysicalSkyMaterial
// (atmosfera realista, pesada e fora do estilo brinquedo) e
// ProceduralSkyMaterial (o atual: na câmara ortográfica
// isométrica o EYEDIR é praticamente constante por pixel,
// por isso o fundo lê como uma cor chapada).
// Escolha: shader_type sky próprio, sem texturas, com o
// gradiente e os astros em espaço de tela (SCREEN_UV) — é
// um fundo de diorama, como um cenário de maquete — e as
// nuvens procedurais só nos pixels de céu. A subpass de
// meia resolução foi testada e descartada na prévia: no
// Compatibility/ortográfico o HALF_RES_COLOR lia preto
// com alfa cheio fora das nuvens.
// Sem TIME de propósito: TIME força a atualização do
// cubemap de radiância a cada quadro; a deriva das nuvens
// entra pelo uniform "tempo" atualizado a ritmo baixo.
// Os uniformes são alimentados pelos fatores que o jogo já
// calcula (day_night.gd: cores do céu, fator noite;
// clima.gd: nuvem, chuva, clarão, estação).

uniform vec3 cor_topo : source_color = vec3(0.25, 0.55, 0.90);
uniform vec3 cor_meio : source_color = vec3(0.45, 0.70, 0.95);
uniform vec3 cor_horizonte : source_color = vec3(0.72, 0.86, 0.97);
uniform vec3 cor_chao : source_color = vec3(0.20, 0.32, 0.42);
uniform vec3 cor_sol : source_color = vec3(1.0, 0.85, 0.55);
uniform vec3 tinta_estacao : source_color = vec3(0.55, 0.85, 0.60);
uniform float tinta_estacao_qtd : hint_range(0.0, 0.35) = 0.16;
uniform float fator_noite : hint_range(0.0, 1.0) = 0.0;
uniform float cobertura_nuvem : hint_range(0.0, 1.0) = 0.15;
uniform float chuva : hint_range(0.0, 1.0) = 0.0;
uniform float clarao : hint_range(0.0, 0.3) = 0.0;
uniform float tempo = 0.0;
// Reconstrução do UV de tela a partir do EYEDIR: medido
// na prévia, o SCREEN_UV do shader de céu na câmara
// ortográfica só cobre o quadrante 0,5..1,0 (o resto
// satura), por isso o fundo lia preto. O EYEDIR vem em
// espaço de vista e o NDC recupera-se com a escala da
// projeção ortográfica (1,92 / tamanho da câmara; no
// jogo o tamanho é fixo, 12,5).
uniform float escala_proj = 0.1536;
uniform float aspeto = 1.7778;
uniform vec2 pos_sol = vec2(0.72, 0.20);
uniform float sol_visivel : hint_range(0.0, 1.0) = 1.0;
uniform vec2 pos_lua = vec2(0.24, 0.16);
uniform float lua_visivel : hint_range(0.0, 1.0) = 0.0;

vec2 uv_tela(vec3 eyedir) {
	// EYEDIR vem em espaço do mundo; projetar na base fixa
	// da câmara isométrica (direita, cima, frente) para
	// recuperar o NDC. Sem isto o gradiente lia em cunha
	// e as nuvens riscavam para o centro do ecrã.
	vec3 direita = vec3(0.7071, 0.0, -0.7071);
	vec3 cima = vec3(-0.4082, 0.8165, -0.4082);
	vec3 frente = vec3(-0.5774, -0.5774, -0.5774);
	float k = escala_proj / max(dot(eyedir, frente), 0.001);
	vec2 ndc = vec2(dot(eyedir, direita) / aspeto,
			dot(eyedir, cima)) * k;
	return vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);
}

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

float fbm(vec2 p) {
	// 3 oitavas bastam para nuvens de brinquedo; mais
	// oitavas só custam preenchimento.
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * ruido(p);
		p = p * 2.13 + vec2(7.7, 3.1);
		amp *= 0.5;
	}
	return v;
}

vec3 gradiente_tela(float y) {
	// y=0 topo do ecrã, y=1 fundo. Horizonte quente por
	// volta de 0,62, onde a maquete costuma assentar.
	vec3 c = mix(cor_topo, cor_meio, smoothstep(0.0, 0.42, y));
	c = mix(c, cor_horizonte, smoothstep(0.38, 0.64, y));
	c = mix(c, cor_chao, smoothstep(0.66, 1.0, y));
	return c;
}

vec4 nuvens(vec2 uv) {
	// Nuvens arredondadas em faixas, a derivar devagar.
	// Cobertura do clima baixa o limiar; a chuva escurece.
	vec2 p = vec2(uv.x * 6.4 + tempo * 0.006,
			uv.y * 3.6 + tempo * 0.0015);
	float n = fbm(p);
	float limiar = mix(0.72, 0.34, cobertura_nuvem);
	float alfa = smoothstep(limiar, limiar + 0.30, n);
	// Sem quantizar o alfa: na prévia os degraus liam
	// como linhas de contorno riscadas no céu.
	// Só na metade superior; some junto ao horizonte.
	alfa *= smoothstep(0.72, 0.42, uv.y);
	alfa *= 0.38 + 0.55 * cobertura_nuvem;
	vec3 clara = mix(vec3(1.0, 0.98, 0.94), cor_horizonte,
			0.55);
	vec3 escura = mix(vec3(0.38, 0.44, 0.56),
			vec3(0.10, 0.13, 0.24), fator_noite);
	vec3 cor = mix(clara, escura,
			clamp(chuva * 0.85 + cobertura_nuvem * 0.25
			+ fator_noite * 0.55, 0.0, 1.0));
	// Barriga da nuvem mais escura, topo apanhando luz.
	cor *= 0.82 + 0.30 * smoothstep(0.0, 0.25, n - limiar);
	return vec4(cor, clamp(alfa, 0.0, 0.96));
}

float estrelas(vec2 uv) {
	// Grade com hash: uma estrela por célula, cintilação
	// suave pelo uniform tempo. Só noite e céu limpo.
	vec2 grade = vec2(72.0, 42.0);
	vec2 celula = floor(uv * grade);
	float h = hash12(celula);
	if (h < 0.82) {
		return 0.0;
	}
	vec2 centro = (celula + 0.5
			+ (vec2(hash12(celula + 7.0),
			hash12(celula + 13.0)) - 0.5) * 0.6) / grade;
	vec2 d = (uv - centro) * vec2(1.78, 1.0);
	float ponto = smoothstep(0.005, 0.0012, length(d));
	float cintila = 0.65 + 0.35 * sin(tempo * 2.0 + h * 40.0);
	return ponto * cintila;
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		// Radiância barata: só o gradiente pela direção,
		// sem nuvens nem astros (o ambiente do jogo já é
		// por cor; isto é só para reflexos).
		float t = clamp(EYEDIR.y * 0.5 + 0.5, 0.0, 1.0);
		COLOR = mix(cor_chao, cor_horizonte,
				smoothstep(0.35, 0.52, t));
		COLOR = mix(COLOR, cor_topo, smoothstep(0.52, 0.95, t));
	} else {
		vec2 uv = uv_tela(EYEDIR);
		vec3 cor = gradiente_tela(uv.y);
		// Tinta da estação: primavera fresca, verão quente,
		// outono âmbar, inverno azul pálido (uniform).
		cor = mix(cor, tinta_estacao,
				tinta_estacao_qtd * (1.0 - fator_noite * 0.7));

		// Estrelas atrás das nuvens.
		float est = estrelas(uv) * fator_noite
				* (1.0 - cobertura_nuvem) * smoothstep(0.65, 0.25, uv.y);
		cor += vec3(0.9, 0.94, 1.0) * est;

		// Sol de brinquedo: disco + halo, posição pelo relógio
		// do jogo (uniform), some atrás das nuvens da chuva.
		vec2 d_sol = (uv - pos_sol) * vec2(1.78, 1.0);
		float dist_sol = length(d_sol);
		float disco_sol = smoothstep(0.045, 0.038, dist_sol);
		float halo_sol = pow(clamp(1.0 - dist_sol * 2.6, 0.0, 1.0),
				2.2) * 0.45;
		float sol = (disco_sol + halo_sol) * sol_visivel
				* (1.0 - cobertura_nuvem * 0.85);
		cor = mix(cor, cor_sol * 1.25, clamp(disco_sol * sol_visivel
				* (1.0 - cobertura_nuvem * 0.85), 0.0, 1.0));
		cor += cor_sol * halo_sol * sol_visivel
				* (1.0 - cobertura_nuvem * 0.85);

		// Lua crescente: disco menos disco deslocado.
		vec2 d_lua = (uv - pos_lua) * vec2(1.78, 1.0);
		float lua = smoothstep(0.034, 0.029, length(d_lua))
				- smoothstep(0.030, 0.025,
				length(d_lua - vec2(0.016, 0.006)));
		lua = clamp(lua, 0.0, 1.0) * lua_visivel
				* (1.0 - cobertura_nuvem * 0.9);
		float halo_lua = pow(clamp(1.0 - length(d_lua) * 3.2,
				0.0, 1.0), 2.0) * 0.20 * lua_visivel
				* (1.0 - cobertura_nuvem * 0.9);
		cor = mix(cor, vec3(0.96, 0.97, 0.90), lua);
		cor += vec3(0.75, 0.82, 1.0) * halo_lua;

		// Nuvens por cima dos astros.
		vec4 nv = nuvens(uv);
		cor = mix(cor, nv.rgb, nv.a);

		// Clarão do raio: brilho breve azul-branco, mais forte
		// no topo e nas nuvens, sem estrobo (o clima já limita
		// a amplitude e o ritmo).
		cor += vec3(0.75, 0.82, 1.0) * clarao
				* (0.55 + 0.45 * (1.0 - uv.y));

		COLOR = cor;
	}

}
