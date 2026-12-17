shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
uniform float forca : hint_range(0.0, 1.0) = 0.3;
uniform float altura = 11.0;
uniform float modo = 0.0; // 0 = feixe, 1 = anel
uniform vec3 cor_funda : source_color = vec3(0.10, 0.30, 1.00);
uniform vec3 cor_clara : source_color = vec3(0.45, 0.85, 1.00);

varying float v_altura;

void vertex() {
	v_altura = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float alfa = 0.0;
	vec3 cor = mix(cor_funda, cor_clara, v_altura);
	if (modo > 0.5) {
		// Anel no chão: traços de glifo a girar devagar.
		float seg = floor(UV.x * 28.0);
		float ligado = step(0.52, hash(vec2(seg, 7.0)));
		float pulso = 0.75 + 0.25 * sin(TIME * 0.9 + UV.x * 25.13);
		alfa = ligado * pulso;
		cor = cor_clara;
	} else {
		// Feixe: casca fresnel (bordas acesas, centro
		// translúcido), nascimento suave junto ao
		// pedestal e dissipação para o céu.
		float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
		float perfil = smoothstep(0.0, 0.16, v_altura)
			* (1.0 - smoothstep(0.35, 0.92, v_altura));
		float ondas = 0.72 + 0.28 * sin(
			v_altura * 26.0 - TIME * 1.15
			+ sin(UV.x * 18.85) * 0.8);
		// Glifos procedurais a subir dentro do feixe:
		// grelha ângulo x altura, traços em cruz/losango
		// só em algumas células, muito subtis.
		vec2 celula = vec2(UV.x * 10.0,
			v_altura * 16.0 - TIME * 0.22);
		vec2 id = floor(celula);
		vec2 f = fract(celula) - 0.5;
		float existe = step(0.62, hash(id));
		float traco_v = smoothstep(0.10, 0.03, abs(f.x))
			* smoothstep(0.42, 0.30, abs(f.y));
		float traco_h = smoothstep(0.10, 0.03, abs(f.y))
			* smoothstep(0.34, 0.22, abs(f.x));
		float glifo = existe * max(traco_v, traco_h)
			* (1.0 - smoothstep(0.35, 0.85, v_altura));
		alfa = perfil * ondas * (0.16 + 0.84 * fresnel)
			+ glifo * 0.55 * perfil;
	}
	ALBEDO = cor;
	ALPHA = clamp(alfa, 0.0, 1.0) * forca * intensidade;
}
