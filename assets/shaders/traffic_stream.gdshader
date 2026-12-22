shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec3 headlight_color : source_color = vec3(1.0, 0.95, 0.82);
uniform vec3 taillight_color : source_color = vec3(1.0, 0.14, 0.08);
uniform float speed = 0.42;
uniform float density = 14.0;
uniform float fog_end = 2200.0;

varying vec2 v_uv;
varying vec3 v_world_pos;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	v_uv = UV;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x across road width (0..0.45 lane A, 0.55..1.0 lane B), UV.y along road length
	float lane_a = smoothstep(0.06, 0.14, v_uv.x) * (1.0 - smoothstep(0.36, 0.44, v_uv.x));
	float lane_b = smoothstep(0.56, 0.64, v_uv.x) * (1.0 - smoothstep(0.86, 0.94, v_uv.x));

	// Scrolling traffic packets in opposite directions
	float p_a = v_uv.y * density - TIME * speed * density;
	float p_b = v_uv.y * density + TIME * speed * 1.15 * density;

	float id_a = floor(p_a);
	float f_a = fract(p_a);
	float id_b = floor(p_b);
	float f_b = fract(p_b);

	float car_a = step(0.42, hash11(id_a * 1.37)) * exp(-pow((f_a - 0.5) * 9.5, 2.0));
	float car_b = step(0.42, hash11(id_b * 2.13 + 7.0)) * exp(-pow((f_b - 0.5) * 9.5, 2.0));

	// Dual lamp dots per car across lane width
	float dots_a = exp(-pow((v_uv.x - 0.20) * 26.0, 2.0)) + exp(-pow((v_uv.x - 0.30) * 26.0, 2.0));
	float dots_b = exp(-pow((v_uv.x - 0.70) * 26.0, 2.0)) + exp(-pow((v_uv.x - 0.80) * 26.0, 2.0));

	vec3 col = headlight_color * lane_a * car_a * (0.45 + dots_a * 1.2)
	         + taillight_color * lane_b * car_b * (0.55 + dots_b * 1.3);

	float dist = length(CAMERA_POSITION_WORLD - v_world_pos);
	float fade = 1.0 - smoothstep(fog_end * 0.45, fog_end, dist);
	float alpha = clamp((lane_a * car_a + lane_b * car_b) * 0.88 * fade, 0.0, 0.95);

	ALBEDO = col * 1.45;
	ALPHA = alpha;
}
