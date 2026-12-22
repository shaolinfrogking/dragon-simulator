shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_opaque;

uniform vec3 top_color : source_color = vec3(0.96, 0.89, 0.82);
uniform vec3 bottom_color : source_color = vec3(0.38, 0.36, 0.44);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform float opacity = 0.78;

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
	float silver = pow(1.0 - max(dot(n, view_dir), 0.0), 2.5) * 0.25;
	vec3 col = mix(bottom_color, top_color, smoothstep(0.18, 0.86, up)) + top_color * silver;
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = clamp((dist - 650.0) / 2200.0, 0.0, 0.78);
	ALBEDO = mix(col, fog_color, fog_f);
	ALPHA = opacity * (1.0 - smoothstep(2100.0, 3200.0, dist));
}
