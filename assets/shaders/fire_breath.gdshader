shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensity = 0.85;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float wave = sin(VERTEX.y * 0.25 - TIME * 22.0 + VERTEX.x * 1.8) * 0.35;
	VERTEX.x += wave * (0.15 + UV.y * 0.85);
	VERTEX.z += cos(VERTEX.y * 0.30 - TIME * 18.0) * 0.30 * (0.15 + UV.y * 0.85);
}

void fragment() {
	vec2 f_uv = vec2(v_uv.x * 2.2 + sin(TIME * 7.0 + v_uv.y * 5.0) * 0.10, v_uv.y * 2.0 - TIME * 3.0);
	vec4 samp = texture(flame_tex, f_uv);
	float along = clamp(v_uv.y, 0.0, 1.0);

	vec3 core = vec3(1.0, 0.90, 0.56);
	vec3 blaze = vec3(0.98, 0.36, 0.04);
	vec3 crimson = vec3(0.48, 0.07, 0.01);

	vec3 col = mix(core, blaze, smoothstep(0.06, 0.42, along));
	col = mix(col, crimson, smoothstep(0.48, 0.95, along));
	col = mix(col, samp.rgb, 0.40);

	float fade = smoothstep(0.0, 0.10, along) * (1.0 - smoothstep(0.58, 1.0, along));
	float alpha = fade * (0.28 + 0.52 * samp.a) * intensity;

	ALBEDO = col * 0.88;
	ALPHA = clamp(alpha, 0.0, 0.68);
}
