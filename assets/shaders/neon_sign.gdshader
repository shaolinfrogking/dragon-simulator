shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 fog_color : source_color = vec3(0.26, 0.14, 0.36);
uniform float glow_boost = 1.38;

varying vec3 v_world_pos;
varying vec4 v_color;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR;
}

void fragment() {
	float pulse = 0.88 + 0.12 * sin(TIME * 3.2 + v_world_pos.x * 0.11 + v_world_pos.z * 0.09);
	vec3 col = v_color.rgb * glow_boost * pulse;
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = clamp((dist - 460.0) / 2000.0, 0.0, 0.76);
	ALBEDO = mix(col, fog_color, fog_f);
}
