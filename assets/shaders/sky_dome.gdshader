shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform vec3 zenith_color : source_color = vec3(0.06, 0.11, 0.24);
uniform vec3 mid_color : source_color = vec3(0.28, 0.30, 0.45);
uniform vec3 horizon_color : source_color = vec3(0.90, 0.54, 0.34);
uniform vec3 nadir_color : source_color = vec3(0.06, 0.07, 0.11);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.62);
uniform float star_intensity = 0.25;

varying vec3 v_dir;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	float h = d.y;
	vec3 col;
	if (h >= 0.0) {
		float t1 = pow(clamp(h, 0.0, 1.0), 0.45);
		float t2 = smoothstep(0.14, 0.86, h);
		col = mix(horizon_color, mid_color, t1);
		col = mix(col, zenith_color, t2);
	} else {
		col = mix(horizon_color * 0.62, nadir_color, smoothstep(0.0, -0.22, h));
	}

	// Rich cinematic Mie solar scattering & glowing sun disk
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(d, sdir), 0.0);
	col += sun_color * pow(sdot, 4.0) * 0.34;
	col += sun_color * pow(sdot, 24.0) * 0.65;
	col += vec3(1.0, 0.94, 0.82) * pow(sdot, 160.0) * 0.85;
	float sun_disk = smoothstep(0.9972, 0.9990, sdot);
	col = mix(col, vec3(1.0, 0.98, 0.92) * 1.48, sun_disk);

	// Layered high-altitude sunset cirrus streaks
	if (h > 0.025) {
		vec2 cuv = d.xz / (h + 0.22) * 1.7 + vec2(TIME * 0.004, 0.0);
		float c1 = vnoise(cuv * 2.1);
		float c2 = vnoise(cuv * 5.2 + vec2(3.7, 1.9));
		float cirrus = smoothstep(0.52, 0.84, c1 * 0.66 + c2 * 0.34) * smoothstep(0.025, 0.16, h) * (1.0 - smoothstep(0.58, 0.92, h));
		vec3 cirrus_col = mix(mid_color * 1.38, sun_color * 1.18, pow(sdot, 1.8) * 0.72 + 0.22);
		col = mix(col, cirrus_col, cirrus * 0.44);
	}

	// Atmospheric golden/twilight horizon glow band
	float mist = exp(-abs(h) * 12.0);
	col = mix(col, horizon_color * 1.08, mist * 0.28);

	if (h > 0.24 && star_intensity > 0.01) {
		vec2 suv = floor(d.xz / (h + 0.35) * 110.0);
		float r = hash21(suv);
		if (r > 0.994) {
			float tw = 0.7 + 0.3 * sin(TIME * 1.8 + r * 80.0);
			col += vec3(0.90, 0.94, 1.0) * smoothstep(0.24, 0.62, h) * star_intensity * tw;
		}
	}

	ALBEDO = col;
}
