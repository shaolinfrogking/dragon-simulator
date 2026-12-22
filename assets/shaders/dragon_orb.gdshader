shader_type spatial;
render_mode unshaded, cull_back, blend_mix;

uniform vec3 orb_core : source_color = vec3(1.0, 0.94, 0.65);
uniform vec3 orb_rim : source_color = vec3(1.0, 0.58, 0.14);

varying vec3 v_world_pos;
varying vec3 v_normal;

void vertex() {
	float bob = sin(TIME * 3.0 + MODEL_MATRIX[3].x * 0.1 + MODEL_MATRIX[3].z * 0.1) * 0.6;
	VERTEX.y += bob;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float fres = pow(1.0 - max(dot(normalize(v_normal), view_dir), 0.0), 2.2);
	float pulse = 0.88 + 0.12 * sin(TIME * 4.5 + v_world_pos.x * 0.2);
	vec3 col = mix(orb_core, orb_rim * 1.35, fres) * pulse;
	ALBEDO = col * 1.3;
	ALPHA = 0.92;
}
