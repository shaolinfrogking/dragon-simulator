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

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	float h = clamp(d.y, -0.2, 1.0);

	vec3 col = mix(horizon_color, mid_color, smoothstep(-0.02, 0.24, h));
	col = mix(col, zenith_color, smoothstep(0.20, 0.78, h));

	// Dynamic burning-city molten amber haze hugging the horizon as destruction climbs
	float low_band = exp(-max(h, 0.0) * 6.5);
	col = mix(col, vec3(0.95, 0.32, 0.07), clamp(low_band * inferno_glow * 0.65, 0.0, 0.65));

	// Dramatic sun disc & warm atmospheric bloom
	vec3 sdir = normalize(sun_dir);
	float sd = max(dot(d, sdir), 0.0);
	col += sun_color * pow(sd, 9.0) * 0.36;
	col += sun_color * pow(sd, 72.0) * 0.90;
	col += vec3(1.0, 0.97, 0.88) * smoothstep(0.9985, 0.9996, sd) * 1.45;

	// Subtle crisp twilight stars near zenith
	if (star_strength > 0.01 && h > 0.14) {
		vec2 suv = floor(d.xz / max(h, 0.12) * 95.0);
		float st = hash21(suv);
		if (st > 0.993) {
			float tw = 0.6 + 0.4 * sin(TIME * 2.2 + st * 90.0);
			col += vec3(0.90, 0.94, 1.0) * smoothstep(0.14, 0.55, h) * star_strength * tw * 0.9;
		}
	}

	ALBEDO = col;
}
