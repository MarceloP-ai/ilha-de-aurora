shader_type spatial;
// Shell de pelagem do urso maximo (laboratorio):
// copia da casca deslocada ao longo da normal, com
// alfa de fios gerado (urso_pelagem_fios.png) em
// alpha-scissor. Uma so camada extra = 1 draw call,
// viavel no telemovel; da volume e silhueta felpuda
// sem geometria de fios.
render_mode diffuse_lambert, specular_disabled,
		depth_prepass_alpha;

uniform sampler2D fios : source_color,
		filter_linear_mipmap, repeat_enable;
uniform sampler2D atlas : source_color,
		filter_linear_mipmap_anisotropic, repeat_disable;
uniform float comprimento : hint_range(0.0, 0.08) = 0.018;

varying vec3 pos_local;
varying vec3 normal_local;
varying vec4 cor_vertice;

void vertex() {
	VERTEX += NORMAL * comprimento;
	pos_local = VERTEX;
	normal_local = NORMAL;
	cor_vertice = COLOR;
}

void fragment() {
	vec3 pesos = pow(abs(normal_local), vec3(4.0));
	pesos /= max(pesos.x + pesos.y + pesos.z, 0.0001);
	float escala = 3.2;
	vec4 f = texture(fios, pos_local.zy * escala)
			* pesos.x
			+ texture(fios, pos_local.xz * escala)
			* pesos.y
			+ texture(fios, pos_local.xy * escala)
			* pesos.z;
	// Cor da pelagem da amostra (celula 0 do atlas).
	vec2 uv = (vec2(0.02) + fract(pos_local.xz * 1.35
			+ pos_local.xy * 0.7) * 0.96)
			/ vec2(3.0, 2.0);
	vec3 tex = texture(atlas, uv).rgb;
	ALBEDO = tex * vec3(0.78, 0.66, 0.58)
			* cor_vertice.rgb * (0.75 + f.r * 0.45);
	ALPHA = f.a;
	ALPHA_SCISSOR_THRESHOLD = 0.22;
	ROUGHNESS = 1.0;
}
