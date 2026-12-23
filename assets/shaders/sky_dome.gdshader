shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform vec3 zenith_color = vec3(0.05, 0.08, 0.18);
uniform vec3 mid_color = vec3(0.24, 0.23, 0.34);
uniform vec3 horizon_color = vec3(0.76, 0.46, 0.30);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.75);
uniform vec3 sun_color = vec3(1.0, 0.82, 0.52);
uniform float star_strength = 0.25;
uniform float inferno_glow = 0.0;

varying vec3 v_dir;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.07 + vec2(13.4, 7.1);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	float h = clamp(d.y, -0.2, 1.0);

	vec3 col = mix(horizon_color, mid_color, smoothstep(-0.02, 0.24, h));
	col = mix(col, zenith_color, smoothstep(0.20, 0.78, h));

	// Dynamic burning-city molten amber haze hugging the horizon as destruction climbs
	float low_band = exp(-max(h, 0.0) * 6.0);
	col = mix(col, vec3(0.92, 0.32, 0.07), clamp(low_band * inferno_glow * 0.62, 0.0, 0.62));

	// Dramatic sun disc & warm atmospheric bloom (restrained so it never clips)
	vec3 sdir = normalize(sun_dir);
	float sd = max(dot(d, sdir), 0.0);
	col += sun_color * pow(sd, 8.0) * 0.32;
	col += sun_color * pow(sd, 64.0) * 0.68;
	col += vec3(1.0, 0.94, 0.80) * smoothstep(0.9985, 0.9996, sd) * 1.05;

	// Layered twilight billowing clouds (lit warm amber/copper underneath, cool slate/indigo on top!)
	if (h > 0.02) {
		vec2 cuv = d.xz / (h + 0.22) * 1.35 + vec2(TIME * 0.008, -TIME * 0.004);
		float c1 = fbm(cuv);
		float c2 = fbm(cuv * 2.1 + vec2(4.2, -2.7));
		float cloud_mask = smoothstep(0.46, 0.78, c1 * 0.72 + c2 * 0.28);
		float horizon_fade = smoothstep(0.02, 0.14, h) * (1.0 - smoothstep(0.62, 0.95, h));
		vec3 cloud_dark = mix(mid_color * 0.65, zenith_color * 1.35, smoothstep(0.10, 0.55, h));
		vec3 cloud_lit = mix(horizon_color * 1.15, sun_color * 0.92, pow(sd, 2.2));
		cloud_lit = mix(cloud_lit, vec3(0.96, 0.42, 0.12), clamp(inferno_glow * 0.55, 0.0, 0.55));
		vec3 cloud_col = mix(cloud_dark, cloud_lit, smoothstep(0.38, 0.76, c2) * (0.45 + 0.55 * pow(sd, 1.5)));
		col = mix(col, cloud_col, cloud_mask * horizon_fade * 0.68);
	}

	// Soft misty horizon haze blending distant city silhouettes into the twilight sky
	float mist = exp(-abs(h) * 18.0);
	vec3 mist_col = mix(horizon_color * 0.85, vec3(0.86, 0.38, 0.16), inferno_glow * 0.45);
	col = mix(col, mist_col, mist * 0.38);

	// Subtle crisp twilight stars near zenith
	if (star_strength > 0.01 && h > 0.16) {
		vec2 suv = floor(d.xz / max(h, 0.14) * 95.0);
		float st = hash21(suv);
		if (st > 0.993) {
			float tw = 0.6 + 0.4 * sin(TIME * 2.2 + st * 90.0);
			col += vec3(0.90, 0.94, 1.0) * smoothstep(0.16, 0.55, h) * star_strength * tw * 0.85;
		}
	}

	ALBEDO = col;
}
