shader_type spatial;
// Abrigo em caverna (laboratorio): textura CONTINUA em
// espaco local pelo eixo dominante da normal. Antes cada
// bloco repetia a amostra inteira na face (UV por face
// com desvio aleatorio), e a parede lia como pedras
// texturizadas uma a uma, desconexas. Agora a amostra
// corre pela parede/cobertura/piso inteiros, atravessando
// as juntas dos blocos: as juntas que se veem sao so as
// da geometria. O musgo mistura por ruido continuo do
// plano (mais no topo e junto ao chao), sem quadrados
// por bloco, e a variacao de tom tambem e continua.
// UV2.x = regiao do atlas 3x2, UV2.y = modo:
//   0 pedra (rocha/rocha_escura/musgo unificados)
//   1 piso de pedra continuo
//   2 madeira primitiva (veio ao comprido da viga)
//   3 ponta primitiva (aneis)
//   4 relva da base de maquete (amostra de musgo inteira)
render_mode diffuse_lambert, specular_schlick_ggx,
		depth_draw_opaque;
// Variante de desvanecimento (Nino dentro): igual a
// caverna_continua.gdshader, mais o alfa. A versao normal
// e opaca de proposito: ALPHA sempre ativo punha a malha
// fundida na fila transparente e abria buracos de
// ordenacao entre blocos sobrepostos.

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
	vec2 dentro = vec2(0.045) + fract(f) * 0.91;
	vec2 celula = vec2(mod(regiao, 3.0), floor(regiao / 3.0));
	vec2 uv = (celula + dentro) / vec2(3.0, 2.0);
	return textureLod(atlas, uv, lod).rgb;
}

void fragment() {
	float regiao = dados.x;
	float modo = dados.y;
	vec3 an = abs(normal_local);
	vec2 plano;
	if (an.y >= an.x && an.y >= an.z) {
		plano = pos_local.xz;
	} else if (an.x >= an.z) {
		plano = pos_local.zy;
	} else {
		plano = pos_local.xy;
	}
	vec3 tex;
	if (modo < 0.5) {
		// Pedra continua: uma so projecao para a parede
		// inteira; musgo por ruido continuo do plano.
		float escala = 0.32;
		vec2 f = plano * escala;
		vec2 regiao_px = vec2(textureSize(atlas, 0))
				/ vec2(3.0, 2.0);
		float lod = clamp(log2(max(length(dFdx(f)),
				length(dFdy(f))) * max(regiao_px.x,
				regiao_px.y)), 0.0, 6.0);
		float base = regiao > 3.5 ? 4.0 : 0.0;
		tex = amostrar(base, f, lod);
		float n = ruido(plano * 0.55 + vec2(7.3, 2.9)) * 0.65
				+ ruido(plano * 1.35 + vec2(1.7, 8.4)) * 0.35;
		float topo = clamp(normal_local.y, 0.0, 1.0);
		float junto_chao = smoothstep(1.0, 0.15, pos_local.y);
		float forca = max(topo, junto_chao * 0.6);
		float musgo = smoothstep(0.46, 0.68, n) * forca;
		tex = mix(tex, amostrar(2.0, f, lod), musgo * 0.9);
		// Variacao de tom continua e subtil (sem salto
		// de bloco para bloco).
		tex *= 0.95 + ruido(plano * 0.8 + vec2(4.1, 6.2)) * 0.09;
	} else if (modo < 1.5) {
		vec2 f = plano * 0.38;
		vec2 regiao_px = vec2(textureSize(atlas, 0))
				/ vec2(3.0, 2.0);
		float lod = clamp(log2(max(length(dFdx(f)),
				length(dFdy(f))) * max(regiao_px.x,
				regiao_px.y)), 0.0, 6.0);
		tex = amostrar(1.0, f, lod);
		tex *= 0.96 + ruido(plano * 0.7 + vec2(2.2, 5.5)) * 0.07;
	} else if (modo < 3.5) {
		// Madeira/ponta: UV primitiva da viga (veio ao
		// comprido), fract no fragmento sem costura.
		vec2 regiao_px = vec2(textureSize(atlas, 0))
				/ vec2(3.0, 2.0);
		float lod = clamp(log2(max(length(dFdx(uv_primitiva)),
				length(dFdy(uv_primitiva))) * max(regiao_px.x,
				regiao_px.y)), 0.0, 6.0);
		tex = amostrar(regiao, uv_primitiva, lod);
	} else {
		vec2 f = plano * 0.30;
		vec2 regiao_px = vec2(textureSize(atlas, 0))
				/ vec2(3.0, 2.0);
		float lod = clamp(log2(max(length(dFdx(f)),
				length(dFdy(f))) * max(regiao_px.x,
				regiao_px.y)), 0.0, 6.0);
		tex = amostrar(2.0, f, lod);
	}
	ALBEDO = tex * cor_vertice.rgb;
	ROUGHNESS = 0.94;
	ALPHA = alfa;
}
