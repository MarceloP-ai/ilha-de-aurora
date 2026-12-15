shader_type spatial;
// Setor da ilha (laboratorio): agua animada do rio,
// lago e cachoeira. Amostra agua turquesa (regiao
// 2) + espuma (regiao 3) do atlas das folhas,
// rolando com TIME; na cachoeira (queda=1) rola
// para baixo e clareia com espuma.
render_mode diffuse_lambert, specular_schlick_ggx,
		depth_prepass_alpha, cull_disabled;

uniform sampler2D atlas : source_color,
		filter_linear_mipmap_anisotropic, repeat_disable;
uniform float escala = 0.34;
uniform float queda = 0.0;
uniform float alfa = 0.92;

varying vec3 pos_mundo;
varying vec2 uv_local;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	uv_local = UV;
}

vec3 amostrar(float regiao, vec2 f) {
	vec2 dentro = vec2(0.02) + fract(f) * 0.96;
	vec2 celula = vec2(mod(regiao, 4.0),
			floor(regiao / 4.0));
	vec2 uv = (celula + dentro) / vec2(4.0, 3.0);
	return texture(atlas, uv).rgb;
}

void fragment() {
	vec3 cor;
	if (queda > 0.5) {
		vec2 f = vec2(uv_local.x * 1.6,
				uv_local.y * 2.2 + TIME * 0.85);
		cor = amostrar(2.0, f) * 0.55
				+ amostrar(3.0, f * 1.3) * 0.65;
	} else {
		vec2 f = pos_mundo.xz * escala
				+ vec2(TIME * 0.016, TIME * 0.027);
		vec2 g = pos_mundo.xz * escala * 1.7
				- vec2(TIME * 0.011, TIME * 0.019);
		cor = amostrar(2.0, f) * 0.82
				+ amostrar(3.0, g) * 0.30;
	}
	ALBEDO = cor;
	ALPHA = alfa;
	ROUGHNESS = 0.35;
	SPECULAR = 0.65;
	EMISSION = cor * 0.06;
}
