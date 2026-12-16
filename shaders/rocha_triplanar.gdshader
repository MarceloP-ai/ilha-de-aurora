shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Rochas naturais (producao 2026-12-16, variantes A/B/C
// aprovadas pelo Marcelo): textura continua em metros por
// triplanar local sobre volume organico unico/fundido. A
// forma manda na silhueta; a textura nao reinicia por bloco
// nem por peca. Atlas 3x2 existente: 0 face, 1 rachada,
// 2 musgo, 3 estratos, 4 areia, 5 entulho. Destinos:
// face mineral (topo/inclinadas), estratos suaves
// (laterais, forca por variante), musgo por mancha
// continua, rachada por dano. Areia/entulho ficam nos
// fragmentos/pedrinhas (material proprio), nao na rocha
// de pe. Cor de instancia MultiMesh multiplica a tinta.
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float escala = 0.62;
uniform float dano = 0.0;
uniform float musgo_forca = 0.55;
uniform float estratos_forca = 0.58;
uniform vec3 tinta = vec3(0.96, 0.97, 0.96);

varying vec3 pos_local;
varying vec3 normal_local;
varying vec4 cor_instancia;

void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
	cor_instancia = COLOR;
}

vec3 amostra(float regiao, vec2 uv_tiles) {
	vec2 local = fract(uv_tiles);
	// Margem anti-sangramento entre celulas do atlas.
	local = 0.035 + local * 0.93;
	vec2 celula = vec2(mod(regiao, 3.0), floor(regiao / 3.0));
	return texture(atlas, (celula + local) / vec2(3.0, 2.0)).rgb;
}

vec3 triplanar(float regiao, vec3 p, vec3 n, float esc) {
	vec3 pesos = pow(abs(n), vec3(5.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	return amostra(regiao, p.zy * esc) * pesos.x
		+ amostra(regiao, p.xz * esc) * pesos.y
		+ amostra(regiao, p.xy * esc) * pesos.z;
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

void fragment() {
	vec3 n = normalize(normal_local);
	vec3 face = triplanar(0.0, pos_local, n, escala);
	vec3 estratos = triplanar(3.0, pos_local, n, escala * 0.82);
	// Face mineral no topo e nas faces inclinadas; estratos
	// so como variacao suave nas laterais, sem faixas duras
	// nem leitura de camadas empilhadas.
	float lateral = 1.0 - clamp(abs(n.y), 0.0, 1.0);
	float mistura = clamp(estratos_forca
		* (0.35 + lateral * 0.65), 0.0, 1.0);
	vec3 cor = mix(face, estratos, mistura);
	float tom = ruido(pos_local.xz * 0.55 + pos_local.yy * 0.23);
	cor *= 0.90 + tom * 0.18;
	// Musgo por mancha continua, mais no topo/base umida.
	float mancha = ruido(pos_local.xz * 0.72 + vec2(4.7, 1.9)
		+ pos_local.yy * 0.31);
	float fator_musgo = smoothstep(0.50, 0.76, mancha)
		* (0.25 + 0.75 * clamp(n.y, 0.0, 1.0))
		* musgo_forca;
	vec3 musgo = triplanar(2.0, pos_local, n, escala * 1.15);
	cor = mix(cor, musgo, clamp(fator_musgo, 0.0, 0.62));
	// Dano: celula rachada continua sobre a mesma forma.
	if (dano > 0.001) {
		vec3 rachada = triplanar(1.0, pos_local, n, escala * 0.9);
		cor = mix(cor, rachada, clamp(dano, 0.0, 1.0) * 0.82);
		cor *= 1.0 - dano * 0.08;
	}
	vec3 instancia = cor_instancia.rgb;
	if (dot(instancia, instancia) < 0.01) {
		instancia = vec3(1.0);
	}
	ALBEDO = cor * tinta * instancia;
	ROUGHNESS = 0.94;
	SPECULAR = 0.16;
}
