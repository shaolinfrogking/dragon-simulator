shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 scale_primary : source_color = vec3(0.14, 0.12, 0.11);
uniform vec3 scale_accent : source_color = vec3(0.38, 0.25, 0.15);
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

	// Layered reptilian overlapping scale relief
	vec2 sp = v_local.xz * 24.0 + vec2(0.0, v_local.y * 18.0);
	float sc1 = sin(sp.x + sp.y) * sin(sp.x - sp.y);
	float sc2 = sin(sp.x * 2.1 - sp.y * 1.9);
	float scale_ridge = smoothstep(0.05, 0.88, sc1 * 0.72 + sc2 * 0.28);

	float ndl = max(dot(n, s), 0.0);
	float wrap = clamp(dot(n, s) * 0.38 + 0.62, 0.0, 1.0);
	vec3 hvec = normalize(s + view_dir);
	float spec = pow(max(dot(n, hvec), 0.0), 42.0) * (0.22 + scale_ridge * 0.38);
	float rim = pow(1.0 - max(dot(n, view_dir), 0.0), 2.8) * 0.30;

	vec3 base = mix(scale_primary, scale_accent, scale_ridge * 0.62) * v_color.rgb;
	vec3 col = base * (0.34 + 0.86 * (ndl * 0.74 + wrap * 0.26)) + vec3(1.0, 0.80, 0.56) * (spec + rim);

	// Emissive nostrils/highlights when vertex alpha < 0.95
	float emissive = 1.0 - clamp(v_color.a, 0.0, 1.0);
	col = mix(col, vec3(1.0, 0.52, 0.12) * (0.45 + fire_glow * 1.35), emissive);

	// Warm firelight bounce across dragon snout & wing undersides when breathing fire
	col += vec3(1.0, 0.44, 0.08) * fire_glow * (0.38 + 0.42 * scale_ridge);
	ALBEDO = col;
}
