shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(-0.6, 0.45, -0.65);
uniform vec3 sun_color = vec3(1.0, 0.85, 0.65);
uniform vec3 fog_color = vec3(0.24, 0.22, 0.30);
uniform float fog_density = 0.00052;

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying vec4 v_vert_col;
varying vec4 v_inst_col;
varying vec4 v_custom;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_vert_col = COLOR;
	v_inst_col = COLOR;
	v_custom = INSTANCE_CUSTOM;
}

void fragment() {
	// UV.x encodes body part ID:
	// 0.0..0.24 = skin (head/hands), 0.25..0.49 = hair/cap, 0.50..0.74 = jacket/shirt, 0.75..1.0 = trousers/shoes
	float part = UV.x;
	float skin_id = v_custom.r;
	float hair_id = v_custom.g;
	float pant_id = v_custom.b;

	vec3 skin_col = mix(vec3(0.92, 0.76, 0.64), vec3(0.42, 0.27, 0.19), skin_id);
	vec3 hair_col = mix(vec3(0.11, 0.09, 0.08), mix(vec3(0.45, 0.28, 0.14), vec3(0.76, 0.62, 0.36), step(0.65, hair_id)), hair_id);
	vec3 jacket_col = v_inst_col.rgb;
	vec3 pant_col = mix(vec3(0.14, 0.17, 0.24), vec3(0.32, 0.29, 0.24), pant_id);

	vec3 base = skin_col;
	if (part > 0.75) {
		base = pant_col;
	} else if (part > 0.50) {
		base = jacket_col;
	} else if (part > 0.25) {
		base = hair_col;
	}

	vec3 n = normalize(v_world_normal);
	float ndl = max(dot(n, normalize(sun_dir)), 0.0);
	float hemi = 0.5 + 0.5 * n.y;
	vec3 lit = base * (vec3(0.36, 0.38, 0.44) * (0.7 + 0.4 * hemi) + sun_color * ndl * 0.92);

	// Subtle warm panic rim when fleeing near flames (v_custom.a = panic intensity)
	lit += vec3(0.85, 0.38, 0.08) * v_custom.a * 0.22;

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-pow(dist * fog_density, 1.5));
	ALBEDO = mix(lit, fog_color, clamp(fog_f, 0.0, 0.86));
}
