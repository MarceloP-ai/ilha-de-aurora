shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

// Melhor combinacao (ferramentas/metodos) aplicada.
// - Triplanar local continuo so nos destinos sem direcao
//   (2 arbusto clusters, 6 caule/verso), como nas rochas.
// - Atlas por destino nos direcionais (capim, nervura,
//   borda, flor), para nao destruir o desenho da folha.
// - AO analitico por vertice em COLOR.a.
// - INSTANCE_CUSTOM: fase, matiz, amplitude e valor.
// - Peso hierarquico do vento em UV2.y, base presa.
// - Ruido procedural barato quebra repeticao do atlas.
// - Rim fresnel multiplicado pelo fator noite: de dia 0.
global uniform float clima_vento;
uniform float wind_strength = 0.6;
uniform float wind_speed = 1.2;
uniform float wind_amplitude = 0.05;
uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float altura = 1.1;
uniform float base_y = 0.0;
uniform int tipo = 0;
uniform float triplanar_escala = 0.85;
uniform float fator_noite = 0.0;
uniform sampler2D atlas : filter_nearest_mipmap, repeat_disable;

varying float destino;
varying float altura_frac;
varying float ao_vertice;
varying vec3 pos_local;
varying vec3 normal_local;
varying vec4 dados_instancia;

void vertex() {
	float h = clamp((VERTEX.y - base_y) / altura, 0.0, 1.0);
	altura_frac = h;
	destino = UV2.x;
	ao_vertice = COLOR.a;
	pos_local = VERTEX;
	normal_local = NORMAL;
	dados_instancia = INSTANCE_CUSTOM;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float peso = clamp(UV2.y, 0.0, 1.0);
	// Rajada coerente no mundo + fase propria da planta +
	// fase local da folha/lamina: hierarquia sem ossos.
	float fase = wp.x * 0.22 + wp.z * 0.17
		+ dados_instancia.x * 6.28318
		+ atan(VERTEX.z, VERTEX.x)
		* (tipo == 2 ? 0.85 : 0.35);
	float velocidade = wind_speed * (1.0 + clima_vento * 1.8);
	float rajada = 0.68 + 0.32 * sin(TIME * velocidade + fase);
	float tremulacao = sin(TIME * velocidade * 2.35
		+ fase * 1.7 + length(VERTEX.xz) * 2.1);
	vec2 dir = normalize(wind_direction);
	float amp = wind_amplitude * wind_strength
		* dados_instancia.z * (1.0 + clima_vento * 2.4);
	VERTEX.xz += dir * amp * peso * rajada;
	VERTEX.xz += vec2(-dir.y, dir.x) * amp * 0.16
		* peso * peso * tremulacao;
	VERTEX.y += sin(TIME * velocidade * 1.7 + fase)
		* 0.012 * wind_strength * peso;
}

vec3 amostra(float d, vec2 uv_tiles) {
	vec2 local = fract(uv_tiles);
	local = mix(vec2(0.035), vec2(0.965), local);
	vec2 celula = vec2(mod(d, 4.0), floor(d / 4.0));
	return texture(atlas, (celula + local) / vec2(4.0, 2.0)).rgb;
}

vec3 triplanar(float d, vec3 p, vec3 n, float esc) {
	vec3 pesos = pow(abs(n), vec3(5.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	return amostra(d, p.zy * esc) * pesos.x
		+ amostra(d, p.xz * esc) * pesos.y
		+ amostra(d, p.xy * esc) * pesos.z;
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
	float d = floor(destino + 0.5);
	vec3 tex;
	if (d == 2.0 || d == 6.0) {
		vec3 n = normalize(normal_local);
		tex = triplanar(d, pos_local, n, triplanar_escala);
		float mancha = ruido(pos_local.xz * 0.9
			+ pos_local.yy * 0.4 + vec2(3.1, 7.7));
		tex *= 0.88 + mancha * 0.24;
		tex *= 0.88 + clamp(n.y, 0.0, 1.0) * 0.18;
	} else {
		tex = amostra(d, UV);
		// Variacao procedural subtil nos destinos UV:
		// quebra clones sem amostrar outra textura.
		float variacao = ruido(pos_local.xz * 1.7
			+ pos_local.yy * 1.1 + d * 2.3);
		tex *= 0.94 + variacao * 0.12;
	}
	float gradiente = 1.0;
	if (tipo == 0) {
		gradiente = mix(0.82, 1.08, altura_frac);
	} else if (tipo == 1) {
		gradiente = mix(0.84, 1.06, altura_frac);
	} else {
		gradiente = mix(0.88, 1.04, altura_frac);
	}
	vec3 cor = COLOR.rgb * tex * gradiente;
	// Matiz por instancia: verde-amarelado <-> verde-azulado,
	// sem tocar nas flores (destino 5).
	if (d != 5.0) {
		float matiz = dados_instancia.y - 0.5;
		cor = mix(cor, cor.gbr, clamp(matiz, 0.0, 0.5) * 0.16);
		cor = mix(cor, cor.brg, clamp(-matiz, 0.0, 0.5) * 0.12);
	}
	ALBEDO = cor * ao_vertice * dados_instancia.w;
	// AO ja entra no ALBEDO; nao duplicar em AO.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.10, 0.16, 0.22) * fresnel
		* altura_frac * 0.62 * fator_noite;
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
