shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float vento = 1.0;
uniform vec3 tinta : source_color = vec3(1.0);

varying vec4 cor_vertice;
varying float brilho;

void vertex() {
	cor_vertice = COLOR;
	// UV2.x = peso do vento (0 tronco, 1 ponta de folha/fronda)
	// UV2.y = brilho (flor/fruta leem a noite sem neon)
	brilho = UV2.y;
	float peso = UV2.x;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = TIME * 1.55 + mundo.x * 1.35 + mundo.z * 1.9 + mundo.y * 0.55;
	// balanco em duas frequencias: copa inteira + tremor de folha
	VERTEX.x += (sin(fase) * 0.055 + sin(fase * 2.7 + mundo.y * 2.0) * 0.018) * peso * vento;
	VERTEX.z += (cos(fase * 0.82) * 0.040 + cos(fase * 2.3) * 0.013) * peso * vento;
	VERTEX.y += sin(fase * 1.9 + mundo.x) * 0.012 * peso * vento;
}

void fragment() {
	vec2 uv32 = (floor(UV * 128.0) + 0.5) / 128.0;
	vec4 texel = texture(atlas, uv32);
	vec3 tex = texel.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	// Relevo falso por gradiente do atlas (correção 2026-12-20):
	// junta/canal/crista ganham luz e sombra sem custo de malha.
	float lum_c = dot(tex, vec3(0.35, 0.50, 0.15));
	float lum_x = dot(texture(atlas, uv32 + vec2(0.0078125, 0.0)).rgb, vec3(0.35, 0.50, 0.15));
	float lum_y = dot(texture(atlas, uv32 + vec2(0.0, 0.0078125)).rgb, vec3(0.35, 0.50, 0.15));
	tex = clamp((tex - 0.5) * 1.14 + 0.5, 0.0, 1.0);
	tex *= clamp(1.0 + ((lum_c - lum_x) + (lum_c - lum_y)) * 2.0, 0.78, 1.24);
	ALBEDO = tex * cor_vertice.rgb * tinta;
	float brilho_pos = clamp(brilho, 0.0, 1.0);
	ROUGHNESS = mix(0.92, 0.55, brilho_pos);
	SPECULAR = mix(0.22, 0.55, brilho_pos);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 4.0);
	// interior da copa (brilho<0) nao recebe rim: sem domo azul a noite
	float interior = mix(0.75, 1.0, step(0.0, brilho));
	EMISSION = ALBEDO * rim_noite * (0.10 + brilho_pos * 0.26) * interior
			+ vec3(0.35, 0.48, 0.72) * fres * rim_noite * 0.22 * interior;
}
