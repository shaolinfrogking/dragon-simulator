shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform vec3 zenith_color : source_color = vec3(0.08, 0.14, 0.26);
uniform vec3 mid_color : source_color = vec3(0.28, 0.34, 0.46);
uniform vec3 horizon_color : source_color = vec3(0.84, 0.56, 0.38);
uniform vec3 nadir_color : source_color = vec3(0.08, 0.09, 0.12);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.76);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.66);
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
		// Smooth realistic Rayleigh atmosphere gradient
		float t1 = pow(clamp(h, 0.0, 1.0), 0.48);
		float t2 = smoothstep(0.16, 0.88, h);
		col = mix(horizon_color, mid_color, t1);
		col = mix(col, zenith_color, t2);
	} else {
		col = mix(horizon_color * 0.65, nadir_color, smoothstep(0.0, -0.22, h));
	}

	// Mie forward-scattering solar glow
	vec3 sdir = normalize(sun_dir);
	float sdot = max(dot(d, sdir), 0.0);
	col += sun_color * pow(sdot, 5.0) * 0.26;
	col += sun_color * pow(sdot, 36.0) * 0.55;
	float sun_disk = smoothstep(0.9978, 0.9992, sdot);
	col = mix(col, vec3(1.0, 0.97, 0.90) * 1.35, sun_disk);

	// Subtle photorealistic high-altitude cirrus cloud wisps
	if (h > 0.03) {
		vec2 cuv = d.xz / (h + 0.22) * 1.8 + vec2(TIME * 0.004, 0.0);
		float c1 = vnoise(cuv * 2.2);
		float c2 = vnoise(cuv * 5.1 + vec2(3.7, 1.9));
		float cirrus = smoothstep(0.56, 0.86, c1 * 0.68 + c2 * 0.32) * smoothstep(0.03, 0.18, h) * (1.0 - smoothstep(0.55, 0.92, h));
		vec3 cirrus_col = mix(mid_color * 1.35, sun_color * 1.08, pow(sdot, 2.0) * 0.65 + 0.25);
		col = mix(col, cirrus_col, cirrus * 0.38);
	}

	// Atmospheric horizon mist band
	float mist = exp(-abs(h) * 14.0);
	col = mix(col, horizon_color * 1.02, mist * 0.22);

	// Faint twilight stars only near dark zenith
	if (h > 0.25 && star_intensity > 0.01) {
		vec2 suv = floor(d.xz / (h + 0.35) * 110.0);
		float r = hash21(suv);
		if (r > 0.994) {
			float tw = 0.7 + 0.3 * sin(TIME * 1.8 + r * 80.0);
			col += vec3(0.88, 0.92, 1.0) * smoothstep(0.25, 0.65, h) * star_intensity * tw;
		}
	}

	ALBEDO = col;
}
