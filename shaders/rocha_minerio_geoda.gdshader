// Rocha de minerio com geoda (folha do Marcelo
// 399618_22_msif.png, previa auditada 2026-12-16):
// atlas 2x2 pedra mineral azul-cinza / cristal roxo
// suavizado / veio prateado / musgo discreto.
// modo 0 corpo (veio+musgo+rachadura), 1 cristal,
// 2 encaixe da cavidade. Triplanar local em metros;
// cor de vertice das facetas x cor de instancia.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dano = 0.0;
uniform float modo = 0.0; // 0 corpo, 1 cristal, 2 encaixe
uniform float escala = 0.40;
varying vec3 pos_local;
varying vec3 normal_local;
varying vec4 cor_vertice;
void vertex() {
	pos_local = VERTEX;
	normal_local = NORMAL;
	cor_vertice = COLOR;
}
vec3 amostra(float regiao, vec2 uv_tiles) {
	vec2 local = 0.03 + fract(uv_tiles) * 0.94;
	vec2 celula = vec2(mod(regiao, 2.0), floor(regiao / 2.0));
	return texture(atlas, (celula + local) / 2.0).rgb;
}
vec3 triplanar(float regiao, vec3 p, vec3 n, float esc) {
	vec3 pesos = pow(abs(n), vec3(5.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	return amostra(regiao, p.zy * esc) * pesos.x
		+ amostra(regiao, p.xz * esc) * pesos.y
		+ amostra(regiao, p.xy * esc) * pesos.z;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), u.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), u.x), u.y);
}
void fragment() {
	vec3 n = normalize(normal_local);
	if (modo > 0.5 && modo < 1.5) {
		vec3 cristal = triplanar(1.0, pos_local * 1.25, n, 0.30);
		ALBEDO = cristal * cor_vertice.rgb * 1.08;
		ROUGHNESS = 0.52;
		SPECULAR = 0.28;
		EMISSION = vec3(0.34, 0.20, 0.48) * 0.10;
	} else if (modo > 1.5) {
		vec3 pedra = triplanar(0.0, pos_local, n, escala);
		ALBEDO = pedra * cor_vertice.rgb;
		ROUGHNESS = 0.98;
		SPECULAR = 0.03;
	} else {
		vec3 pedra = triplanar(0.0, pos_local, n, escala);
		vec3 cor = pedra * (0.88 + ruido(pos_local.xz * 0.6 + pos_local.yy * 0.3) * 0.24);
		// Veio prateado: celula do veio so nas costuras.
		vec2 uv = abs(n.x) > abs(n.z) ? pos_local.zy : pos_local.xy;
		float deform = (ruido(uv * 0.8 + vec2(3.1, 7.4)) - 0.5) * 0.5;
		float d = abs(fract(uv.x * 0.42 + uv.y * 0.34 + deform) - 0.5);
		float mascara = smoothstep(0.18, 0.52, ruido(uv * 0.55 + vec2(9.2, 2.8)));
		float veio = smoothstep(0.075, 0.018, d) * mascara;
		vec3 veio_cor = triplanar(2.0, pos_local, n, escala * 1.1);
		cor = mix(cor, mix(veio_cor, vec3(0.80, 0.84, 0.88), 0.55), clamp(veio, 0.0, 0.95));
		// Musgo discreto por mancha, topo e base.
		float mancha = ruido(pos_local.xz * 0.85 + vec2(4.7, 1.9) + pos_local.yy * 0.35);
		float musgo_f = smoothstep(0.58, 0.82, mancha)
			* (0.25 + 0.75 * clamp(n.y, 0.0, 1.0)) * 0.42;
		vec3 musgo = triplanar(3.0, pos_local, n, escala * 1.25);
		cor = mix(cor, musgo, clamp(musgo_f, 0.0, 0.45));
		// Rachadura progressiva: linhas escuras irregulares.
		if (dano > 0.001) {
			float r1 = abs(fract(uv.x * 1.15 - uv.y * 0.55 + deform * 1.4) - 0.5);
			float r2 = abs(fract(uv.x * -0.7 + uv.y * 1.25 + 0.31) - 0.5);
			float quebra = smoothstep(0.28, 0.62,
				ruido(uv * 2.3 + vec2(6.4, 1.7)));
			float rach = (smoothstep(0.045, 0.010, r1)
				+ smoothstep(0.036, 0.008, r2)) * dano * quebra;
			cor = mix(cor, vec3(0.16, 0.17, 0.19), clamp(rach, 0.0, 0.72));
			cor *= 1.0 - dano * 0.07;
		}
		ALBEDO = cor * cor_vertice.rgb;
		ROUGHNESS = mix(0.98, 0.78, clamp(veio, 0.0, 1.0));
		SPECULAR = mix(0.03, 0.16, clamp(veio, 0.0, 1.0));
	}
}
