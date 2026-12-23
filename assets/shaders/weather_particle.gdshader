shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 particle_color = vec4(0.80, 0.86, 0.92, 0.65);
uniform int particle_mode = 0; // 0 = elongated rain streak, 1 = soft glowing snowflake
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;
varying vec4 v_inst_col;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_inst_col = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float shape = 0.0;
	if (particle_mode == 0) {
		// Tapered crisp rain streak
		float wx = smoothstep(1.0, 0.15, abs(p.x));
		float wy = smoothstep(1.0, 0.25, abs(p.y));
		shape = wx * wy;
	} else {
		// Soft glowing crystalline snowflake with bright core
		float r = length(p);
		float core = smoothstep(0.95, 0.15, r);
		float cross_arm = exp(-abs(p.x) * 6.0) * smoothstep(0.95, 0.1, abs(p.y))
			+ exp(-abs(p.y) * 6.0) * smoothstep(0.95, 0.1, abs(p.x));
		shape = clamp(core * 0.88 + cross_arm * 0.30, 0.0, 1.0);
	}
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float near_fade = smoothstep(2.5, 9.0, dist);
	float far_fade = 1.0 - smoothstep(52.0, 118.0, dist);
	vec3 col = particle_color.rgb * v_inst_col.rgb;
	col += vec3(0.45, 0.68, 1.0) * lightning_flash * 0.75;
	ALBEDO = col;
	ALPHA = particle_color.a * v_inst_col.a * shape * near_fade * far_fade;
}
