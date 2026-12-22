shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 deep_color : source_color = vec3(0.02, 0.05, 0.095);
uniform vec3 shallow_color : source_color = vec3(0.055, 0.105, 0.165);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.80, 0.48);
uniform vec3 city_refl_color : source_color = vec3(1.0, 0.76, 0.42);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform float fog_start = 420.0;
uniform float fog_end = 2600.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * 0.16;
	float w1 = sin(p.x * 1.8 + p.y * 0.8 + TIME * 1.4);
	float w2 = cos(p.y * 2.4 - p.x * 1.2 - TIME * 1.7);
	float w3 = sin((p.x * 3.1 - p.y * 3.4) + TIME * 2.3) * 0.5;
	float w4 = cos((p.x * 5.8 + p.y * 5.2) - TIME * 3.0) * 0.35;

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float damp = clamp(1.0 - dist / 1450.0, 0.14, 1.0);
	vec3 n = normalize(vec3((w1 + w3 + w4) * 0.048 * damp, 1.0, (w2 - w3 + w4) * 0.048 * damp));
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float fres = 0.05 + 0.95 * pow(1.0 - max(dot(n, view_dir), 0.0), 3.6);

	vec3 base_w = mix(deep_color, shallow_color, clamp((w1 + w2) * 0.15 + 0.45, 0.0, 1.0));
	vec3 sky_refl = mix(fog_color * 0.60, fog_color * 1.12, fres);
	vec3 col = mix(base_w, sky_refl, clamp(fres * 0.85, 0.12, 0.90));

	// Shimmering waterfront city/neon reflections dancing on ripples
	float city_shimmer = pow(clamp(sin(v_world_pos.x * 0.09 + w1 * 1.6) * cos(v_world_pos.z * 0.07 + w2 * 1.6), 0.0, 1.0), 3.5);
	col += city_refl_color * city_shimmer * fres * 0.48 * damp;

	// Brilliant solar reflection glitter path
	vec3 s = normalize(sun_dir);
	vec3 hvec = normalize(s + view_dir);
	float spec_broad = pow(max(dot(n, hvec), 0.0), 26.0) * 0.52;
	float spec_glint = pow(max(dot(n, hvec), 0.0), 160.0) * 2.25;
	col += sun_color * (spec_broad + spec_glint);

	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.45, 0.0) / max(fog_end * 0.52, 1.0));
	ALBEDO = mix(col, fog_color, clamp(fog_f * 0.95, 0.0, 0.95));
}
