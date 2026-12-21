shader_type spatial;
// Agua: transparencia intencional (fila transparente), prepass de
// profundidade para a grade nao se auto-atravessar em camadas.
render_mode blend_mix, depth_prepass_alpha, diffuse_lambert_wrap,
		specular_schlick_ggx, cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float rim_noite : hint_range(0.0, 1.0) = 0.0;
uniform float vento = 1.0;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float emissao_noite : hint_range(0.0, 1.0) = 0.0;
// Multiplicador de alfa por faixa de profundidade (lago da
// prévia): rasa mais transparente sobre a areia, profunda
// quase opaca. Padrão 1.0 não muda o bloco isolado.
uniform float alfa_mult : hint_range(0.3, 1.3) = 1.0;

varying vec4 cor_vertice;
varying float modo;

void vertex() {
	cor_vertice = COLOR;
	// UV2.x = peso da onda (superficie 1, espuma 0.7, corpo 0)
	// UV2.y = modo (0 corpo, 0.5 bolha, 1 espuma)
	modo = UV2.y;
	float peso = UV2.x;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = TIME * 2.1 + mundo.x * 3.1 + mundo.z * 2.4;
	VERTEX.y += sin(fase) * 0.012 * peso * vento;
	VERTEX.x += cos(fase * 0.7) * 0.004 * peso * vento;
}

void fragment() {
	// ondulacao fina do UV dentro da margem do atlas (sem vazar celula)
	vec2 uv = UV + vec2(sin(TIME * 0.7 + UV.y * 90.0),
			cos(TIME * 0.6 + UV.x * 90.0)) * 0.0006;
	vec3 tex = texture(atlas, uv).rgb;
	float espuma = smoothstep(0.75, 1.0, modo);
	float bolha = smoothstep(0.25, 0.5, modo) * (1.0 - espuma);
	vec3 cor = tex * tinta;
	cor = mix(cor, vec3(0.97, 0.995, 0.99), espuma * 0.92);
	cor = mix(cor, vec3(0.88, 0.98, 1.0), bolha * 0.35);
	ALBEDO = cor * cor_vertice.rgb;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	// alfa vem do vertice (por variante/profundidade); fresnel fecha a
	// leitura na borda, espuma quase opaca
	ALPHA = clamp(cor_vertice.a * alfa_mult + fres * 0.26 * (1.0 - espuma) + espuma * cor_vertice.a * 0.15 - bolha * 0.06, 0.05, 0.97);
	ROUGHNESS = mix(0.14, 0.55, espuma);
	SPECULAR = mix(0.9, 0.35, espuma);
	ALBEDO *= 1.0 - rim_noite * 0.10 * (1.0 - emissao_noite);
	EMISSION = ALBEDO * rim_noite * (0.025 + emissao_noite * 0.85)
			+ vec3(0.35, 0.55, 0.80) * fres * rim_noite * 0.10
			+ vec3(0.30, 0.85, 0.80) * emissao_noite * rim_noite * 0.22;
}
