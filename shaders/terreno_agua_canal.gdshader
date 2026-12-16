shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, diffuse_lambert_wrap,
	specular_schlick_ggx, cull_disabled;

// Água contínua do terreno híbrido (produção, migração 2026-12-16):
// célula 4 do atlas contínuo rolando ao longo do canal,
// fade e fio de espuma nas margens e pontas, com tinta de
// estação relativa (primavera reproduz a cor da folha).

uniform sampler2D albedo_texture : filter_nearest, repeat_disable;
uniform vec3 tinta_grama = vec3(0.6983, 1.0893, 0.4556);
uniform vec3 tinta_agua = vec3(0.3613, 1.1105, 1.2809);
uniform vec3 tinta_musgo = vec3(0.9696, 1.0023, 0.8243);
uniform float velocidade = 0.22;
uniform float alfa = 0.82;
// Fade das pontas do canal; os padrões são a extensão
// do terreno híbrido 24x24. O terreno de produção 48x48
// desloca-os para fora do terreno (canal de borda a
// borda) num material duplicado.
uniform float fade_inicio_a = -9.5;
uniform float fade_inicio_b = -8.3;
uniform float fade_fim_a = 11.0;
uniform float fade_fim_b = 12.0;

const vec3 TINTA_AGUA_PRIMAVERA = vec3(0.3613, 1.1105, 1.2809);

varying vec2 uv_canal;
varying float z_mundo;

void vertex() {
	VERTEX.y += sin(TIME * 1.7 + VERTEX.z * 1.3 + VERTEX.x) * 0.012;
	uv_canal = UV;
	z_mundo = VERTEX.z;
}

void fragment() {
	vec2 rolado = vec2(UV.x * 0.8, UV.y - TIME * velocidade);
	vec2 local = fract(rolado);
	vec2 atlas_uv = vec2(
		(4.0 + 0.006 + local.x * 0.988) / 6.0,
		0.006 + local.y * 0.988);
	vec3 cor = texture(albedo_texture, atlas_uv).rgb;
	cor *= tinta_agua / TINTA_AGUA_PRIMAVERA;
	float margem = clamp(uv_canal.x, 0.0, 1.0);
	float borda = min(margem, 1.0 - margem);
	float fade_margem = smoothstep(0.0, 0.16, borda);
	float fade_pontas = smoothstep(fade_inicio_a, fade_inicio_b,
			z_mundo)
		* (1.0 - smoothstep(fade_fim_a, fade_fim_b, z_mundo));
	float espuma = (1.0 - smoothstep(0.02, 0.13, borda))
		* fade_pontas;
	cor = mix(cor, vec3(0.94, 0.98, 0.98), espuma * 0.35);
	ALBEDO = cor * COLOR.rgb;
	ALPHA = alfa * fade_margem * fade_pontas
		+ espuma * 0.15;
	ROUGHNESS = 0.25;
	SPECULAR = 0.65;
}
