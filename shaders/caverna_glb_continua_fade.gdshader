shader_type spatial;
// Abrigo em caverna GLB (producao, aplicado 2026-12-14): mesma textura
// triplanar continua da peca unica em codigo
// (caverna_continua.gdshader), mas o destino de cada
// face viaja na UV2 do GLB (TEXCOORD_1):
// UV2.x = regiao do atlas, UV2.y = 1 - modo,
// gravados no Blender por tools/modelar_caverna_blender.py.
// O exportador glTF inverte o V de todas as UVs, por isso
// o modo chega invertido e e decodificado no fragmento;
// sem isto cada destino caia no ramo errado (madeira com
// textura de musgo, casca com textura do piso, piso com
// rocha do teto) -- auditoria de 2026-12-14.
// A madeira (modo 2) tambem vai triplanar: a UV do GLB
// e de ilhas (smart project), nao serve para o veio.
render_mode diffuse_lambert, specular_schlick_ggx,
	depth_draw_opaque;
// Variante de desvanecimento (Nino dentro): igual a
// caverna_glb_continua.gdshader, mais o alfa.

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
	cor_vertice = vec4(1.0);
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
	float modo = 1.0 - dados.y; // desfaz o flip do glTF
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
		tex = triplanar(base, 0.30, pesos);
		float n = ruido(pos_local.xz * 0.55
				+ vec2(pos_local.y * 0.37, 2.9)) * 0.65
				+ ruido(pos_local.xz * 1.35
				+ vec2(1.7, pos_local.y * 0.61)) * 0.35;
		float borda_teto = smoothstep(2.35, 3.05, pos_local.y)
				* smoothstep(0.18, 0.45, normal_local.y)
				* (1.0 - smoothstep(0.82, 0.98,
						normal_local.y));
		float topo = clamp(normal_local.y, 0.0, 1.0) * 0.55;
		float junto_chao = smoothstep(1.0, 0.15, pos_local.y);
		float forca = max(max(borda_teto, topo),
				junto_chao * 0.45);
		if (regiao > 1.5) {
			forca = 0.0;
		}
		float musgo = smoothstep(0.34, 0.58, n) * forca;
		tex = mix(tex, triplanar(2.0, 0.30, pesos),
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
		// Madeira: triplanar continuo sobre o arco.
		tex = triplanar(3.0, 0.85, pesos);
		tex = pow(tex, vec3(0.88)) * 1.05;
	} else {
		tex = triplanar(2.0, 0.30, pesos);
	}
	// Tom azul-cinza da familia do jogo: sem isto as
	// facetas do GLB leem brancas ao sol do laboratorio.
	vec3 tom = vec3(0.94, 0.92, 0.90);
	if (modo < 0.5 && (regiao < 1.5 || regiao > 3.5)) {
		tom = vec3(0.50, 0.57, 0.70); // casca e interior
	} else if (modo < 1.5) {
		tom = vec3(0.74, 0.78, 0.86); // piso e musgo
	}
	ALBEDO = tex * cor_vertice.rgb * tom;
	ROUGHNESS = 0.94;
	ALPHA = alfa;
}
