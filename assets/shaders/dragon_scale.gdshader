shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 scale_primary : source_color = vec3(0.16, 0.14, 0.13);
uniform vec3 scale_accent : source_color = vec3(0.36, 0.24, 0.14);
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform float fire_glow = 0.0;

varying vec3 v_normal;
varying vec3 v_local;
varying vec4 v_color;
varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local = VERTEX;
	v_color = COLOR;
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec3 s = normalize(sun_dir);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	// Realistic reptilian diamond scale micro-relief
	vec2 sp = v_local.xz * 18.0 + vec2(0.0, v_local.y * 14.0);
	float sc1 = sin(sp.x + sp.y) * sin(sp.x - sp.y);
	float scale_ridge = smoothstep(0.1, 0.85, sc1);

	float ndl = max(dot(n, s), 0.0);
	float wrap = dot(n, s) * 0.35 + 0.65;
	vec3 hvec = normalize(s + view_dir);
	float spec = pow(max(dot(n, hvec), 0.0), 32.0) * (0.18 + scale_ridge * 0.28);
	float rim = pow(1.0 - max(dot(n, view_dir), 0.0), 3.0) * 0.22;

	vec3 base = mix(scale_primary, scale_accent, scale_ridge * 0.55) * v_color.rgb;
	vec3 col = base * (0.34 + 0.82 * (ndl * 0.72 + wrap * 0.28)) + vec3(0.95, 0.78, 0.55) * (spec + rim);
	// Warm firelight bounce across dragon snout & wing undersides when breathing fire
	col += vec3(1.0, 0.45, 0.08) * fire_glow * (0.35 + 0.35 * scale_ridge);
	ALBEDO = col;
}
