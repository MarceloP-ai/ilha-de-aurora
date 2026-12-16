shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_back;

// Pequeno Bosque (anexo leste): atlas 4x3, um destino por
// celula (UV2.x = indice do destino), UV continuo em
// metros com repeticao dentro da celula e margem contra
// sangramento. Vento so na vegetacao (vento_forca > 0):
// base presa, topo balanca, fase pela posicao no mundo.

global uniform float clima_vento;
uniform sampler2D albedo_texture : filter_nearest_mipmap, repeat_disable;
uniform float roughness = 0.95;
uniform float specular = 0.18;
uniform float uv_escala = 0.55;
uniform float vento_forca = 0.0;
uniform float vento_amplitude = 0.05;
uniform float altura = 3.4;
uniform float base_y = 0.0;

void vertex() {
	if (vento_forca > 0.001) {
		float h = clamp((VERTEX.y - base_y) / altura, 0.0, 1.0);
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float fase = wp.x * 0.35 + wp.z * 0.27;
		float rajada = 0.65 + 0.35 * sin(TIME * 1.2
			* (1.0 + clima_vento * 1.8) + fase);
		vec2 dir = normalize(vec2(1.0, 0.35));
		VERTEX.xz += dir * vento_amplitude * vento_forca
			* (1.0 + clima_vento * 2.4) * h * h * rajada;
	}
}

void fragment() {
	float destino = floor(UV2.x + 0.5);
	float coluna = mod(destino, 4.0);
	float linha = floor(destino / 4.0);
	// Topo do tronco e chapeu do cogumelo sao motivos
	// centrados (UV 0..1): nao repetem nem sao fatiados.
	vec2 local = (destino == 3.0 || destino == 11.0)
		? clamp(UV, vec2(0.02), vec2(0.98))
		: fract(UV * uv_escala);
	// Margem de ~1,5 px na celula de 256.
	vec2 atlas_uv = vec2(
		(coluna + 0.006 + local.x * 0.988) / 4.0,
		(linha + 0.006 + local.y * 0.988) / 3.0);
	vec3 cor = texture(albedo_texture, atlas_uv).rgb;
	ALBEDO = cor * COLOR.rgb;
	ALPHA = COLOR.a;
	// Scissor em vez de transparencia: sem ordenacao
	// por objeto a comer instancias do MultiMesh.
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = roughness;
	SPECULAR = specular;
}
