shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

// Vento leve + atlas pixel proprio por destino (UV2.x).
// UV repete em escala de metros; fract() confina a repeticao
// a celula do atlas, com margem contra bleeding nos mipmaps.
global uniform float clima_vento;
uniform float wind_strength = 0.6;
uniform float wind_speed = 1.2;
uniform float wind_amplitude = 0.05;
uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float altura = 1.1;
uniform float base_y = 0.0;
uniform int tipo = 0;
uniform sampler2D atlas : filter_nearest_mipmap, repeat_disable;

varying float destino;
varying float altura_frac;

void vertex() {
	float h = clamp((VERTEX.y - base_y) / altura, 0.0, 1.0);
	altura_frac = h;
	destino = UV2.x;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = wp.x * 0.35 + wp.z * 0.27
		+ atan(VERTEX.z, VERTEX.x) * (tipo == 2 ? 0.85 : 0.35);
	float rajada = 0.65 + 0.35 * sin(TIME * wind_speed
		* (1.0 + clima_vento * 1.8) + fase);
	vec2 dir = normalize(wind_direction);
	VERTEX.xz += dir * wind_amplitude * wind_strength
		* (1.0 + clima_vento * 2.4) * h * h * rajada;
	VERTEX.y += sin(TIME * wind_speed * 1.7 + fase)
		* 0.012 * wind_strength * h * h;
}

void fragment() {
	float d = floor(destino + 0.5);
	vec2 celula = vec2(mod(d, 4.0), floor(d / 4.0));
	vec2 local = fract(UV);
	local = mix(vec2(0.035), vec2(0.965), local);
	vec2 uv_atlas = (celula + local) / vec2(4.0, 2.0);
	vec3 tex = texture(atlas, uv_atlas).rgb;
	float gradiente = 1.0;
	if (tipo == 0) {
		gradiente = mix(0.80, 1.07, altura_frac);
	} else if (tipo == 1) {
		gradiente = mix(0.82, 1.05, altura_frac);
	} else {
		gradiente = mix(0.86, 1.03, altura_frac);
	}
	ALBEDO = COLOR.rgb * tex * gradiente;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.10, 0.16, 0.22) * fresnel * altura_frac * 0.55;
	ROUGHNESS = 0.95;
	SPECULAR = 0.18;
}
