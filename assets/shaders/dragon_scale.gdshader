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
	// Strong micro-bump derivative from scale texture luminance so scales look rugged & tactile
	float l_c = dot(sc, vec3(0.3, 0.6, 0.1));
	float l_x = dot(texture(scale_tex, v_uv * 2.8 + vec2(0.008, 0.0)).rgb, vec3(0.3, 0.6, 0.1));
	float l_y = dot(texture(scale_tex, v_uv * 2.8 + vec2(0.0, 0.008)).rgb, vec3(0.3, 0.6, 0.1));
	vec3 bump_n = normalize(n + vec3((l_c - l_x) * 2.8, (l_c - l_y) * 2.8, 0.0));

	// Vertex colour controls: normal emerald scales vs dark obsidian spines/horns vs glowing nostrils (a < 0.3)
	float is_glow = 1.0 - smoothstep(0.05, 0.35, v_color.a);
	float is_horn = step(0.55, v_color.a) * (1.0 - step(0.85, v_color.a)); // alpha ~0.7 for weathered bone/obsidian horns & spines

	vec3 base_emerald = sc * mix(vec3(0.65, 1.05, 0.72), v_color.rgb * 1.45, 0.55);
	vec3 horn_col = v_color.rgb * (0.78 + 0.32 * l_c);
	vec3 base = mix(base_emerald, horn_col, is_horn);

	float ndl = max(dot(bump_n, l), 0.0);
	float hemi = 0.5 + 0.5 * bump_n.y;
	vec3 h = normalize(l + view_dir);
	float spec = pow(max(dot(bump_n, h), 0.0), 26.0) * (0.55 + l_c * 0.85);
	float rim = pow(1.0 - max(dot(bump_n, view_dir), 0.0), 2.8);

	vec3 lit = base * (vec3(0.24, 0.32, 0.36) * (0.65 + 0.5 * hemi) + sun_color * ndl * 1.05);
	lit += mix(vec3(0.38, 0.82, 0.44), sun_color, 0.55) * spec * 0.48;
	lit += vec3(0.22, 0.52, 0.34) * rim * 0.42;

	// Dynamic blazing firelight illuminating the dragon's own emerald scales & brow when breathing fire!
	float front_light = clamp(0.45 + 0.55 * (1.0 - max(dot(bump_n, view_dir), 0.0)), 0.0, 1.0);
	lit += vec3(1.0, 0.46, 0.08) * fire_glow * front_light * (0.55 + l_c * 0.65);

	// Glowing molten nostrils / throat embers
	vec3 molten = vec3(1.0, 0.48, 0.06) * (1.2 + fire_glow * 1.8);
	ALBEDO = mix(lit, molten, is_glow);
}
