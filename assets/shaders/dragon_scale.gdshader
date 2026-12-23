shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D scale_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color = vec3(1.0, 0.84, 0.58);
uniform float fire_glow = 0.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;
varying vec2 v_uv;
varying vec4 v_color;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = UV;
	v_color = COLOR;
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 l = normalize(sun_dir);

	vec3 sc = texture(scale_tex, v_uv * 2.8).rgb;
	float l_c = dot(sc, vec3(0.3, 0.6, 0.1));
	float l_x = dot(texture(scale_tex, v_uv * 2.8 + vec2(0.008, 0.0)).rgb, vec3(0.3, 0.6, 0.1));
	float l_y = dot(texture(scale_tex, v_uv * 2.8 + vec2(0.0, 0.008)).rgb, vec3(0.3, 0.6, 0.1));
	vec3 bump_n = normalize(n + vec3((l_c - l_x) * 2.4, (l_c - l_y) * 2.4, 0.0));

	float is_glow = 1.0 - smoothstep(0.05, 0.35, v_color.a);
	float is_horn = step(0.55, v_color.a) * (1.0 - step(0.85, v_color.a));

	// Gritty dark forest-green Skyrim dragon scales (toned down from vivid green)
	vec3 base_emerald = sc * mix(vec3(0.32, 0.56, 0.38), v_color.rgb * 0.92, 0.55);
	vec3 horn_col = v_color.rgb * (0.68 + 0.28 * l_c);
	vec3 base = mix(base_emerald, horn_col, is_horn);

	float ndl = max(dot(bump_n, l), 0.0);
	float hemi = 0.5 + 0.5 * bump_n.y;
	vec3 h = normalize(l + view_dir);
	float spec = pow(max(dot(bump_n, h), 0.0), 30.0) * (0.35 + l_c * 0.55);
	float rim = pow(1.0 - max(dot(bump_n, view_dir), 0.0), 2.6);

	vec3 lit = base * (vec3(0.24, 0.30, 0.33) * (0.65 + 0.45 * hemi) + sun_color * ndl * 0.88);
	lit += mix(vec3(0.22, 0.46, 0.28), sun_color, 0.55) * spec * 0.34;
	// Crisp cool moonlight/twilight Fresnel rim so dragon silhouette stands out sharply against night skies
	lit += mix(vec3(0.24, 0.48, 0.36), vec3(0.56, 0.74, 0.88), 0.55) * rim * 0.46;

	// Restrained warm fiery rim glow during fire breath (keeps scales dark emerald instead of washing yellow!)
	float fire_rim = pow(1.0 - max(dot(bump_n, view_dir), 0.0), 1.8);
	lit += vec3(0.95, 0.36, 0.05) * fire_glow * (0.14 + 0.36 * fire_rim) * (0.55 + l_c * 0.45);

	vec3 molten = vec3(1.0, 0.46, 0.06) * (1.05 + fire_glow * 1.15);
	ALBEDO = mix(lit, molten, is_glow);
}
