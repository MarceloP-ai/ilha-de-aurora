shader_type spatial;
// Urso MAXIMO (laboratorio): casca organica unica com esqueleto; cor de vertice (dorso escuro) e normal map de pelagem sobre o triplanar do urso GLB: textura das
// amostras da folha por cima das partes, triplanar
// continua, destino lido da UV2 do GLB
// (TEXCOORD_1): UV2.x = regiao do atlas
// (0 pelagem, 1 bege, 2 garras/nariz/olhos, 3 musgo,
// 4 pelagem escura, 5 bege claro), UV2.y = 1 - modo,
// gravados no Blender por
// tools/modelar_urso_blender.py. O exportador glTF
// inverte o V de todas as UVs, por isso o modo chega
// invertido e e decodificado no fragmento (auditoria
// de texturas da caverna, 2026-12-14). O modo escolhe
// a escala do triplanar: pelagem fina, bege media,
// escuro e musgo mais abertos.
render_mode diffuse_lambert, specular_schlick_ggx;
// Opaco de proposito (sem ALPHA): superficies
// sobrepostas das partes nao abrem buracos de
// ordenacao na fila transparente.

uniform sampler2D atlas : source_color,
		filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_pelagem : hint_normal,
		filter_linear_mipmap, repeat_enable;
varying vec3 pos_local;
varying vec3 normal_local;
varying vec2 dados;
varying vec4 cor_vertice;

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
	dados = UV2;
	cor_vertice = COLOR;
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
	// Uma so textura por cima da parte inteira:
	// projecoes zy/xz/xy misturadas pela normal suave.
	// pos_local e relativo ao pivo da parte, por isso
	// a textura acompanha a pose sem nadar.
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
	// Escala por destino: fios da pelagem legiveis a
	// distancia da camara do jogo, sem virar ruido.
	float escala = 1.35; // pelagem (modos 0)
	if (modo > 0.5 && modo < 1.5) {
		escala = 1.10; // bege do focinho/barriga
	} else if (modo > 1.5 && modo < 2.5) {
		escala = 0.90; // garras/nariz/olhos
	} else if (modo > 2.5) {
		escala = 1.60; // musgo do dorso
	}
	vec3 tex = triplanar(regiao, escala, pesos);
	// Variacao de tom continua e suave, para as
	// partes grandes nao lerem chapadas.
	tex *= 0.96 + ruido(pos_local.xz * 1.4
			+ vec2(pos_local.y * 0.9, 4.1)) * 0.08;
	tex = pow(tex, vec3(0.96));
	// Tom por destino: sem isto o bege do focinho e
	// da barriga estoura branco ao sol do laboratorio
	// e a pelagem le laranja claro em vez do marrom
	// quente da folha.
	vec3 tom = vec3(0.80, 0.68, 0.60); // pelagem
	if (regiao > 0.5 && regiao < 1.5) {
		tom = vec3(0.78, 0.68, 0.58); // bege
	} else if (regiao > 2.5 && regiao < 3.5) {
		tom = vec3(0.85); // musgo
	} else if (regiao > 4.5) {
		tom = vec3(0.88, 0.82, 0.74); // bege claro
	} else if (regiao > 1.5 && regiao < 2.5) {
		// A amostra escura traz brilhos de garra; sem
		// escurecer, olhos e garras liam metalicos.
		tom = vec3(0.52, 0.54, 0.58);
	}
	ALBEDO = tex * tom * cor_vertice.rgb;
	ROUGHNESS = 0.95;
	// Relevo dos fios: normal map gerado da amostra,
	// mais forte na pelagem e quase nulo nos detalhes.
	float forca_normal = regiao < 0.5 ? 0.85 : 0.25;
	NORMAL_MAP = texture(normal_pelagem,
			pos_local.xz * 2.6 + pos_local.xy * 1.3).xyz;
	NORMAL_MAP_DEPTH = forca_normal;
}
