shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.60);
uniform vec3 ambient_color : source_color = vec3(0.20, 0.25, 0.38);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform vec3 window_color_a : source_color = vec3(1.0, 0.84, 0.54);
uniform vec3 window_color_b : source_color = vec3(0.68, 0.88, 1.0);
uniform vec3 street_uplight : source_color = vec3(1.0, 0.68, 0.34);
uniform float window_density = 0.52;
uniform float fog_start = 400.0;
uniform float fog_end = 2550.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_color;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 s = normalize(sun_dir);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	// Crisp sunlit vs shadowed face contrast
	float ndl = max(dot(n, s), 0.0);
	float ao = clamp(0.56 + smoothstep(0.0, 28.0, v_world_pos.y) * 0.44, 0.56, 1.0);
	float bldg_id = hash21(floor(v_world_pos.xz * 0.04));
	float is_glass_tower = step(0.38, bldg_id);

	vec3 wall_col = v_color.rgb * (ambient_color * 0.92 + sun_color * (ndl * 0.95 + 0.08)) * ao;

	if (abs(n.y) < 0.5 && v_world_pos.y > 3.5) {
		float horiz = abs(n.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		vec2 cell = vec2(horiz * 0.60, v_world_pos.y * 0.46);
		vec2 id = floor(cell);
		vec2 f = fract(cell);

		// Crisp architectural mullions & horizontal floor-slab bands
		float pane = step(0.13, f.x) * step(f.x, 0.87) * step(0.20, f.y) * step(f.y, 0.82);

		// Dramatic golden-hour / twilight sky reflection across glass curtain walls
		float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 2.5);
		vec3 hvec = normalize(s + view_dir);
		float sun_glint = pow(max(dot(n, hvec), 0.0), 32.0) * (0.36 + 0.55 * is_glass_tower);
		vec3 sky_refl = mix(ambient_color * 1.25, fog_color * 1.28, clamp(fres * 0.82 + 0.16, 0.0, 1.0));
		wall_col = mix(wall_col, mix(wall_col * 0.58, sky_refl, 0.40 + 0.38 * is_glass_tower) + sun_color * sun_glint, pane);

		// Varied warm tungsten / cool white interior window clusters
		float floor_occ = hash21(vec2(id.y, bldg_id * 53.0));
		float room_r = hash21(id + floor(v_world_pos.xz * 0.035));
		float lit_mask = step(1.0 - window_density * (0.45 + floor_occ * 0.80), room_r) * pane;
		float tone = hash21(id * 2.1 + vec2(3.7, 9.2));
		vec3 wcol = mix(window_color_a, window_color_b, step(0.68, tone));
		float bright = 0.72 + 0.56 * hash21(id * 3.7);
		float blind = mix(0.68, 1.15, f.y);
		wall_col = mix(wall_col, wcol * bright * blind, lit_mask * 0.88);

		// Warm street-level bounce uplight near base
		wall_col += street_uplight * exp(-v_world_pos.y * 0.06) * 0.34;
	} else if (n.y > 0.5) {
		wall_col *= 0.68;
		wall_col += sun_color * ndl * 0.12;
	}

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.42, 0.0) / max(fog_end * 0.50, 1.0));
	ALBEDO = mix(wall_col, fog_color, clamp(fog_f * 0.93, 0.0, 0.93));
}
