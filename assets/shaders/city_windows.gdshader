shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emit_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color = vec3(1.0, 0.78, 0.52);
uniform vec3 ambient_color = vec3(0.20, 0.25, 0.36);
uniform vec3 fog_color = vec3(0.42, 0.40, 0.48);
uniform vec3 street_uplight = vec3(1.0, 0.62, 0.26);
uniform float tex_scale = 0.032;
uniform float fog_start = 260.0;
uniform float fog_end = 1950.0;
uniform float fog_max = 0.90;
uniform float window_emit_boost = 0.95;
uniform vec3 window_tint = vec3(1.0, 1.0, 1.0);
uniform float lightning_flash = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_tint;
varying vec4 v_burn;

float n21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = n21(i);
	float b = n21(i + vec2(1.0, 0.0));
	float c = n21(i + vec2(0.0, 1.0));
	float d = n21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_tint = COLOR.rgb;
	v_burn = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 l = normalize(sun_dir);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);

	float is_roof = step(0.68, abs(n.y));
	float use_x = step(abs(n.x), abs(n.z));
	vec2 f_uv = vec2(mix(v_world_pos.z, v_world_pos.x, use_x), -v_world_pos.y) * tex_scale;
	f_uv.x += v_burn.g * 3.7;

	vec3 tex_alb = texture(albedo_tex, f_uv).rgb;
	vec3 tex_em = texture(emit_tex, f_uv).rgb;

	vec3 roof_col = vec3(0.14, 0.15, 0.18);
	vec3 base = mix(tex_alb * mix(vec3(1.0), v_tint * 1.65, 0.42), roof_col, is_roof);

	float ao = mix(0.46, 1.08, smoothstep(0.0, 58.0, v_world_pos.y));
	float ndl = max(dot(n, l), 0.0);
	float sky_hemi = 0.5 + 0.5 * n.y;
	vec3 lit = base * (ambient_color * (0.72 + 0.45 * sky_hemi) + sun_color * ndl * 0.92) * ao;

	float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 3.0);
	vec3 refl_col = mix(fog_color * 0.85, sun_color * 0.92, pow(max(dot(reflect(-view_dir, n), l), 0.0), 4.0));
	lit = mix(lit, refl_col, fres * (1.0 - is_roof) * 0.32);

	if (lightning_flash > 0.005) {
		lit += base * vec3(0.56, 0.78, 1.0) * lightning_flash * (0.35 + 0.65 * sky_hemi);
		lit += vec3(0.68, 0.86, 1.0) * fres * (1.0 - is_roof) * lightning_flash * 0.65;
	}

	float uplight = exp(-max(v_world_pos.y, 0.0) * 0.036) * (1.0 - is_roof);
	lit += street_uplight * uplight * 0.18;

	float burn = clamp(v_burn.r, 0.0, 1.0);
	float alive_win = (1.0 - burn * 0.90) * (1.0 - is_roof);
	lit += tex_em * window_tint * alive_win * window_emit_boost;

	if (burn > 0.01) {
		float fbm = vnoise(f_uv * 2.8) * 0.65 + vnoise(f_uv * 7.5 + vec2(0.0, TIME * 0.35)) * 0.35;
		float flick = 0.82 + 0.18 * sin(TIME * 9.5 + fbm * 12.0 + v_burn.g * 23.0);
		vec3 soot = vec3(0.04, 0.035, 0.035);
		lit = mix(lit, soot, clamp(burn * (0.72 + 0.25 * fbm), 0.0, 0.92));

		float win_lum = dot(tex_em, vec3(0.35, 0.35, 0.30));
		float blaze_mask = smoothstep(0.46, 0.84, fbm) * 0.55 + win_lum * 0.95;
		float active_fire = (1.0 - v_burn.b * 0.65) * burn;
		vec3 ember = mix(vec3(0.95, 0.24, 0.02), vec3(1.0, 0.76, 0.22), clamp(blaze_mask * flick, 0.0, 1.0));
		lit += ember * blaze_mask * active_fire * flick * 1.15;
	}

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start, 0.0) / max(fog_end - fog_start, 1.0));
	vec3 active_fog = fog_color + vec3(0.32, 0.44, 0.64) * lightning_flash * 0.55;
	ALBEDO = mix(lit, active_fog, clamp(fog_f * fog_max, 0.0, fog_max));
}
