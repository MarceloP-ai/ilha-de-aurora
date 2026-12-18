shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

// Nova Cabana (previa 2026-12-18): melhor combinacao de
// texturas sem binario novo, sobre o atlas 3x3 existente.
// - Direcionais (tabuas, palha, pano, porta): UV por peca
//   no atlas, para nao destruir veio/fiapo/desenho.
// - Sem direcao (pedra dos pes, musgo, fundo das frestas):
//   triplanar local continuo em metros, como nas rochas,
//   confinado a janela segura da celula (sem sangramento).
// - UV2.x = regiao do atlas; UV2.y = modo (0 UV, 1 triplanar).
// - AO analitico por vertice em COLOR.a (base, face de
//   baixo e interior), sem textura nova.
// - Ruido procedural barato quebra a repeticao das faixas;
//   normal derivada do ruido e rugosidade por destino dao
//   relevo de perto e somem com a pegada do pixel (fwidth),
//   para nao cintilar na camara do jogo.
// - Fade dos abrigos pelo uniform "alfa" (main.gd ja sabe
//   ler ShaderMaterial, como a casca da caverna).
uniform sampler2D atlas : filter_linear_mipmap_anisotropic,
	repeat_disable;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
uniform vec3 tinta = vec3(1.0);

varying float regiao;
varying float modo;
varying float ao_vertice;
varying vec3 pos_local;
varying vec3 normal_local;

void vertex() {
	regiao = UV2.x;
	modo = UV2.y;
	ao_vertice = COLOR.a;
	pos_local = VERTEX;
	normal_local = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// Janela segura dentro da celula por destino triplanar:
// pedra recorte central (pedras cortadas nas bordas nao
// casam), musgo quase inteiro (dessaturado no atlas),
// fundo escuro inteiro.
vec2 janela_triplanar(float r, vec2 t) {
	vec2 f = fract(t);
	if (r > 3.5 && r < 4.5) {
		return vec2(0.16) + f * vec2(0.68);
	}
	if (r > 6.5 && r < 7.5) {
		return vec2(0.05) + f * vec2(0.90);
	}
	return vec2(0.02) + f * vec2(0.96);
}

vec3 amostra_celula(float r, vec2 local) {
	// Atlas do ZIP: grelha 4x3, conteudo 512, margem 32.
	vec2 celula = vec2(mod(r, 4.0), floor(r / 4.0));
	return texture(atlas, (celula * 576.0 + vec2(32.0)
		+ local * 512.0) / vec2(2304.0, 1728.0)).rgb;
}

vec3 triplanar(float r, vec3 p, vec3 n, float esc) {
	vec3 pesos = pow(abs(n), vec3(5.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	return amostra_celula(r, janela_triplanar(r, p.zy * esc)) * pesos.x
		+ amostra_celula(r, janela_triplanar(r, p.xz * esc)) * pesos.y
		+ amostra_celula(r, janela_triplanar(r, p.xy * esc)) * pesos.z;
}

void fragment() {
	float r = floor(regiao + 0.5);
	vec3 tex;
	if (modo > 0.5) {
		// Escala em metros por destino: pedra ~1,33 m por
		// amostra, musgo ~0,9 m, fundo ~1,8 m.
		float esc = r > 3.5 && r < 4.5 ? 0.75
			: (r > 6.5 && r < 7.5 ? 1.10 : 0.55);
		tex = triplanar(r, pos_local, normalize(normal_local), esc);
		// Manchas grandes continuas: a pedra/musgo nao
		// reinicia a cada peca.
		float mancha = ruido(pos_local.xz * 0.85
			+ pos_local.yy * 0.45 + r * 1.7);
		tex *= 0.90 + mancha * 0.20;
	} else {
		tex = texture(atlas, UV).rgb;
		// Variacao procedural subtil sobre o desenho
		// direcional: quebra as 6 faixas repetidas das
		// tabuas sem amostrar outra textura.
		float variacao = ruido(pos_local.xz * 1.55
			+ pos_local.yy * 1.05 + r * 2.3);
		float grao = ruido(pos_local.xy * 7.0
			+ pos_local.zz * 5.0 + r * 4.1);
		tex *= 0.95 + variacao * 0.08 + grao * 0.02;
	}
	// Palha/pano das amostras sao claros; baixar para nao
	// estourar ao sol face as tabuas.
	if (r > 1.5 && r < 2.5) {
		tex *= vec3(0.93, 0.89, 0.80);
	} else if (r > 5.5 && r < 6.5) {
		tex *= vec3(0.92, 0.90, 0.86);
	}
	// Detalhe so de perto: com a pegada do pixel grande
	// (camara do jogo/afastado) o relevo some em vez de
	// cintilar; os mipmaps tratam do resto.
	float pegada = length(fwidth(UV)) * 2304.0;
	float detalhe = clamp(1.70 - pegada * 0.50, 0.0, 1.0);
	if (detalhe > 0.01) {
		float forca = r > 1.5 && r < 2.5 ? 0.30
			: (r > 5.5 && r < 6.5 ? 0.10
			: (r > 8.5 && r < 9.5 ? 0.25 : 0.20));
		vec2 base = pos_local.xy * 6.0 + pos_local.zz * 4.0
			+ r * 3.7;
		float e = 0.22;
		float dx = ruido(base + vec2(e, 0.0)) - ruido(base - vec2(e, 0.0));
		float dy = ruido(base + vec2(0.0, e)) - ruido(base - vec2(0.0, e));
		// NORMAL_MAP espera RGB 0..1 (o motor faz *2-1);
		// passar -1..1 virava a normal de lado e o
		// telhado lia preto de perto (captura apanhou).
		NORMAL_MAP = normalize(vec3(dx, dy, 1.0)
			* vec3(forca * detalhe, forca * detalhe, 1.0))
			* 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 1.0;
	}
	ALBEDO = tex * COLOR.rgb * tinta * ao_vertice;
	ALPHA = alfa;
	ROUGHNESS = r > 1.5 && r < 2.5 ? 0.98
		: (r > 5.5 && r < 6.5 ? 0.97
		: (r > 3.5 && r < 4.5 ? 0.96
		: (r > 8.5 && r < 9.5 ? 0.95 : 0.92)));
	SPECULAR = 0.18;
}
