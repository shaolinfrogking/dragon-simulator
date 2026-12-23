shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform sampler2D smoke_tex : source_color, filter_linear_mipmap;

varying vec2 v_uv;
varying vec4 v_custom; // r = phase, g = alpha, b = underglow_fire

void vertex() {
	v_uv = UV;
	v_custom = INSTANCE_CUSTOM;
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 bb = VIEW_MATRIX * MODEL_MATRIX;
	bb[0] = vec4(scale.x, 0.0, 0.0, 0.0);
	bb[1] = vec4(0.0, scale.y, 0.0, 0.0);
	bb[2] = vec4(0.0, 0.0, scale.z, 0.0);
	POSITION = PROJECTION_MATRIX * (bb * vec4(VERTEX, 1.0));
}

void fragment() {
	float t = TIME * 0.9 + v_custom.r * 13.0;
	vec2 uv = v_uv + vec2(sin(t + v_uv.y * 3.0) * 0.03, 0.0);
	vec4 samp = texture(smoke_tex, uv);
	// Skyrim-style soot-black smoke with warm molten-orange underglow near the base of the plume
	float under = smoothstep(0.35, 0.95, v_uv.y) * v_custom.b;
	vec3 col = mix(samp.rgb, vec3(0.95, 0.34, 0.06), clamp(under * 0.62, 0.0, 0.68));
	ALBEDO = col;
	ALPHA = clamp(samp.a * v_custom.g * 0.82, 0.0, 0.82);
}
