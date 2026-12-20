shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float vento = 1.0;
uniform vec3 tinta : source_color = vec3(1.0);

varying vec4 cor_vertice;
varying float molhado;

void vertex() {
	cor_vertice = COLOR;
	// UV2.x = peso do vento (tufos de musgo)
	// UV2.y = molhado (0 seca, 1 molhada/margem/submersa)
	molhado = UV2.y;
	float peso = UV2.x;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = TIME * 1.7 + mundo.x * 1.9 + mundo.z * 2.6;
	VERTEX.x += sin(fase) * 0.006 * peso * vento;
	VERTEX.z += cos(fase * 0.83) * 0.004 * peso * vento;
}

void fragment() {
	vec3 tex = texture(atlas, UV).rgb;
	ALBEDO = tex * cor_vertice.rgb * tinta;
	// pedra molhada (ardósia/musgo): mais lisa e com brilho especular do sol/água
	ROUGHNESS = mix(0.95, 0.30, molhado);
	SPECULAR = mix(0.25, 0.85, molhado);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim_noite * 0.12
			+ vec3(0.35, 0.48, 0.72) * fres * rim_noite * 0.16;
}
