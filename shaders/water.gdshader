shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

// Água da Ilha de Aurora — VERSÃO REFINADA (produção, Onda 1).
// Antes: res://shaders/water.gdshader (laboratório, item 8).
// Só muda o que a auditoria do item 8 encontrou:
//   1) o mapa de normais (espaço tangente) era misturado diretamente
//      em NORMAL (espaço de vista) — direção do relevo errada e
//      dependente da vista. Agora usa NORMAL_MAP: o Godot converte
//      tangente -> vista com as tangentes da malha (BoxMesh tem).
//   2) os literais 0.22 (fresnel) e 0.92 (alfa lateral) passam a
//      uniforms com os mesmos valores — parâmetros padronizados.
//   3) wave_speed e sky_tint, que o builder nunca definia (só o
//      default do shader), passam a ser definidos explicitamente.
// A mesh_library.res NÃO muda: ela referencia este shader por
// caminho (res://shaders/water.gdshader), por isso a água refinada
// passa a ser usada em produção sem regenerar a biblioteca.
// Ondas lentas por UV + normal animada, fresnel falso para o céu e
// transparência turquesa. Tudo original, feito no projeto.

uniform sampler2D albedo_texture : source_color;
uniform sampler2D normal_texture;
uniform vec4 sky_tint : source_color = vec4(0.75, 0.90, 1.0, 1.0);
uniform float wave_speed = 0.35;
// Deslocamento UV das ondas reduzido (0.03 -> 0.015): o UV é local
// a cada bloco do GridMap, por isso a onda repetia-se igual em
// cada célula e marcava a grelha como um xadrez na água.
uniform float wave_amount = 0.015;
uniform float alpha = 0.78;
// Força do fresnel (antes literal 0.22): o reflexo do céu variava de
// célula para célula e acentuava a grelha na água.
uniform float fresnel_strength = 0.22;
// Alfa das faces laterais (antes literal 0.92): a "falésia" da água
// junto à terra é quase opaca, para não mostrar a base escura.
uniform float side_alpha = 0.92;
// Escurecimento com o ciclo (definidos por main.gd a cada quadro):
// night_factor 0 = dia, 1 = noite; sunset_factor 1 = pôr do sol.
uniform float night_factor = 0.0;
uniform float sunset_factor = 0.0;

varying vec3 world_normal;

void vertex() {
	// Ondinha vertical suave no topo (só 0.02, não quebra a colisão).
	VERTEX.y += sin(VERTEX.x * 2.0 + TIME * 0.8) * 0.02
		+ cos(VERTEX.z * 2.0 + TIME * 0.6) * 0.02;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	// UV ondulado e lento, em duas direções.
	vec2 uv = UV + vec2(
		sin(TIME * wave_speed + UV.y * 6.0) * wave_amount,
		cos(TIME * wave_speed * 0.8 + UV.x * 6.0) * wave_amount);
	vec4 tex = texture(albedo_texture, uv);
	// Normal animada no ESPAÇO TANGENTE (correção do item 8): a
	// mistura antiga em NORMAL tratava o mapa como espaço de vista.
	// Perturbação reduzida (0.08 -> 0.04): o relevo animado
	// repetia-se igual em cada célula e marcava a grelha.
	vec3 map_n = texture(normal_texture, uv).rgb * 2.0 - 1.0;
	map_n.xy += vec2(sin(TIME * 0.5 + UV.y * 8.0), cos(TIME * 0.4 + UV.x * 8.0)) * 0.04;
	NORMAL_MAP = normalize(map_n);
	// Faces laterais (a "falésia" da água junto à terra): turquesa
	// saturado, sem fresnel e quase opaco — antes o fresnel deixava
	// o lado pálido e a transparência mostrava a base escura: a
	// faixa cinza sem textura entre a água e a ilha.
	// Água profunda à noite: turquesa -> azul profundo; reflexo
	// laranja quente ao pôr do sol; fresnel mais fraco no escuro.
	vec3 deep_night = vec3(0.05, 0.18, 0.35);
	vec3 day_col = mix(tex.rgb, vec3(1.0, 0.55, 0.25), sunset_factor * 0.18);
	vec3 night_col = mix(day_col, deep_night, night_factor * 0.75);
	vec3 tint = mix(sky_tint.rgb, vec3(1.0, 0.55, 0.25), sunset_factor * 0.6);
	tint = mix(tint, deep_night, night_factor * 0.6);
	if (abs(world_normal.y) < 0.5) {
		ALBEDO = night_col;
		ALPHA = side_alpha;
		ROUGHNESS = 0.2;
		SPECULAR = 0.4 * (1.0 - night_factor * 0.5);
	} else {
		// Fresnel falso: de frente a água é turquesa, de lado reflete o céu.
		// Força reduzida (0.28 -> 0.22): o reflexo do céu variava de
		// célula para célula e acentuava a grelha na água.
		vec3 view_dir = normalize(VIEW);
		float fres = pow(1.0 - max(dot(NORMAL, view_dir), 0.0), 2.0);
		vec3 col = mix(night_col, tint, fres * fresnel_strength * (1.0 - night_factor * 0.6));
		ALBEDO = col;
		ALPHA = alpha;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6 * (1.0 - night_factor * 0.5);
	}
}
