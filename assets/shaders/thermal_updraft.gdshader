shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec3 thermal_color : source_color = vec3(0.82, 0.90, 0.98);

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	float band = sin(v_uv.y * 22.0 - TIME * 5.0 + v_uv.x * 6.28318 * 3.0);
	float streak = smoothstep(0.55, 0.98, band);
	float edge = smoothstep(0.0, 0.22, v_uv.y) * (1.0 - smoothstep(0.68, 1.0, v_uv.y));
	ALBEDO = thermal_color;
	ALPHA = streak * edge * 0.085;
}
