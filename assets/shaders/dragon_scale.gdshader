shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 scale_primary : source_color = vec3(0.035, 0.165, 0.095);
uniform vec3 scale_accent : source_color = vec3(0.11, 0.42, 0.22);
uniform vec3 scale_irid : source_color = vec3(0.32, 0.72, 0.42);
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

	// Crisp overlapping diamond reptilian scale bump relief
	vec2 sp = v_local.xz * 26.0 + vec2(0.0, v_local.y * 20.0);
	float sc1 = sin(sp.x + sp.y) * sin(sp.x - sp.y);
	float sc2 = sin(sp.x * 2.2 - sp.y * 2.0);
	float scale_ridge = smoothstep(0.08, 0.86, sc1 * 0.74 + sc2 * 0.26);
	float scale_groove = 1.0 - smoothstep(-0.3, 0.25, sc1);

	// Perturb normal slightly along scale ridges for realistic metallic-jade sheen
	vec3 pn = normalize(n + vec3(cos(sp.x) * 0.16, sin(sp.y) * 0.16, cos(sp.x - sp.y) * 0.12));

	float ndl = max(dot(pn, s), 0.0);
	float wrap = clamp(dot(pn, s) * 0.40 + 0.60, 0.0, 1.0);
	vec3 hvec = normalize(s + view_dir);
	float spec = pow(max(dot(pn, hvec), 0.0), 46.0) * (0.28 + scale_ridge * 0.55);
	float fres = pow(1.0 - max(dot(pn, view_dir), 0.0), 2.5);

	// Rich dark emerald base -> iridescent jade highlights on scale ridges & Fresnel rim
	vec3 base = mix(scale_primary, scale_accent, scale_ridge * 0.68);
	base = mix(base, scale_irid, fres * 0.34);
	base *= (1.0 - scale_groove * 0.26) * v_color.rgb;

	vec3 col = base * (0.36 + 0.88 * (ndl * 0.74 + wrap * 0.26));
	col += vec3(0.86, 0.96, 0.72) * spec * 0.85;
	col += vec3(0.98, 0.76, 0.46) * fres * 0.26;

	// Emissive molten nostrils / throat highlights when vertex alpha < 0.95
	float emissive = 1.0 - clamp(v_color.a, 0.0, 1.0);
	col = mix(col, vec3(1.0, 0.56, 0.10) * (0.65 + fire_glow * 1.45), emissive);

	// Warm orange firelight bounce across dark emerald scales & wing membranes
	col += vec3(1.0, 0.44, 0.08) * fire_glow * (0.42 + 0.48 * scale_ridge);
	ALBEDO = col;
}
