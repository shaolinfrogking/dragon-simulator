shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D wing_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color = vec3(1.0, 0.80, 0.52);
uniform float fire_glow = 0.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying vec2 v_uv;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	if (!FRONT_FACING) n = -n;
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 l = normalize(sun_dir);

	vec3 tex = texture(wing_tex, v_uv * 1.6).rgb * vec3(0.56, 0.64, 0.58);
	float ndl = max(dot(n, l), 0.0);
	float back_lit = pow(max(dot(-view_dir, l), 0.0), 2.4) * 0.32 + 0.08;
	float rim = pow(1.0 - max(dot(n, view_dir), 0.0), 2.2);

	vec3 lit = tex * (vec3(0.24, 0.30, 0.32) + sun_color * ndl * 0.78);
	lit += vec3(0.16, 0.36, 0.20) * back_lit * sun_color * 0.42;
	// Cool moonlight/twilight Fresnel rim on arched wings
	lit += mix(vec3(0.22, 0.46, 0.32), vec3(0.52, 0.70, 0.86), 0.50) * rim * 0.38;

	// Subtle warm amber rim reflection during fire breath — keeps wings dark emerald with fiery edge!
	lit += vec3(0.95, 0.34, 0.04) * fire_glow * (0.09 + 0.32 * rim);

	ALBEDO = lit;
}
