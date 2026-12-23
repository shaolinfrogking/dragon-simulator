shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float alpha_strength = 0.85;
uniform vec3 wave_color = vec3(1.0, 0.48, 0.08);

varying vec3 v_normal;
varying vec3 v_view;

void vertex() {
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_view = normalize(CAMERA_POSITION_WORLD - wp);
}

void fragment() {
	float fres = pow(1.0 - abs(dot(normalize(v_normal), normalize(v_view))), 2.2);
	float pulse = 0.82 + 0.18 * sin(TIME * 24.0);
	ALBEDO = mix(wave_color, vec3(1.0, 0.92, 0.65), fres) * 1.55 * pulse;
	ALPHA = clamp(fres * alpha_strength, 0.0, 0.92);
}
