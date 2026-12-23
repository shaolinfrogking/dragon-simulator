shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D water_normal : filter_linear_mipmap, repeat_enable;
uniform vec3 deep_color = vec3(0.04, 0.08, 0.15);
uniform vec3 reflect_color = vec3(0.55, 0.46, 0.44);
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color = vec3(1.0, 0.76, 0.46);
uniform vec3 fog_color = vec3(0.42, 0.40, 0.48);
uniform float fog_start = 260.0;
uniform float fog_end = 1950.0;
uniform float fog_max = 0.90;
uniform float city_fire_glow = 0.0;
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv1 = v_world_pos.xz * 0.014 + vec2(TIME * 0.018, TIME * 0.011);
	vec2 uv2 = v_world_pos.xz * 0.023 - vec2(TIME * 0.014, -TIME * 0.016);
	vec3 n1 = texture(water_normal, uv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(water_normal, uv2).rgb * 2.0 - 1.0;
	vec3 n = normalize(vec3((n1.x + n2.x) * 0.24, 1.0, (n1.y + n2.y) * 0.24));

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 l = normalize(sun_dir);
	float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 3.4);

	vec3 refl = mix(reflect_color, vec3(1.0, 0.42, 0.10), clamp(city_fire_glow * 0.65, 0.0, 0.65));
	refl += vec3(0.58, 0.80, 1.0) * lightning_flash * 0.95;
	vec3 col = mix(deep_color, refl, clamp(fres * 0.88 + 0.14, 0.0, 0.94));

	// Crisp glinting sun/moon path across choppy waves
	vec3 h = normalize(l + view_dir);
	float spec = pow(max(dot(n, h), 0.0), 56.0);
	col += sun_color * spec * 1.35;

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start, 0.0) / max(fog_end - fog_start, 1.0));
	vec3 active_fog = fog_color + vec3(0.32, 0.44, 0.64) * lightning_flash * 0.55;
	ALBEDO = mix(col, active_fog, clamp(fog_f * fog_max, 0.0, fog_max));
}
