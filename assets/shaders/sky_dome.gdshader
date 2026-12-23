shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform vec3 zenith_color = vec3(0.05, 0.08, 0.18);
uniform vec3 mid_color = vec3(0.24, 0.23, 0.34);
uniform vec3 horizon_color = vec3(0.76, 0.46, 0.30);
uniform vec3 sun_dir = vec3(-0.6, 0.22, -0.75);
uniform vec3 sun_color = vec3(1.0, 0.82, 0.52);
uniform float star_strength = 0.25;
uniform float inferno_glow = 0.0;
uniform float aurora_strength = 0.0;
uniform float sun_strength = 1.0;
uniform float cloud_cover = 0.55;
uniform float storm_darkness = 0.0;
uniform float fog_band_strength = 0.38;
uniform float lightning_flash = 0.0;
uniform vec3 lightning_dir = vec3(0.18, 0.36, -0.91);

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

	// Dramatic sun disc & warm atmospheric bloom (softened under Aurora, fog or storm skies)
	vec3 sdir = normalize(sun_dir);
	float sd = max(dot(d, sdir), 0.0);
	float sun_vis = clamp(sun_strength * (1.0 - clamp(aurora_strength * 0.85, 0.0, 0.85)), 0.0, 1.0);
	col += sun_color * pow(sd, 8.0) * 0.32 * sun_vis;
	col += sun_color * pow(sd, 64.0) * 0.68 * sun_vis;
	col += vec3(1.0, 0.94, 0.80) * smoothstep(0.9985, 0.9996, sd) * 1.05 * sun_vis;

	// Layered billowing clouds (twilight, thick overcast London fog, brooding thunderheads, or snow deck)
	if (h > 0.01) {
		float drift = 0.008 + storm_darkness * 0.016;
		vec2 cuv = d.xz / (h + 0.22) * 1.35 + vec2(TIME * drift, -TIME * drift * 0.5);
		float c1 = fbm(cuv);
		float c2 = fbm(cuv * 2.1 + vec2(4.2, -2.7));
		float thresh_lo = mix(0.50, 0.22, clamp(cloud_cover, 0.0, 1.0));
		float thresh_hi = mix(0.80, 0.62, clamp(cloud_cover, 0.0, 1.0));
		float cloud_mask = smoothstep(thresh_lo, thresh_hi, c1 * 0.72 + c2 * 0.28);
		float horizon_fade = smoothstep(0.01, 0.12, h) * (1.0 - smoothstep(0.66, 0.98, h) * (1.0 - cloud_cover * 0.55));
		vec3 cloud_dark = mix(mid_color * (0.65 - storm_darkness * 0.28), zenith_color * (1.35 - storm_darkness * 0.35), smoothstep(0.10, 0.55, h));
		vec3 cloud_lit = mix(horizon_color * 1.12, sun_color * 0.92, pow(sd, 2.2) * sun_vis);
		cloud_lit = mix(cloud_lit, mid_color * 1.35, storm_darkness * 0.55);
		cloud_lit = mix(cloud_lit, vec3(0.96, 0.42, 0.12), clamp(inferno_glow * 0.55, 0.0, 0.55));
		vec3 cloud_col = mix(cloud_dark, cloud_lit, smoothstep(0.36, 0.76, c2) * (0.45 + 0.55 * pow(sd, 1.5) * sun_vis));

		// Electric sheet-lightning illuminating storm cloud underbellies during New York strikes
		if (lightning_flash > 0.005) {
			float ldot = max(dot(d, normalize(lightning_dir)), 0.0);
			float lglow = (0.35 + 0.65 * pow(ldot, 3.0)) * (0.45 + 0.55 * smoothstep(0.32, 0.78, c2));
			cloud_col += vec3(0.66, 0.84, 1.0) * lightning_flash * lglow * 1.85;
		}

		float cloud_opacity = aurora_strength > 0.1 ? 0.36 : mix(0.62, 0.92, clamp(cloud_cover, 0.0, 1.0));
		col = mix(col, cloud_col, cloud_mask * horizon_fade * cloud_opacity);
	}

	// Broad sky-dome electric flash wash on New York lightning spikes
	if (lightning_flash > 0.005) {
		float ldot = max(dot(d, normalize(lightning_dir)), 0.0);
		float sky_flash = (0.18 + 0.82 * pow(ldot, 2.2)) * smoothstep(-0.05, 0.25, h);
		col += vec3(0.60, 0.80, 1.0) * lightning_flash * sky_flash * 1.35;
	}

	// Animated shimmering Aurora Borealis ribbons (Reykjavik Nordic sky!)
	if (aurora_strength > 0.01 && h > 0.03) {
		float az = atan(d.x, -d.z);
		float w1 = 0.22 + 0.09 * sin(az * 2.4 + TIME * 0.28) + 0.05 * cos(az * 5.2 - TIME * 0.19);
		float w2 = 0.38 + 0.10 * cos(az * 1.9 - TIME * 0.22) + 0.05 * sin(az * 4.5 + TIME * 0.31);
		float b1 = exp(-abs(h - w1) * 14.0);
		float b2 = exp(-abs(h - w2) * 11.5);
		float rays = 0.45 + 0.55 * vnoise(vec2(az * 18.0 + TIME * 0.35, h * 4.0));
		float a_mask = clamp((b1 * 1.05 + b2 * 0.78) * rays * smoothstep(0.04, 0.14, h), 0.0, 1.0);
		vec3 aurora_green = vec3(0.08, 0.98, 0.54);
		vec3 aurora_teal = vec3(0.08, 0.82, 0.86);
		vec3 aurora_violet = vec3(0.56, 0.22, 0.88);
		vec3 a_col = mix(aurora_green, aurora_teal, smoothstep(0.18, 0.36, h));
		a_col = mix(a_col, aurora_violet, smoothstep(0.36, 0.56, h) * 0.70);
		col += a_col * a_mask * aurora_strength * 1.05;
	}

	// Soft misty horizon haze blending distant city silhouettes into fog / snow mist / twilight sky
	float mist_exp = mix(18.0, 8.5, clamp((fog_band_strength - 0.38) / 0.55, 0.0, 1.0));
	float mist = exp(-abs(h) * mist_exp);
	vec3 mist_col = mix(horizon_color * 0.92, vec3(0.86, 0.38, 0.16), inferno_glow * 0.45);
	col = mix(col, mist_col, clamp(mist * fog_band_strength, 0.0, 0.94));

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
