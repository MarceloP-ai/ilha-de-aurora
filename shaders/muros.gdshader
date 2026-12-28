shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float vento = 1.0;
uniform vec3 tinta : source_color = vec3(1.0);

varying vec4 cor_vertice;
varying float metal;

void vertex() {
	cor_vertice = COLOR;
	// UV2.x = peso do vento (folhas de musgo, pontas de bambu)
	// UV2.y = metal (ferro do portao: especular forte)
	metal = UV2.y;
	float peso = UV2.x;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = TIME * 1.6 + mundo.x * 1.9 + mundo.z * 2.6;
	VERTEX.x += sin(fase) * 0.018 * peso * vento;
	VERTEX.z += cos(fase * 0.83) * 0.012 * peso * vento;
}

void fragment() {
	vec2 uv32 = (floor(UV * 128.0) + 0.5) / 128.0;
	vec3 tex = texture(atlas, uv32).rgb;

	// Relevo falso por gradiente do atlas (correção 2026-12-20):
	// junta/canal/crista ganham luz e sombra sem custo de malha.
	float lum_c = dot(tex, vec3(0.35, 0.50, 0.15));
	float lum_x = dot(texture(atlas, uv32 + vec2(0.0078125, 0.0)).rgb, vec3(0.35, 0.50, 0.15));
	float lum_y = dot(texture(atlas, uv32 + vec2(0.0, 0.0078125)).rgb, vec3(0.35, 0.50, 0.15));
	tex = clamp((tex - 0.5) * 1.14 + 0.5, 0.0, 1.0);
	tex *= clamp(1.0 + ((lum_c - lum_x) + (lum_c - lum_y)) * 2.0, 0.78, 1.24);
	ALBEDO = tex * cor_vertice.rgb * tinta;
	ROUGHNESS = mix(0.96, 0.42, metal);
	SPECULAR = mix(0.12, 0.85, metal);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * rim_noite * 0.30
			+ vec3(0.30, 0.42, 0.66) * fres * rim_noite * 0.18;
}
