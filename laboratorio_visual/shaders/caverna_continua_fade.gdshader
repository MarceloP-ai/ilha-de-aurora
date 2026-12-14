shader_type spatial;
// Abrigo em caverna (laboratorio): paredes LISAS, uma
// peca so por parte, com a textura das amostras aplicada
// por cima, CONTINUA e TRIPLANAR em espaco local: as
// tres projecoes misturam-se pelo peso da normal, sem
// costura nem repeticao por pedra/bloco (observacoes do
// Marcelo, 2026-12-14: primeiro cada pedra lia
// texturizada individualmente; depois, mesmo com a
// textura continua, os blocos liam desconexos -- a
// solucao e a parede lisa de uma peca so). O musgo
// mistura por ruido continuo (mais no topo e junto ao
// chao) e a variacao de tom tambem e continua.
// Destinos escritos na folha 389627_9_1ya5.png:
// UV2.x = regiao do atlas 3x2, UV2.y = modo:
//   regiao 0 teto/cobertura + paredes/fundo (rocha
//     azul-cinza), 1 chao/piso (pedra rustica clara),
//     2 borda do teto + pedras de borda (rocha com
//     musgo), 3 arco/postes (madeira rustica),
//     4 parede interna/sombra, 5 ponta da madeira
//   modo 0 pedra continua, 1 piso, 2/3 madeira/ponta,
//     4 relva da base de maquete
render_mode diffuse_lambert, specular_schlick_ggx,
		depth_draw_opaque;
// Variante de desvanecimento (Nino dentro): igual a
// caverna_continua.gdshader, mais o alfa.

uniform sampler2D atlas : source_color,
		filter_linear_mipmap_anisotropic, repeat_disable;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
varying vec3 pos_local;
varying vec3 normal_local;
varying vec4 cor_vertice;
varying vec2 dados;
varying vec2 uv_primitiva;

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
	cor_vertice = COLOR;
	dados = UV2;
	uv_primitiva = UV;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)),
					hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec3 amostrar(float regiao, vec2 f, float lod) {
	// Margem anti-sangramento dentro da celula do atlas.
	vec2 dentro = vec2(0.02) + fract(f) * 0.96;
	vec2 celula = vec2(mod(regiao, 3.0), floor(regiao / 3.0));
	vec2 uv = (celula + dentro) / vec2(3.0, 2.0);
	return textureLod(atlas, uv, lod).rgb;
}

float lod_de(vec2 f) {
	vec2 regiao_px = vec2(textureSize(atlas, 0))
			/ vec2(3.0, 2.0);
	return clamp(log2(max(length(dFdx(f)),
			length(dFdy(f))) * max(regiao_px.x,
			regiao_px.y)), 0.0, 6.0);
}

vec3 triplanar(float regiao, float escala, vec3 pesos) {
	// Uma so textura por cima da casca lisa inteira:
	// projecoes zy/xz/xy misturadas pela normal suave.
	vec2 fx = pos_local.zy * escala;
	vec2 fy = pos_local.xz * escala;
	vec2 fz = pos_local.xy * escala;
	return amostrar(regiao, fx, lod_de(fx)) * pesos.x
			+ amostrar(regiao, fy, lod_de(fy)) * pesos.y
			+ amostrar(regiao, fz, lod_de(fz)) * pesos.z;
}

void fragment() {
	float regiao = dados.x;
	float modo = dados.y;
	vec3 pesos = pow(abs(normal_local), vec3(4.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	vec3 tex;
	if (modo < 0.5) {
		// Pedra continua sobre a peca unica. A amostra
		// de musgo entra so onde a folha manda: borda
		// inclinada do teto, junto ao chao e pedras de
		// borda (regiao 2 direta); interior sem musgo.
		float base = regiao > 3.5 ? 4.0
				: (regiao > 1.5 ? 2.0 : 0.0);
		tex = triplanar(base, 0.45, pesos);
		float n = ruido(pos_local.xz * 0.55
				+ vec2(pos_local.y * 0.37, 2.9)) * 0.65
				+ ruido(pos_local.xz * 1.35
				+ vec2(1.7, pos_local.y * 0.61)) * 0.35;
		float borda_teto = smoothstep(2.35, 3.05, pos_local.y)
				* smoothstep(0.18, 0.45, normal_local.y)
				* (1.0 - smoothstep(0.82, 0.98,
						normal_local.y));
		float topo = clamp(normal_local.y, 0.0, 1.0) * 0.35;
		float junto_chao = smoothstep(1.0, 0.15, pos_local.y);
		float forca = max(max(borda_teto, topo),
				junto_chao * 0.45);
		if (regiao > 1.5) {
			forca = 0.0;
		}
		float musgo = smoothstep(0.40, 0.62, n) * forca;
		tex = mix(tex, triplanar(2.0, 0.45, pesos),
				musgo * 0.95);
		tex *= 0.95 + ruido(pos_local.xz * 0.8
				+ vec2(pos_local.y * 0.43, 6.2)) * 0.09;
		tex = pow(tex, vec3(0.84)) * 1.07;
	} else if (modo < 1.5) {
		tex = triplanar(1.0, 0.50, pesos);
		tex *= 0.96 + ruido(pos_local.xz * 0.7
				+ vec2(2.2, 5.5)) * 0.07;
		tex = pow(tex, vec3(0.82)) * 1.08;
	} else if (modo < 3.5) {
		// Madeira/ponta: UV primitiva da viga (veio ao
		// comprido), fract no fragmento sem costura.
		tex = amostrar(regiao, uv_primitiva,
				lod_de(uv_primitiva));
	} else {
		tex = triplanar(2.0, 0.30, pesos);
	}
	ALBEDO = tex * cor_vertice.rgb;
	ROUGHNESS = 0.94;
	ALPHA = alfa;
}
