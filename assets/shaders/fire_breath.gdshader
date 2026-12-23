shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float intensity = 0.85;
uniform vec3 flame_core_col = vec3(1.0, 0.86, 0.42);
uniform vec3 flame_mid_col = vec3(0.98, 0.36, 0.04);
uniform vec3 flame_tip_col = vec3(0.48, 0.07, 0.01);

varying vec2 v_uv;
varying vec3 v_world_normal;
varying vec3 v_world_pos;

void vertex() {
	v_uv = UV;
	float along = clamp(UV.y, 0.0, 1.0);
	float swirl = sin(VERTEX.y * 0.28 - TIME * 24.0 + VERTEX.x * 2.1) * 0.52;
	float swirl2 = cos(VERTEX.y * 0.34 - TIME * 19.0 + VERTEX.z * 1.9) * 0.46;
	VERTEX.x += swirl * (0.12 + along * 1.15);
	VERTEX.z += swirl2 * (0.12 + along * 1.15);
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 f_uv1 = vec2(v_uv.x * 2.4 + sin(TIME * 8.0 + v_uv.y * 6.0) * 0.14, v_uv.y * 2.2 - TIME * 3.6);
	vec2 f_uv2 = vec2(v_uv.x * 3.6 - cos(TIME * 6.5 + v_uv.y * 4.5) * 0.11, v_uv.y * 3.0 - TIME * 4.8);
	vec4 s1 = texture(flame_tex, f_uv1);
	vec4 s2 = texture(flame_tex, f_uv2);
	float flame_a = clamp(s1.a * 0.65 + s2.a * 0.55, 0.0, 1.0);
	float lum = dot((s1.rgb * 0.6 + s2.rgb * 0.4), vec3(0.3, 0.55, 0.15));
	float along = clamp(v_uv.y, 0.0, 1.0);

	// View-normal grazing fade completely eliminates the hollow cylinder wall ring!
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float ndv = abs(dot(normalize(v_world_normal), view_dir));
	float edge_soft = pow(smoothstep(0.08, 0.72, ndv), 1.25);

	vec3 col = mix(flame_core_col, flame_mid_col, smoothstep(0.05, 0.36, along));
	col = mix(col, flame_tip_col, smoothstep(0.38, 0.78, along));
	col *= (0.62 + 0.52 * lum);

	// Early smooth tip taper so the far end dissolves organically into roaring embers/smoke
	float tip_fade = smoothstep(0.06, 0.24, along) * (1.0 - smoothstep(0.32, 0.84, along));
	float alpha = tip_fade * edge_soft * (0.20 + 0.68 * flame_a) * intensity;

	ALBEDO = col * 0.72;
	ALPHA = clamp(alpha, 0.0, 0.58);
}
