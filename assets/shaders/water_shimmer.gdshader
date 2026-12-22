shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 deep_color : source_color = vec3(0.03, 0.06, 0.11);
uniform vec3 shallow_color : source_color = vec3(0.07, 0.12, 0.18);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.78, 0.48);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform float fog_start = 420.0;
uniform float fog_end = 2600.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * 0.14;
	float w1 = sin(p.x * 1.7 + p.y * 0.9 + TIME * 1.4);
	float w2 = cos(p.y * 2.3 - p.x * 1.1 - TIME * 1.7);
	float w3 = sin((p.x * 2.7 - p.y * 3.1) + TIME * 2.2) * 0.5;
	float w4 = cos((p.x * 5.3 + p.y * 4.7) - TIME * 2.9) * 0.35;

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float ripple_damp = clamp(1.0 - dist / 1400.0, 0.15, 1.0);
	vec3 n = normalize(vec3((w1 + w3 + w4) * 0.045 * ripple_damp, 1.0, (w2 - w3 + w4) * 0.045 * ripple_damp));
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float fres = 0.04 + 0.96 * pow(1.0 - max(dot(n, view_dir), 0.0), 4.0);

	vec3 base_w = mix(deep_color, shallow_color, clamp((w1 + w2) * 0.15 + 0.45, 0.0, 1.0));
	vec3 sky_refl = mix(fog_color * 0.65, fog_color * 1.02, fres);
	vec3 col = mix(base_w, sky_refl, clamp(fres * 0.78, 0.08, 0.86));

	vec3 s = normalize(sun_dir);
	vec3 hvec = normalize(s + view_dir);
	float spec_broad = pow(max(dot(n, hvec), 0.0), 32.0) * 0.38;
	float spec_glint = pow(max(dot(n, hvec), 0.0), 180.0) * 1.85;
	col += sun_color * (spec_broad + spec_glint);

	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.45, 0.0) / max(fog_end * 0.52, 1.0));
	ALBEDO = mix(col, fog_color, clamp(fog_f * 0.94, 0.0, 0.94));
}
