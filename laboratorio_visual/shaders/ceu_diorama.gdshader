shader_type sky;

// Céu de diorama — SkyBox personalizado (laboratório, 2026-12-13).
//
// Descoberta central da prévia: com câmara ORTOGRÁFICA a 45°, a
// direção de vista (EYEDIR) é a MESMA em todos os píxeis e aponta
// para baixo — qualquer SkyBox clássico (Procedural, Physical,
// Panorama) lê como uma cor chapada em volta da maquete, sem
// gradiente, sem sol, sem nuvens. Foi o que as primeiras capturas
// mostraram nas três opções.
//
// A saída é desenhar o fundo em espaço de ECRÃ (SCREEN_UV), como
// um cenário de diorama: gradiente topo→horizonte→base, brilho do
// sol a atravessar o topo do quadro ao longo do dia, nuvens
// estilizadas a derivar, mar de nuvens em baixo da base e
// estrelas à noite. No passo do cubemap de radiância
// (AT_CUBEMAP_PASS) usa-se o gradiente clássico por EYEDIR, para
// a luz refletida continuar coerente.
//
// As cores vêm dos mesmos keyframes do ciclo dia/noite
// (scripts/day_night.gd) via uniformes. Sem texturas.

uniform vec4 cor_topo : source_color = vec4(0.25, 0.55, 0.90, 1.0);
uniform vec4 cor_horizonte : source_color = vec4(0.72, 0.86, 0.97, 1.0);
uniform vec4 cor_chao : source_color = vec4(0.35, 0.50, 0.65, 1.0);
uniform vec4 cor_nuvem : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 cor_sol : source_color = vec4(1.0, 0.90, 0.75, 1.0);
uniform vec2 pos_sol = vec2(0.5, 0.16); // em SCREEN_UV
uniform float forca_sol : hint_range(0.0, 1.5) = 1.0;
uniform float fator_noite : hint_range(0.0, 1.0) = 0.0;
uniform float forca_nuvens : hint_range(0.0, 1.0) = 0.75;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * ruido(p);
		p = p * 2.13 + vec2(17.3, 9.1);
		amp *= 0.5;
	}
	return v;
}

void sky() {
	if (AT_CUBEMAP_PASS) {
		// Radiância: gradiente clássico por direção.
		float h = EYEDIR.y;
		vec3 col = mix(cor_horizonte.rgb, cor_topo.rgb,
				pow(clamp(h, 0.0, 1.0), 0.55));
		col = mix(col, cor_chao.rgb, pow(clamp(-h, 0.0, 1.0), 0.6));
		COLOR = col;
	} else {

	vec2 uv = SCREEN_UV; // (0,0) canto superior esquerdo
	float altura = 1.0 - uv.y; // 1 no topo do quadro, 0 em baixo

	// Gradiente de cenário: base macia → horizonte → topo.
	vec3 col = mix(cor_chao.rgb, cor_horizonte.rgb,
			smoothstep(0.0, 0.55, altura));
	col = mix(col, cor_topo.rgb, smoothstep(0.42, 0.95, altura));

	// Brilho do sol (ou da lua, fraco e pálido) no topo do quadro.
	vec2 d = (uv - pos_sol) * vec2(1.78, 1.0);
	float dist = length(d);
	col += cor_sol.rgb * forca_sol
			* (exp(-dist * dist * 14.0) * 0.85
			+ smoothstep(0.045, 0.035, dist) * 0.8);

	// Nuvens estilizadas a derivar na metade superior.
	float n = fbm(vec2(uv.x * 2.2 + TIME * 0.012, uv.y * 1.5));
	float banda = smoothstep(0.45, 0.70, altura)
			* (1.0 - smoothstep(0.92, 1.0, altura));
	float cobertura = smoothstep(0.47, 0.72, n) * banda
			* forca_nuvens;
	vec3 nuvem = cor_nuvem.rgb
			+ cor_sol.rgb * exp(-dist * dist * 8.0) * 0.30;
	col = mix(col, nuvem, cobertura * 0.90);

	// Mar de nuvens em baixo: a maquete lê como flutuante.
	float n2 = fbm(vec2(uv.x * 1.8 + TIME * 0.007, uv.y * 2.4));
	float mar = smoothstep(0.36, 0.68, n2)
			* (1.0 - smoothstep(0.10, 0.38, altura))
			* forca_nuvens;
	col = mix(col, cor_nuvem.rgb, mar * 0.60);

	// Estrelas à noite, na metade superior do quadro.
	if (fator_noite > 0.02) {
		vec2 celula = floor(uv * vec2(220.0, 130.0));
		float estrela = hash21(celula);
		float brilho = step(0.992, estrela)
				* (0.55 + 0.45 * sin(TIME * 2.0 + estrela * 80.0));
		col += vec3(0.9, 0.93, 1.0) * brilho * fator_noite
				* smoothstep(0.45, 0.85, altura);
	}

	COLOR = col;
	}
}
