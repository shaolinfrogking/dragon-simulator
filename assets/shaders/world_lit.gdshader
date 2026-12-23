shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color = vec3(1.0, 0.80, 0.54);
uniform vec3 ambient_color = vec3(0.24, 0.28, 0.38);
uniform vec3 fog_color = vec3(0.42, 0.40, 0.48);
uniform float fog_start = 260.0;
uniform float fog_end = 1950.0;
uniform float fog_max = 0.90;
uniform float burn_amount = 0.0;
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_color;

float n21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(n21(i), n21(i + vec2(1.0, 0.0)), f.x), mix(n21(i + vec2(0.0, 1.0)), n21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 l = normalize(sun_dir);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	float grain = vnoise(v_world_pos.xy * 0.15 + v_world_pos.zy * 0.15);
	float grit = 0.86 + 0.22 * grain;
	float ao = mix(0.58, 1.06, smoothstep(0.0, 48.0, v_world_pos.y));

	float ndl = max(dot(n, l), 0.0);
	float rim = pow(1.0 - max(dot(n, view_dir), 0.0), 3.0);
	float hemi = 0.5 + 0.5 * n.y;

	vec3 shaded = v_color.rgb * grit * (ambient_color * (0.76 + 0.42 * hemi) + sun_color * ndl * 0.95) * ao;
	shaded += sun_color * rim * 0.16;

	if (lightning_flash > 0.005) {
		shaded += v_color.rgb * vec3(0.58, 0.78, 1.0) * lightning_flash * (0.42 + 0.58 * hemi);
		shaded += vec3(0.62, 0.82, 1.0) * rim * lightning_flash * 0.55;
	}

	float emissive = 1.0 - smoothstep(0.1, 0.6, v_color.a);
	vec3 col = mix(shaded, v_color.rgb * 1.25, emissive);

	if (burn_amount > 0.01) {
		float fbm = vnoise(v_world_pos.xy * 0.09 + vec2(v_world_pos.z * 0.06, 0.0)) * 0.65
			+ vnoise(v_world_pos.xz * 0.22 + vec2(0.0, TIME * 0.25)) * 0.35;
		float flick = 0.82 + 0.18 * sin(TIME * 10.0 + fbm * 14.0);
		col = mix(col, vec3(0.05, 0.04, 0.04), clamp(burn_amount * 0.68, 0.0, 0.72));
		float crack = smoothstep(0.52, 0.86, fbm);
		col += mix(vec3(0.95, 0.26, 0.03), vec3(1.0, 0.74, 0.22), crack) * crack * burn_amount * flick * 1.05;
	}

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start, 0.0) / max(fog_end - fog_start, 1.0));
	vec3 active_fog = fog_color + vec3(0.32, 0.44, 0.64) * lightning_flash * 0.55;
	ALBEDO = mix(col, active_fog, clamp(fog_f * fog_max, 0.0, fog_max));
}
