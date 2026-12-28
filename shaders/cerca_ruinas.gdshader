shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;

// Atlas pintado por destino (grade 4x2): 0 topo, 1 frente/tras,
// 2 extremidade, 3 interior, 4 roseta/folha larga, 5 fibra, 6 sombra.
// UV ja aponta para dentro da celula do destino (inset anti-sangramento).
// UV2.x: destino. UV2.y: peso do vento. COLOR.rgb: variacao por cluster.
// COLOR.a: AO assado por vertice (base/junta fechados, centro aberto).
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform float wind_amplitude = 0.018;
uniform float rim_forca = 0.08;
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 rim_cor : source_color = vec3(0.35, 0.62, 0.95);

varying vec4 cor_vertice;
varying vec2 destino_vento;

void vertex() {
	cor_vertice = COLOR;
	destino_vento = UV2;
	float peso = clamp(UV2.y, 0.0, 1.0);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = wp.x * 0.62 + wp.z * 0.47 + VERTEX.y * 1.35;
	float rajada = 0.68 + 0.32 * sin(TIME * 1.35 + fase);
	VERTEX.xz += normalize(vec2(1.0, 0.32)) * wind_amplitude * peso * rajada;
	VERTEX.y += sin(TIME * 1.7 + fase * 1.7) * 0.004 * peso;
}

void fragment() {
	vec2 uv32 = (floor(UV * vec2(128.0, 64.0)) + 0.5) / vec2(128.0, 64.0);
	vec4 texel = texture(atlas, uv32);
	vec3 pintado = texel.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 variacao = mix(vec3(0.86), vec3(1.10), cor_vertice.rgb);
	ALBEDO = pintado * variacao * cor_vertice.a * tinta;
	ROUGHNESS = 0.92;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_cor * fresnel * rim_forca;
}
