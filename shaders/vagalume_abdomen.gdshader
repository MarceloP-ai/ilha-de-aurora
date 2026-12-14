shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert;

// Abdomen do vagalume: emissao por instancia (INSTANCE_CUSTOM.x =
// piscar individual 0..1, .y = fade do ciclo noite). Sem luz real.
uniform sampler2D abdomen_texture : source_color, repeat_enable;

varying vec2 custom_xy;

void vertex() {
	custom_xy = INSTANCE_CUSTOM.xy;
}

void fragment() {
	vec3 tex = texture(abdomen_texture, UV).rgb;
	float blink = custom_xy.x;
	ALBEDO = tex * mix(0.5, 1.0, blink);
	EMISSION = tex * vec3(0.85, 1.0, 0.45) * (0.18 + blink) * 4.5;
	ALPHA = custom_xy.y;
	ROUGHNESS = 0.5;
}
