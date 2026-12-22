shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float intensity = 1.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float wave = sin(VERTEX.z * 0.65 - TIME * 28.0 + VERTEX.x * 2.5) * 0.30;
	VERTEX.x += wave * (0.2 + UV.y * 0.8);
	VERTEX.y += cos(VERTEX.z * 0.75 - TIME * 22.0) * 0.25 * (0.2 + UV.y * 0.8);
}

void fragment() {
	float t = TIME * 15.0;
	float n1 = sin(v_uv.x * 22.0 + t) * cos(v_uv.y * 16.0 - t * 1.4);
	float n2 = sin(v_uv.x * 38.0 - t * 1.9 + v_uv.y * 28.0);
	float n3 = cos(v_uv.x * 13.0 + v_uv.y * 9.0 - t * 0.9);
	float turb = clamp((n1 * 0.45 + n2 * 0.35 + n3 * 0.2) * 0.45 + 0.52, 0.0, 1.0);

	float along = clamp(v_uv.y, 0.0, 1.0);
	vec3 white_core = vec3(1.0, 0.97, 0.86);
	vec3 fiery_orange = vec3(1.0, 0.44, 0.05);
	vec3 crimson_smoke = vec3(0.45, 0.07, 0.02);

	vec3 col = mix(white_core, fiery_orange, smoothstep(0.04, 0.42, along + (1.0 - turb) * 0.18));
	col = mix(col, crimson_smoke, smoothstep(0.44, 0.96, along));

	float fade = smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(0.62, 1.0, along));
	float alpha = fade * (0.45 + 0.55 * turb) * intensity;

	ALBEDO = col * 1.32;
	ALPHA = clamp(alpha, 0.0, 0.92);
}
