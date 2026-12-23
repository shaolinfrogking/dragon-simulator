shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;

uniform vec3 top_color : source_color = vec3(1.0, 0.91, 0.82);
uniform vec3 bottom_color : source_color = vec3(0.32, 0.30, 0.42);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform float opacity = 0.62;
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;
varying vec3 v_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float up = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	float ndv = max(dot(n, view_dir), 0.0);
	float soft_edge = smoothstep(0.08, 0.65, ndv);
	float silver = pow(1.0 - ndv, 2.2) * 0.34;
	vec3 col = mix(bottom_color, top_color, smoothstep(0.15, 0.85, up)) + top_color * silver;
	col += vec3(0.62, 0.82, 1.0) * lightning_flash * (0.45 + 0.55 * (1.0 - up));
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float near_fade = smoothstep(14.0, 52.0, dist);
	float far_fade = 1.0 - smoothstep(1900.0, 3100.0, dist);
	float fog_f = clamp((dist - 700.0) / 2200.0, 0.0, 0.78);
	ALBEDO = mix(col, fog_color, fog_f);
	ALPHA = opacity * soft_edge * near_fade * far_fade;
}
