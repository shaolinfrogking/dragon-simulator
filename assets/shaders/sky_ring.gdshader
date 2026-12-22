shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec3 ring_color : source_color = vec3(1.0, 0.82, 0.25);
uniform float cleared = 0.0;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	float pulse = 0.82 + 0.18 * sin(TIME * 4.5 + atan(v_local.y, v_local.x) * 4.0);
	vec3 col = mix(ring_color, vec3(0.32, 1.0, 0.65), cleared);
	ALBEDO = col * (1.15 * pulse);
	ALPHA = mix(0.88, 0.28, cleared);
}
