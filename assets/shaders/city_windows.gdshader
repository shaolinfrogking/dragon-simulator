shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.62);
uniform vec3 ambient_color : source_color = vec3(0.24, 0.29, 0.40);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform vec3 window_color_a : source_color = vec3(1.0, 0.83, 0.56);
uniform vec3 window_color_b : source_color = vec3(0.74, 0.86, 0.98);
uniform float window_density = 0.48;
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
	float ao = clamp(0.62 + smoothstep(0.0, 28.0, v_world_pos.y) * 0.38, 0.62, 1.0);
	vec3 wall_col = v_color.rgb * (ambient_color * 1.05 + sun_color * (ndl * 0.78 + 0.16)) * ao;

	if (abs(n.y) < 0.5 && v_world_pos.y > 4.0) {
		float horiz = abs(n.x) > 0.5 ? v_world_pos.z : v_world_pos.x;
		vec2 cell = vec2(horiz * 0.55, v_world_pos.y * 0.42);
		vec2 id = floor(cell);
		vec2 f = fract(cell);
		float glass = step(0.16, f.x) * step(f.x, 0.84) * step(0.24, f.y) * step(f.y, 0.78);

		float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 3.0);
		vec3 refl = mix(ambient_color * 1.25, fog_color * 1.05, fres * 0.75 + 0.15);
		wall_col = mix(wall_col, mix(wall_col * 0.72, refl, 0.45), glass);

		float floor_bias = hash21(vec2(id.y, floor(v_world_pos.x * 0.025 + v_world_pos.z * 0.025)));
		float room_r = hash21(id + floor(v_world_pos.xz * 0.03));
		float lit_mask = step(1.0 - window_density * (0.50 + floor_bias * 0.72), room_r) * glass;
		float warm_or_cool = hash21(id * 1.9 + vec2(4.2, 7.1));
		vec3 wcol = mix(window_color_a, window_color_b, step(0.74, warm_or_cool));
		float brightness = 0.72 + 0.42 * hash21(id * 3.1);
		wall_col = mix(wall_col, wcol * brightness, lit_mask * 0.82);
	} else if (n.y > 0.5) {
		wall_col *= 0.76;
	}

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.42, 0.0) / max(fog_end * 0.52, 1.0));
	ALBEDO = mix(wall_col, fog_color, clamp(fog_f * 0.92, 0.0, 0.92));
}
