shader_type canvas_item;

// PRE-VIA gotas de chuva a bater na tela (2026-12-17).
// Overlay de ecra inteiro (1 draw call) sobre o mundo e
// ABAIXO do HUD (CanvasLayer layer 0 < layer 1 do HUD):
// gotas translucidas nascem, ficam como bolha e escorrem
// devagar, com refracao leve da imagem por tras. Vies para
// as bordas: no centro (Nino) quase nada; faixa do topo
// (objetivo/barra), joystick e botoes do arco protegidos
// por mascara. Sem blur de tela inteira.
// intensidade: 0 limpo .. 1 tempestade (vem do clima.gd).
// tempo: acumulado no CPU (gotas_tela.gd) para a auditoria
// poder congelar/avancar quadros deterministicamente.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
uniform float tempo = 0.0;
uniform float inclinacao : hint_range(-0.35, 0.35) = 0.0; // vento

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Mascara de protecao: 0 = zona limpa, 1 = gotas livres.
// Coordenadas UV (y para baixo), ecra 1280x720 de referencia
// mas tudo proporcional.
float mascara_zonas(vec2 uv) {
	// Faixa do topo: barra superior + objetivo + estacao.
	float m = smoothstep(0.13, 0.23, uv.y);
	vec2 q = uv * vec2(1.78, 1.0);
	// Joystick (canto inferior esquerdo).
	m *= smoothstep(0.15, 0.27, distance(q, vec2(0.09, 0.85) * vec2(1.78, 1.0)));
	// Arco de botoes (inferior direito): tres circulos.
	m *= smoothstep(0.11, 0.20, distance(q, vec2(0.945, 0.65) * vec2(1.78, 1.0)));
	m *= smoothstep(0.12, 0.21, distance(q, vec2(0.90, 0.78) * vec2(1.78, 1.0)));
	m *= smoothstep(0.11, 0.20, distance(q, vec2(0.945, 0.91) * vec2(1.78, 1.0)));
	// Botoes redondos do topo direito (config/mochila).
	m *= smoothstep(0.09, 0.17, distance(q, vec2(0.90, 0.13) * vec2(1.78, 1.0)));
	m *= smoothstep(0.09, 0.17, distance(q, vec2(0.96, 0.13) * vec2(1.78, 1.0)));
	return m;
}

// Vies para as bordas: centro discreto, bordas vivas.
float vies_bordas(vec2 uv) {
	float d = min(min(uv.x, 1.0 - uv.x) * 1.78, min(uv.y, 1.0 - uv.y));
	return mix(1.0, 0.10, smoothstep(0.02, 0.42, d));
}

// Uma camada de gotas que escorrem. Devolve vec3:
// x = alfa da gota/rastro, yz = normal aproximada (refracao)
// e brilho especular guardado a parte via inout.
vec3 camada_gotas(vec2 p, float escala, float densidade,
		float velocidade, inout float brilho) {
	vec2 g = p * escala;
	vec2 id = floor(g);
	float alfa = 0.0;
	vec2 normal = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 nid = id + vec2(float(i), float(j));
			float h = hash12(nid);
			if (h > densidade) {
				continue;
			}
			float h2 = fract(h * 13.73);
			float h3 = fract(h * 27.31);
			// Ciclo de vida: nasce (splat), bolha parada,
			// escorre com aceleracao suave, some no fim.
			float fase = fract(tempo * velocidade * (0.55 + h2 * 0.7) + h * 7.0);
			float nasce = smoothstep(0.0, 0.10, fase);
			float escorre = smoothstep(0.45, 1.0, fase);
			escorre *= escorre;
			float some = 1.0 - smoothstep(0.92, 1.0, fase);
			float raio = mix(0.15, 0.29, h3) * nasce;
			vec2 centro = nid + vec2(0.22 + 0.56 * h2, 0.18 + 0.30 * h3);
			centro.y += escorre * 1.35;
			centro.x += sin(fase * 22.0 + h * 40.0) * 0.018 * escorre
					+ inclinacao * escorre * 0.55;
			vec2 d = g - centro;
			// Bolha alongada ao escorrer (gota, nao circulo).
			d.y /= 1.0 + escorre * 0.55;
			float dist = length(d);
			float bolha = smoothstep(raio, raio * 0.45, dist) * some;
			// Rastro fino acima da gota enquanto escorre.
			float rastro = 0.0;
			if (escorre > 0.02) {
				vec2 a = centro - vec2(inclinacao * 0.55, 1.35) * escorre * 0.85;
				vec2 pa = g - a;
				vec2 ba = centro - a;
				float t = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
				float dr = length(pa - ba * t);
				rastro = smoothstep(raio * 0.42, 0.0, dr) * t * 0.35 * some;
			}
			float a = max(bolha, rastro);
			if (a > alfa) {
				alfa = a;
				normal = (dist > 0.0001) ? d / max(dist, raio) : vec2(0.0);
				// Brilho especular no ombro superior esquerdo.
				vec2 ombro = centro + vec2(-raio * 0.38, -raio * 0.45);
				brilho = smoothstep(raio * 0.55, 0.0, length(g - ombro)) * some;
			}
		}
	}
	return vec3(alfa, normal);
}

void fragment() {
	vec2 uv = UV;
	float mascara = mascara_zonas(uv) * vies_bordas(uv);
	float forca = smoothstep(0.02, 0.30, intensidade);
	vec3 fundo = texture(screen_texture, SCREEN_UV).rgb;
	if (forca > 0.001 && mascara > 0.001) {
	float aspecto = 1.78;
	vec2 p = (uv * 2.0 - 1.0) * vec2(aspecto, 1.0);
	// Densidade: garoa poucas, tempestade muitas.
	float densidade = mix(0.10, 0.88, pow(intensidade, 0.75));
	float brilho = 0.0;
	vec3 g1 = camada_gotas(p, 7.0, densidade, 0.16, brilho);
	float brilho2 = 0.0;
	vec3 g2 = camada_gotas(p + vec2(3.7, 1.3), 11.0,
			densidade * 0.55, 0.11, brilho2);
	float alfa = max(g1.x, g2.x * 0.75);
	vec2 normal = (g1.x >= g2.x * 0.75) ? g1.yz : g2.yz;
	brilho = max(brilho, brilho2 * 0.7);
	// Micro-bolhas estaticas (condensacao leve), so nas bordas.
	vec2 mg = p * 42.0;
	vec2 mid = floor(mg);
	float mh = hash12(mid + 91.7);
	float micro = 0.0;
	if (mh < densidade * 0.8) {
		vec2 mc = mid + vec2(0.3 + 0.4 * fract(mh * 9.1),
				0.3 + 0.4 * fract(mh * 17.3));
		micro = smoothstep(0.16, 0.02, length(mg - mc)) * 0.07;
	}
	alfa = clamp(alfa + micro, 0.0, 1.0) * mascara * forca;
	// Refracao: desloca a imagem dentro da gota (lente).
	vec2 refr = normal * 0.010 * alfa;
	vec3 imagem = texture(screen_texture, SCREEN_UV + refr).rgb;
	// Veu frio translucido + brilho; nunca tapa a cena.
	vec3 cor = mix(fundo, imagem * 0.93 + vec3(0.035, 0.050, 0.075),
			alfa * 0.78);
	cor += vec3(0.85, 0.92, 1.0) * brilho * alfa * 0.30;
	COLOR = vec4(cor, 1.0);
	} else {
		COLOR = vec4(fundo, 1.0);
	}
}
