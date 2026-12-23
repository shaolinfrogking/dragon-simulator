shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap;

varying vec2 v_uv;
varying vec4 v_custom; // r = phase, g = intensity, b = scale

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
	float t = TIME * 4.2 + v_custom.r * 17.0;
	vec2 uv = v_uv;
	uv.x += sin(uv.y * 8.0 - t * 2.6) * 0.07 * (1.0 - uv.y);
	vec4 samp = texture(flame_tex, clamp(uv + vec2(0.0, -0.03 * sin(t)), vec2(0.02), vec2(0.98)));
	float lum = dot(samp.rgb, vec3(0.3, 0.55, 0.15));
	float flick = 0.86 + 0.14 * sin(t * 3.8 + v_custom.r * 9.0);

	// Rich cinematic fire palette: bright amber core -> fiery orange -> deep crimson -> dark smoke tip at top
	float height_f = clamp(1.0 - v_uv.y, 0.0, 1.0); // 0 = base, 1 = top tip
	vec3 core_gold = vec3(1.0, 0.78, 0.28);
	vec3 mid_orange = vec3(0.96, 0.34, 0.04);
	vec3 deep_crimson = vec3(0.46, 0.07, 0.02);
	vec3 smoke_tip = vec3(0.10, 0.08, 0.08);

	vec3 fire_col = mix(deep_crimson, mid_orange, smoothstep(0.18, 0.58, lum));
	fire_col = mix(fire_col, core_gold, smoothstep(0.62, 0.94, lum) * (1.0 - height_f * 0.65));
	fire_col = mix(fire_col, smoke_tip, smoothstep(0.62, 0.96, height_f) * (1.0 - lum * 0.45));

	ALBEDO = fire_col * (0.98 * flick * clamp(v_custom.g, 0.55, 1.08));
	ALPHA = clamp(samp.a * v_custom.g * 0.92, 0.0, 0.92);
}
