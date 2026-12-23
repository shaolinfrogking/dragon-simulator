shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensity = 0.85;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float wave = sin(VERTEX.y * 0.26 - TIME * 22.0 + VERTEX.x * 1.9) * 0.36;
	VERTEX.x += wave * (0.15 + UV.y * 0.85);
	VERTEX.z += cos(VERTEX.y * 0.30 - TIME * 18.0) * 0.32 * (0.15 + UV.y * 0.85);
}

void fragment() {
	vec2 f_uv = vec2(v_uv.x * 2.4 + sin(TIME * 7.5 + v_uv.y * 5.5) * 0.11, v_uv.y * 2.2 - TIME * 3.4);
	vec4 samp = texture(flame_tex, f_uv);
	float lum = dot(samp.rgb, vec3(0.3, 0.55, 0.15));
	float along = clamp(v_uv.y, 0.0, 1.0);

	vec3 core = vec3(1.0, 0.82, 0.36);
	vec3 blaze = vec3(0.96, 0.34, 0.03);
	vec3 crimson = vec3(0.44, 0.06, 0.01);
	vec3 smoke = vec3(0.12, 0.09, 0.09);

	vec3 col = mix(core, blaze, smoothstep(0.05, 0.38, along));
	col = mix(col, crimson, smoothstep(0.40, 0.82, along));
	col = mix(col, smoke, smoothstep(0.76, 1.0, along) * (1.0 - lum * 0.5));
	col *= (0.72 + 0.42 * lum);

	float fade = smoothstep(0.0, 0.08, along) * (1.0 - smoothstep(0.62, 1.0, along));
	float alpha = fade * (0.34 + 0.58 * samp.a) * intensity;

	ALBEDO = col * 1.02;
	ALPHA = clamp(alpha, 0.0, 0.84);
}
