shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.62);
uniform vec3 ambient_color : source_color = vec3(0.24, 0.29, 0.40);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform vec3 window_color_a : source_color = vec3(1.0, 0.84, 0.56);
uniform vec3 window_color_b : source_color = vec3(0.72, 0.88, 1.0);
uniform vec3 street_uplight : source_color = vec3(1.0, 0.68, 0.34);
uniform float window_density = 0.50;
uniform float fog_start = 380.0;
uniform float fog_end = 2500.0;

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

	float ndl = max(dot(n, s), 0.0);
	float ao = clamp(0.60 + smoothstep(0.0, 26.0, v_world_pos.y) * 0.40, 0.60, 1.0);
	// Facade material variation (concrete/limestone vs reflective glass curtain wall)
	float bldg_id = hash21(floor(v_world_pos.xz * 0.04));
	float is_glass_tower = step(0.42, bldg_id);

	vec3 wall_col = v_color.rgb * (ambient_color * 1.05 + sun_color * (ndl * 0.82 + 0.14)) * ao;

	if (abs(n.y) < 0.5 && v_world_pos.y > 3.5) {
		float horiz = abs(n.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		vec2 cell = vec2(horiz * 0.58, v_world_pos.y * 0.44);
		vec2 id = floor(cell);
		vec2 f = fract(cell);

		// Crisp architectural mullions & concrete spandrel floor slabs
		float pane = step(0.14, f.x) * step(f.x, 0.86) * step(0.22, f.y) * step(f.y, 0.80);

		// Rich sunset/twilight sky reflection on glass panes
		float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 2.8);
		vec3 hvec = normalize(s + view_dir);
		float sun_glint = pow(max(dot(n, hvec), 0.0), 36.0) * (0.28 + 0.42 * is_glass_tower);
		vec3 sky_refl = mix(ambient_color * 1.3, fog_color * 1.15, clamp(fres * 0.78 + 0.18, 0.0, 1.0));
		wall_col = mix(wall_col, mix(wall_col * 0.65, sky_refl, 0.36 + 0.34 * is_glass_tower) + sun_color * sun_glint, pane);

		// Multi-tone realistic lit office/apartment interior windows
		float floor_occ = hash21(vec2(id.y, bldg_id * 53.0));
		float room_r = hash21(id + floor(v_world_pos.xz * 0.035));
		float lit_mask = step(1.0 - window_density * (0.45 + floor_occ * 0.78), room_r) * pane;
		float tone = hash21(id * 2.1 + vec2(3.7, 9.2));
		vec3 wcol = mix(window_color_a, window_color_b, step(0.70, tone));
		float bright = 0.68 + 0.52 * hash21(id * 3.7);
		// Subtle horizontal blind gradient inside each lit window
		float blind = mix(0.72, 1.12, f.y);
		wall_col = mix(wall_col, wcol * bright * blind, lit_mask * 0.86);

		// Warm street-level city bounce light near ground floor
		float street_bounce = exp(-v_world_pos.y * 0.065) * 0.28;
		wall_col += street_uplight * street_bounce;
	} else if (n.y > 0.5) {
		// Detailed rooftop concrete/gravel rim & subtle solar sheen
		wall_col *= 0.72;
		wall_col += sun_color * ndl * 0.08;
	}

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.42, 0.0) / max(fog_end * 0.50, 1.0));
	ALBEDO = mix(wall_col, fog_color, clamp(fog_f * 0.93, 0.0, 0.93));
}
