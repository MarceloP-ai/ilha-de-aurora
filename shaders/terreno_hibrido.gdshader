shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Terreno híbrido (produção, migração 2026-12-16), método aprovado:
// - grama/terra/areia por face: tile inteiro do atlas de
//   blocos (640x960, células de 160 px com gutter
//   extrudado), variante e rotação determinísticas em
//   UV2.y, AO por vértice em COLOR.rgb, tinta de estação
//   sobre a luminância da grama;
// - rocha/musgo contínuos: triplanar no espaço do mundo
//   sobre o atlas contínuo (1536x256, 6 células), em
//   metros, atravessando as juntas entre blocos sem
//   reiniciar, com tom/musgo por ruído contínuo. O AO de
//   vértice entra só como escurecimento suave do pé da
//   falésia, sem tinta por bloco.
// UV2.x = destino (0 grama, 1 terra, 2 rocha, 3 areia,
// 4 água, 5 musgo). Assets próprios da folha do Marcelo.

uniform sampler2D atlas_bloco : filter_nearest_mipmap,
	repeat_disable;
uniform sampler2D atlas_continuo : filter_nearest,
	repeat_disable;
uniform vec3 tinta_grama = vec3(0.6983, 1.0893, 0.4556);
uniform vec3 tinta_agua = vec3(0.3613, 1.1105, 1.2809);
uniform vec3 tinta_musgo = vec3(0.9696, 1.0023, 0.8243);
uniform float roughness = 0.96;
uniform float specular = 0.14;
uniform float rocha_escala = 0.52;
// Pacote noite+HUD (aprovado 2026-12-17): 0 reproduz o dia.
// À noite dessatura só o terreno (14%) e separa topo/face
// vertical dos degraus, sem tocar emissivos funcionais
// (aura, vaga-lume e olhos do lobo não são terreno).
uniform float fator_noite : hint_range(0.0, 1.0) = 0.0;
uniform float dessaturacao_noite : hint_range(0.0, 0.5) = 0.14;
uniform float realce_bordas_noite : hint_range(0.0, 1.0) = 1.0;

const vec2 ATLAS_BLOCO = vec2(640.0, 960.0);
const float CELULA = 160.0;
const float GUTTER = 16.0;
const float TILE = 128.0;
// Tinta de primavera: normaliza a do musgo contínuo para
// a primavera reproduzir a cor original da folha.
const vec3 TINTA_MUSGO_PRIMAVERA = vec3(0.9696, 1.0023, 0.8243);

varying vec3 mundo_pos;
varying vec3 mundo_normal;

void vertex() {
	mundo_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mundo_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec2 rodar(vec2 uv, float quarto) {
	if (quarto < 0.5) {
		return uv;
	} else if (quarto < 1.5) {
		return vec2(uv.y, 1.0 - uv.x);
	} else if (quarto < 2.5) {
		return vec2(1.0 - uv.x, 1.0 - uv.y);
	}
	return vec2(1.0 - uv.y, uv.x);
}

float hash_celula(vec2 c) {
	return fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_celula(i), hash_celula(i + vec2(1.0, 0.0)), u.x),
		mix(hash_celula(i + vec2(0.0, 1.0)),
			hash_celula(i + vec2(1.0, 1.0)), u.x),
		u.y);
}

// --- caminho por face (grama, terra, areia) ---
vec3 cor_por_face(float destino, float codigo, vec2 uv_face,
		vec4 cor_vertice) {
	float variante = floor(codigo / 4.0);
	float rotacao = codigo - variante * 4.0;
	vec2 local = rodar(clamp(uv_face, 0.0, 1.0), rotacao);
	vec2 px = vec2(variante * CELULA + GUTTER,
		destino * CELULA + GUTTER)
		+ 0.5 + local * (TILE - 1.0);
	vec3 cor = texture(atlas_bloco, px / ATLAS_BLOCO).rgb;
	if (destino < 0.5) {
		cor *= tinta_grama;
	}
	return cor * cor_vertice.rgb;
}

// --- caminho contínuo (rocha, musgo) ---
vec3 amostra_celula(float celula, vec2 uv_tiles) {
	vec2 local = fract(uv_tiles);
	vec2 atlas_uv = vec2(
		(celula + 0.006 + local.x * 0.988) / 6.0,
		0.006 + local.y * 0.988);
	return texture(atlas_continuo, atlas_uv).rgb;
}

vec3 triplanar(float celula, vec3 pos, vec3 normal,
		float escala) {
	vec3 pesos = pow(abs(normal), vec3(6.0));
	pesos /= pesos.x + pesos.y + pesos.z;
	vec3 cx = amostra_celula(celula, pos.zy * escala);
	vec3 cy = amostra_celula(celula, pos.xz * escala);
	vec3 cz = amostra_celula(celula, pos.xy * escala);
	return cx * pesos.x + cy * pesos.y + cz * pesos.z;
}

vec3 cor_rocha_continua(float celula, vec4 cor_vertice) {
	vec3 n = normalize(mundo_normal);
	vec3 base = triplanar(2.0, mundo_pos, n, rocha_escala);
	vec3 detalhe = triplanar(2.0,
		mundo_pos + vec3(3.7, 1.3, 5.1), n, rocha_escala * 3.2);
	vec3 cor = mix(base, detalhe, 0.30);
	float tom = ruido(mundo_pos.xz * 0.14
		+ vec2(mundo_pos.y * 0.05));
	cor *= 0.84 + tom * 0.26;
	float mancha = ruido(mundo_pos.xz * 0.20 + vec2(7.3, 2.9)
		+ vec2(mundo_pos.y * 0.04));
	float fator = smoothstep(0.56, 0.78, mancha)
		* (0.20 + 0.80 * clamp(n.y, 0.0, 1.0))
		* (1.0 - smoothstep(4.2, 6.4, mundo_pos.y));
	if (celula > 4.5) {
		fator = max(fator, 0.62);
	}
	vec3 musgo = triplanar(5.0, mundo_pos, n, rocha_escala * 1.25);
	// Tinta de estação relativa: primavera = cor da folha.
	musgo *= tinta_musgo / TINTA_MUSGO_PRIMAVERA;
	cor = mix(cor, musgo, clamp(fator, 0.0, 0.72));
	// AO suave do pé da falésia, sem grade de blocos.
	return cor * mix(vec3(1.0), cor_vertice.rgb, 0.65);
}

void fragment() {
	float destino = floor(UV2.x + 0.5);
	float codigo = floor(UV2.y + 0.5);
	vec3 cor;
	if ((destino > 1.5 && destino < 2.5) || destino > 4.5) {
		cor = cor_rocha_continua(destino, COLOR);
	} else {
		cor = cor_por_face(destino, codigo, UV, COLOR);
	}
	if (fator_noite > 0.001) {
		float luminancia = dot(cor, vec3(0.2126, 0.7152, 0.0722));
		cor = mix(cor, vec3(luminancia),
			dessaturacao_noite * fator_noite);
		// Leitura dos degraus: topo recebe um véu azulado
		// claro; face vertical esfria e escurece um pouco.
		// A diferença topo/face cresce sem criar linhas.
		float topo = smoothstep(0.62, 0.92, mundo_normal.y);
		float face = 1.0 - smoothstep(0.18, 0.62,
			abs(mundo_normal.y));
		float forca = realce_bordas_noite * fator_noite;
		cor *= 1.0 + topo * 0.10 * forca;
		cor = mix(cor, cor * vec3(0.82, 0.90, 1.08),
			face * 0.42 * forca);
		cor = mix(cor, vec3(0.36, 0.50, 0.78),
			topo * 0.040 * forca);
	}
	ALBEDO = cor;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
