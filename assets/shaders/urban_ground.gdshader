shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 asphalt_color : source_color = vec3(0.085, 0.092, 0.108);
uniform vec3 sidewalk_color : source_color = vec3(0.18, 0.185, 0.195);
uniform vec3 street_glow_color : source_color = vec3(1.0, 0.72, 0.36);
uniform vec3 sun_dir = vec3(-0.7, 0.22, -0.66);
uniform vec3 sun_color : source_color = vec3(1.0, 0.80, 0.56);
uniform vec3 fog_color : source_color = vec3(0.76, 0.55, 0.42);
uniform float block_size = 56.0;
uniform float road_width = 14.0;
uniform float fog_start = 420.0;
uniform float fog_end = 2600.0;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	vec2 cell = mod(wp + block_size * 0.5, block_size) - block_size * 0.5;
	vec2 a = abs(cell);

	float half_r = road_width * 0.5;
	float is_road_x = step(a.x, half_r);
	float is_road_z = step(a.y, half_r);
	float is_road = max(is_road_x, is_road_z);
	float is_inter = is_road_x * is_road_z;

	// Subtle asphalt & pavement grain
	float grain = (hash21(floor(wp * 0.6)) - 0.5) * 0.03;
	vec3 col = mix(sidewalk_color, asphalt_color, is_road) + vec3(grain);

	// Crisp curb edge highlight
	float curb_x = smoothstep(half_r + 1.8, half_r + 0.4, a.x) * step(half_r, a.x);
	float curb_z = smoothstep(half_r + 1.8, half_r + 0.4, a.y) * step(half_r, a.y);
	col += vec3(0.06) * max(curb_x, curb_z) * (1.0 - is_road);

	// Dashed road centre-line markings
	float dash_z = step(0.45, fract(wp.y * 0.14)) * smoothstep(0.42, 0.12, a.x) * is_road_x * (1.0 - is_inter);
	float dash_x = step(0.45, fract(wp.x * 0.14)) * smoothstep(0.42, 0.12, a.y) * is_road_z * (1.0 - is_inter);
	col = mix(col, vec3(0.76, 0.72, 0.58), max(dash_x, dash_z) * 0.65);

	// Zebra crosswalk stripes near intersections
	float cw_z = step(half_r + 0.5, a.y) * step(a.y, half_r + 4.2) * is_road_x * step(0.45, fract(wp.x * 0.55));
	float cw_x = step(half_r + 0.5, a.x) * step(a.x, half_r + 4.2) * is_road_z * step(0.45, fract(wp.y * 0.55));
	col = mix(col, vec3(0.72, 0.74, 0.76), max(cw_x, cw_z) * 0.55);

	// Warm streetlight pools along road edges & intersections
	float lamp_pool = exp(-pow(min(abs(a.x - half_r), abs(a.y - half_r)) * 0.22, 2.0));
	float lamp_along = 0.5 + 0.5 * cos(wp.x * 0.22) * cos(wp.y * 0.22);
	col += street_glow_color * lamp_pool * (0.14 + 0.18 * lamp_along);

	// Subtle dusk wet-asphalt Fresnel sky sheen
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float fres = pow(1.0 - max(view_dir.y, 0.0), 3.5);
	col = mix(col, fog_color * 0.55, fres * is_road * 0.35);

	// Seamless atmospheric aerial perspective haze
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.40, 0.0) / max(fog_end * 0.50, 1.0));
	ALBEDO = mix(col, fog_color, clamp(fog_f * 0.94, 0.0, 0.94));
}
