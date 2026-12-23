shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D road_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 road_tint = vec3(0.82, 0.84, 0.90);
uniform vec3 street_glow_color = vec3(1.0, 0.66, 0.28);
uniform vec3 fog_color = vec3(0.42, 0.40, 0.48);
uniform float block_size = 76.0;
uniform float fog_start = 240.0;
uniform float fog_end = 1850.0;
uniform float fog_max = 0.92;
uniform float wet_sheen = 0.36;
uniform float city_fire_glow = 0.0;
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world_pos.xz / block_size;
	vec3 col = texture(road_tex, uv).rgb * road_tint;

	// Street-lamp pools along road intersections
	vec2 cell = abs(fract(uv) - 0.5);
	float lamp = exp(-pow(min(cell.x, cell.y) * 5.2, 2.0));
	col += street_glow_color * lamp * 0.18;

	// Wet-asphalt Fresnel reflection of sky, lightning & blazing city inferno
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	float fres = pow(1.0 - max(view_dir.y, 0.0), 3.0);
	vec3 sky_refl = mix(fog_color * 0.62, vec3(0.95, 0.40, 0.12), clamp(city_fire_glow * 0.7, 0.0, 0.7));
	sky_refl += vec3(0.55, 0.78, 1.0) * lightning_flash * 0.85;
	col = mix(col, sky_refl, clamp(fres * wet_sheen, 0.0, 0.75));

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start, 0.0) / max(fog_end - fog_start, 1.0));
	vec3 active_fog = fog_color + vec3(0.32, 0.44, 0.64) * lightning_flash * 0.55;
	ALBEDO = mix(col, active_fog, clamp(fog_f * fog_max, 0.0, fog_max));
}
