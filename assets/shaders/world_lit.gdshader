shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 base_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 sun_dir = vec3(-0.6, 0.35, -0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.84, 0.64);
uniform vec3 ambient_color : source_color = vec3(0.28, 0.33, 0.44);
uniform vec3 fog_color : source_color = vec3(0.76, 0.56, 0.44);
uniform float fog_start = 420.0;
uniform float fog_end = 2700.0;
uniform float rim_strength = 0.18;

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

	// Procedural photographic micro-grain / stone & concrete weathering
	vec2 gp = abs(n.y) > 0.6 ? v_world_pos.xz : vec2(v_world_pos.x + v_world_pos.z, v_world_pos.y);
	float grain = (hash21(floor(gp * 0.45)) - 0.5) * 0.065;
	float course = sin(v_world_pos.y * 1.45) * 0.025 * (1.0 - abs(n.y));
	vec3 albedo = clamp(base_color * v_color.rgb + vec3(grain + course), 0.0, 1.0);

	// Ground contact ambient occlusion for realistic grounded architecture
	float ground_ao = clamp(0.68 + smoothstep(0.0, 26.0, v_world_pos.y) * 0.32, 0.68, 1.0);

	// Realistic directional sun + hemisphere sky/ground bounce
	float ndl = max(dot(n, s), 0.0);
	float wrap = clamp(dot(n, s) * 0.35 + 0.65, 0.0, 1.0);
	float hemi = n.y * 0.5 + 0.5;
	vec3 sky_bounce = mix(ambient_color * 0.58, ambient_color * 1.22, hemi);

	// Subtle specular sheen (metallic/glass/polished stone feel)
	vec3 hvec = normalize(s + view_dir);
	float spec = pow(max(dot(n, hvec), 0.0), 28.0) * 0.16;
	float fres = pow(1.0 - max(dot(n, view_dir), 0.0), 4.0) * rim_strength;

	vec3 lit = albedo * (sky_bounce + sun_color * (ndl * 0.85 + wrap * 0.18)) * ground_ao;
	lit += sun_color * spec + mix(ambient_color, fog_color, 0.55) * fres;

	// Vertex alpha < 0.95 encodes self-illumination (clock faces, torches, beacons, pagoda glow)
	float emissive = 1.0 - clamp(v_color.a, 0.0, 1.0);
	vec3 col = mix(lit, base_color * v_color.rgb * 1.38, emissive);

	// Realistic exponential Rayleigh aerial perspective fog
	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fog_f = 1.0 - exp(-max(dist - fog_start * 0.45, 0.0) / max(fog_end * 0.52, 1.0));
	float height_damp = clamp(1.0 - max(v_world_pos.y - 45.0, 0.0) / 560.0, 0.28, 1.0);
	col = mix(col, fog_color, clamp(fog_f * height_damp * 0.92, 0.0, 0.92));

	ALBEDO = col;
}
