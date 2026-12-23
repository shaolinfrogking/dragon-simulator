shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap;

varying vec2 v_uv;
varying vec4 v_custom; // r = phase, g = intensity, b = scale

void vertex() {
	v_uv = UV;
	v_custom = INSTANCE_CUSTOM;
	// Full spherical camera-facing billboard preserving instance scale
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 bb = VIEW_MATRIX * MODEL_MATRIX;
	bb[0] = vec4(scale.x, 0.0, 0.0, 0.0);
	bb[1] = vec4(0.0, scale.y, 0.0, 0.0);
	bb[2] = vec4(0.0, 0.0, scale.z, 0.0);
	POSITION = PROJECTION_MATRIX * (bb * vec4(VERTEX, 1.0));
}

void fragment() {
	float t = TIME * 3.8 + v_custom.r * 17.0;
	vec2 uv = v_uv;
	uv.x += sin(uv.y * 7.0 - t * 2.4) * 0.065 * (1.0 - uv.y);
	uv.y = fract(uv.y + t * 0.14);
	// Soft radial mask so fract-scroll doesn't clip edges
	vec4 samp = texture(flame_tex, v_uv + vec2(sin(v_uv.y * 6.0 - t * 2.2) * 0.055, -0.04 * sin(t)));
	float flick = 0.80 + 0.20 * sin(t * 3.5 + v_custom.r * 9.0);
	ALBEDO = samp.rgb * (1.45 * flick * max(v_custom.g, 0.5));
	ALPHA = clamp(samp.a * v_custom.g * 0.95, 0.0, 0.95);
}
