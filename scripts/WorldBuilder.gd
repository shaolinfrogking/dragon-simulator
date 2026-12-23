class_name WorldBuilder
extends RefCounted
## Shared procedural geometry, textured MultiMesh city skylines (with per-instance burn/collapse custom data),
## ACES Filmic + Bloom WorldEnvironment, wet-asphalt urban ground, choppy normal-mapped water, traffic,
## street lamps, parks, boats and 3D fly-through clouds.

class MeshBuilder:
	var st: SurfaceTool

	func _init() -> void:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		if n.length_squared() < 0.0001:
			n = Vector3.UP
		st.set_color(col); st.set_normal(n); st.add_vertex(a)
		st.set_color(col); st.set_normal(n); st.add_vertex(b)
		st.set_color(col); st.set_normal(n); st.add_vertex(c)

	func _tri_smooth(a: Vector3, na: Vector3, b: Vector3, nb: Vector3, c: Vector3, nc: Vector3, col: Color) -> void:
		st.set_color(col); st.set_normal(na); st.add_vertex(a)
		st.set_color(col); st.set_normal(nb); st.add_vertex(b)
		st.set_color(col); st.set_normal(nc); st.add_vertex(c)

	func add_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		_tri(a, b, c, col)
		_tri(a, c, d, col)

	func add_box(center: Vector3, size: Vector3, col: Color, rot_y: float = 0.0) -> void:
		var xf := Transform3D(Basis(Vector3.UP, rot_y), center)
		add_box_xform(xf, size, col)

	func add_box_xform(xf: Transform3D, size: Vector3, col: Color) -> void:
		var hx := size.x * 0.5
		var hy := size.y * 0.5
		var hz := size.z * 0.5
		var p0 := xf * Vector3(-hx, -hy,  hz)
		var p1 := xf * Vector3( hx, -hy,  hz)
		var p2 := xf * Vector3( hx,  hy,  hz)
		var p3 := xf * Vector3(-hx,  hy,  hz)
		var p4 := xf * Vector3(-hx, -hy, -hz)
		var p5 := xf * Vector3( hx, -hy, -hz)
		var p6 := xf * Vector3( hx,  hy, -hz)
		var p7 := xf * Vector3(-hx,  hy, -hz)
		add_quad(p0, p1, p2, p3, col)
		add_quad(p5, p4, p7, p6, col)
		add_quad(p1, p5, p6, p2, col)
		add_quad(p4, p0, p3, p7, col)
		add_quad(p3, p2, p6, p7, col)
		add_quad(p4, p5, p1, p0, col)

	func add_cylinder(base_center: Vector3, r_bot: float, r_top: float, height: float, segs: int, col: Color) -> void:
		var top_center := base_center + Vector3(0.0, height, 0.0)
		for i in segs:
			var a0 := TAU * float(i) / float(segs)
			var a1 := TAU * float(i + 1) / float(segs)
			var n0 := Vector3(cos(a0), 0.0, sin(a0))
			var n1 := Vector3(cos(a1), 0.0, sin(a1))
			var b0 := base_center + n0 * r_bot
			var b1 := base_center + n1 * r_bot
			var t0 := top_center + n0 * r_top
			var t1 := top_center + n1 * r_top
			_tri_smooth(b0, n0, b1, n1, t1, n1, col)
			_tri_smooth(b0, n0, t1, n1, t0, n0, col)
			if r_top > 0.01:
				_tri(top_center, t0, t1, col)
			if r_bot > 0.01:
				_tri(base_center, b1, b0, col)

	func add_cone(base_center: Vector3, r_bot: float, height: float, segs: int, col: Color) -> void:
		var apex := base_center + Vector3(0.0, height, 0.0)
		for i in segs:
			var a0 := TAU * float(i) / float(segs)
			var a1 := TAU * float(i + 1) / float(segs)
			var b0 := base_center + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
			var b1 := base_center + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
			_tri(b0, b1, apex, col)
			_tri(base_center, b1, b0, col)

	func add_pyramid(base_center: Vector3, width: float, depth: float, height: float, col: Color, rot_y: float = 0.0) -> void:
		var xf := Transform3D(Basis(Vector3.UP, rot_y), base_center)
		var hx := width * 0.5
		var hz := depth * 0.5
		var b0 := xf * Vector3(-hx, 0.0,  hz)
		var b1 := xf * Vector3( hx, 0.0,  hz)
		var b2 := xf * Vector3( hx, 0.0, -hz)
		var b3 := xf * Vector3(-hx, 0.0, -hz)
		var apex := xf * Vector3(0.0, height, 0.0)
		_tri(b0, b1, apex, col)
		_tri(b1, b2, apex, col)
		_tri(b2, b3, apex, col)
		_tri(b3, b0, apex, col)

	func add_beam(p1: Vector3, p2: Vector3, radius: float, col: Color) -> void:
		var dir := p2 - p1
		var length := dir.length()
		if length < 0.001:
			return
		var mid := (p1 + p2) * 0.5
		var up := dir / length
		var ref := Vector3.RIGHT if absf(up.y) > 0.92 else Vector3.UP
		var right := up.cross(ref).normalized()
		var fwd := right.cross(up).normalized()
		var basis := Basis(right, up, fwd)
		add_box_xform(Transform3D(basis, mid), Vector3(radius * 2.0, length, radius * 2.0), col)

	func add_sphere(center: Vector3, radius: float, rings: int, segs: int, col: Color, scale_vec: Vector3 = Vector3.ONE) -> void:
		for r in rings:
			var v0 := PI * float(r) / float(rings)
			var v1 := PI * float(r + 1) / float(rings)
			var y0 := cos(v0) * radius * scale_vec.y
			var y1 := cos(v1) * radius * scale_vec.y
			var sr0 := sin(v0) * radius
			var sr1 := sin(v1) * radius
			for s in segs:
				var u0 := TAU * float(s) / float(segs)
				var u1 := TAU * float(s + 1) / float(segs)
				var p00 := center + Vector3(cos(u0) * sr0 * scale_vec.x, y0, sin(u0) * sr0 * scale_vec.z)
				var p10 := center + Vector3(cos(u1) * sr0 * scale_vec.x, y0, sin(u1) * sr0 * scale_vec.z)
				var p01 := center + Vector3(cos(u0) * sr1 * scale_vec.x, y1, sin(u0) * sr1 * scale_vec.z)
				var p11 := center + Vector3(cos(u1) * sr1 * scale_vec.x, y1, sin(u1) * sr1 * scale_vec.z)
				if r > 0:
					_tri(p00, p10, p11, col)
				if r < rings - 1:
					_tri(p00, p11, p01, col)

	func commit() -> ArrayMesh:
		return st.commit()

static func make_world_environment() -> WorldEnvironment:
	var env := Environment.new()
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.tonemap_white = 1.25
	env.glow_enabled = true
	env.glow_bloom = 0.035
	env.glow_intensity = 0.18
	env.glow_strength = 0.44
	env.glow_hdr_threshold = 1.68
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.name = "CinematicWorldEnv"
	we.environment = env
	return we

static func make_world_material(theme: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world_lit.gdshader")
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.80, 0.54)))
	mat.set_shader_parameter("ambient_color", theme.get("ambient_color", Color(0.22, 0.26, 0.36)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.42, 0.40, 0.48)))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 260.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 1950.0))
	mat.set_shader_parameter("fog_max", theme.get("fog_max", 0.90))
	return mat

static func make_urban_ground_slab(center: Vector3, size: Vector2, theme: Dictionary, block_size: float = 76.0, _road_w: float = 14.0) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/urban_ground.gdshader")
	mat.set_shader_parameter("road_tex", load("res://assets/textures/asphalt_road.png"))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.42, 0.40, 0.48)))
	mat.set_shader_parameter("street_glow_color", theme.get("street_glow", Color(1.0, 0.66, 0.28)))
	mat.set_shader_parameter("road_tint", theme.get("road_tint", Color(0.82, 0.84, 0.90)))
	mat.set_shader_parameter("block_size", block_size)
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 240.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 1850.0))
	mat.set_shader_parameter("fog_max", theme.get("fog_max", 0.92))
	mat.set_shader_parameter("wet_sheen", theme.get("wet_sheen", 0.36))
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = center
	mi.material_override = mat
	return mi

static func make_traffic_strip(p1: Vector3, p2: Vector3, width: float, speed_val: float = 0.42) -> MeshInstance3D:
	var dir := p2 - p1
	var length := dir.length()
	var mid := (p1 + p2) * 0.5
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/traffic_stream.gdshader")
	mat.set_shader_parameter("speed", speed_val)
	mat.set_shader_parameter("density", maxf(length / 46.0, 4.0))
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = mid
	mi.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
	return mi

static func make_street_lamps_multimesh(positions: Array, theme: Dictionary) -> Node3D:
	var container := Node3D.new()
	container.name = "StreetLamps"
	if positions.is_empty():
		return container

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.16
	pole_mesh.bottom_radius = 0.24
	pole_mesh.height = 8.5
	pole_mesh.radial_segments = 5

	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.72
	bulb_mesh.height = 1.1
	bulb_mesh.radial_segments = 6
	bulb_mesh.rings = 4

	var mm_pole := MultiMesh.new()
	mm_pole.transform_format = MultiMesh.TRANSFORM_3D
	mm_pole.use_colors = true
	mm_pole.mesh = pole_mesh
	mm_pole.instance_count = positions.size()

	var mm_bulb := MultiMesh.new()
	mm_bulb.transform_format = MultiMesh.TRANSFORM_3D
	mm_bulb.use_colors = true
	mm_bulb.mesh = bulb_mesh
	mm_bulb.instance_count = positions.size()

	var bulb_col: Color = theme.get("lamp_color", Color(1.0, 0.80, 0.42, 0.0))
	for i in positions.size():
		var p: Vector3 = positions[i]
		mm_pole.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(0.0, 4.25, 0.0)))
		mm_pole.set_instance_color(i, Color(0.14, 0.15, 0.18, 1.0))
		mm_bulb.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3(0.0, 8.7, 0.0)))
		mm_bulb.set_instance_color(i, bulb_col)

	var mat := make_world_material(theme)
	var mmi_p := MultiMeshInstance3D.new()
	mmi_p.multimesh = mm_pole
	mmi_p.material_override = mat
	container.add_child(mmi_p)

	var mmi_b := MultiMeshInstance3D.new()
	mmi_b.multimesh = mm_bulb
	mmi_b.material_override = mat
	container.add_child(mmi_b)
	return container

static func make_trees_multimesh(specs: Array, theme: Dictionary) -> Node3D:
	var container := Node3D.new()
	container.name = "ParkTrees"
	if specs.is_empty():
		return container

	var trunk_m := CylinderMesh.new()
	trunk_m.top_radius = 0.45
	trunk_m.bottom_radius = 0.72
	trunk_m.height = 5.5
	trunk_m.radial_segments = 5

	var crown_m := SphereMesh.new()
	crown_m.radius = 4.2
	crown_m.height = 6.8
	crown_m.radial_segments = 8
	crown_m.rings = 5

	var mm_t := MultiMesh.new()
	mm_t.transform_format = MultiMesh.TRANSFORM_3D
	mm_t.use_colors = true
	mm_t.mesh = trunk_m
	mm_t.instance_count = specs.size()

	var mm_c := MultiMesh.new()
	mm_c.transform_format = MultiMesh.TRANSFORM_3D
	mm_c.use_colors = true
	mm_c.mesh = crown_m
	mm_c.instance_count = specs.size()

	for i in specs.size():
		var s: Dictionary = specs[i]
		var p: Vector3 = s["pos"]
		var sc: float = s.get("scale", 1.0)
		mm_t.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p + Vector3(0.0, 2.75 * sc, 0.0)))
		mm_t.set_instance_color(i, Color(0.22, 0.16, 0.11, 1.0))
		mm_c.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc * 0.88, sc)), p + Vector3(0.0, 6.8 * sc, 0.0)))
		mm_c.set_instance_color(i, s.get("color", Color(0.14, 0.28, 0.14, 1.0)))

	var mat := make_world_material(theme)
	var mmi_t := MultiMeshInstance3D.new()
	mmi_t.multimesh = mm_t
	mmi_t.material_override = mat
	container.add_child(mmi_t)

	var mmi_c := MultiMeshInstance3D.new()
	mmi_c.multimesh = mm_c
	mmi_c.material_override = mat
	container.add_child(mmi_c)
	return container

static func make_boat(hull_col: Color, theme: Dictionary) -> Node3D:
	var node := Node3D.new()
	var mb := MeshBuilder.new()
	mb.add_box(Vector3(0.0, 1.4, 0.0), Vector3(7.0, 2.8, 22.0), hull_col)
	mb.add_pyramid(Vector3(0.0, 0.1, 11.0), 7.0, 6.5, 2.6, hull_col, 0.0)
	mb.add_box(Vector3(0.0, 3.8, -1.5), Vector3(5.6, 2.4, 14.0), Color(0.84, 0.86, 0.88, 1.0))
	mb.add_box(Vector3(0.0, 3.9, -1.5), Vector3(5.9, 1.0, 11.5), Color(1.0, 0.84, 0.50, 0.05))
	mb.add_box(Vector3(-2.6, 0.25, -18.0), Vector3(1.4, 0.18, 16.0), Color(0.76, 0.82, 0.88, 0.35), -0.18)
	mb.add_box(Vector3( 2.6, 0.25, -18.0), Vector3(1.4, 0.18, 16.0), Color(0.76, 0.82, 0.88, 0.35),  0.18)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit()
	mi.material_override = make_world_material(theme)
	node.add_child(mi)
	return node

static func make_sky_dome(theme: Dictionary) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 2500.0
	sphere.height = 5000.0
	sphere.radial_segments = 24
	sphere.rings = 14
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/sky_dome.gdshader")
	mat.set_shader_parameter("zenith_color", theme.get("zenith_color", Color(0.05, 0.08, 0.18)))
	mat.set_shader_parameter("mid_color", theme.get("mid_color", Color(0.24, 0.24, 0.35)))
	mat.set_shader_parameter("horizon_color", theme.get("horizon_color", Color(0.76, 0.46, 0.32)))
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.20, -0.76)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.82, 0.52)))
	mat.set_shader_parameter("star_strength", theme.get("star_intensity", 0.28))
	mat.set_shader_parameter("aurora_strength", theme.get("aurora_strength", 0.0))
	mat.set_shader_parameter("sun_strength", theme.get("sun_strength", 1.0))
	mat.set_shader_parameter("cloud_cover", theme.get("cloud_cover", 0.55))
	mat.set_shader_parameter("storm_darkness", theme.get("storm_darkness", 0.0))
	mat.set_shader_parameter("fog_band_strength", theme.get("fog_band_strength", 0.38))
	var mi := MeshInstance3D.new()
	mi.name = "SkyDome"
	mi.mesh = sphere
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func make_water_plane(size: Vector2, y: float, theme: Dictionary) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/water_shimmer.gdshader")
	mat.set_shader_parameter("water_normal", load("res://assets/textures/water_normal.png"))
	mat.set_shader_parameter("deep_color", theme.get("water_deep", Color(0.03, 0.06, 0.12)))
	mat.set_shader_parameter("reflect_color", theme.get("water_reflect", Color(0.46, 0.42, 0.48)))
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.20, -0.76)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.76, 0.46)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.42, 0.40, 0.48)))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 260.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 1950.0))
	mat.set_shader_parameter("fog_max", theme.get("fog_max", 0.90))
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.position = Vector3(0.0, y, 0.0)
	mi.material_override = mat
	return mi

static func make_city_multimesh(blocks: Array, theme: Dictionary) -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = blocks.size()

	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var sz: Vector3 = b["size"]
		var pos: Vector3 = b["pos"]
		var ry: float = b.get("rot_y", 0.0)
		var basis := Basis(Vector3.UP, ry).scaled(sz)
		mm.set_instance_transform(i, Transform3D(basis, pos + Vector3(0.0, sz.y * 0.5, 0.0)))
		mm.set_instance_color(i, b.get("color", Color(0.68, 0.70, 0.76)))
		mm.set_instance_custom_data(i, Color(0.0, float(i % 19) / 19.0, 0.0, 0.0))

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/city_windows.gdshader")
	mat.set_shader_parameter("albedo_tex", load(theme.get("albedo_tex", "res://assets/textures/glass_tower_albedo.png")))
	mat.set_shader_parameter("emit_tex", load(theme.get("emit_tex", "res://assets/textures/glass_tower_emit.png")))
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.80, 0.54)))
	mat.set_shader_parameter("ambient_color", theme.get("ambient_color", Color(0.22, 0.27, 0.38)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.42, 0.40, 0.48)))
	mat.set_shader_parameter("street_uplight", theme.get("street_glow", Color(1.0, 0.64, 0.28)))
	mat.set_shader_parameter("tex_scale", theme.get("tex_scale", 0.028))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 260.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 1950.0))
	mat.set_shader_parameter("fog_max", theme.get("fog_max", 0.90))
	mat.set_shader_parameter("window_emit_boost", theme.get("window_emit_boost", 0.95))
	mat.set_shader_parameter("window_tint", theme.get("window_tint", Color(1.0, 1.0, 1.0)))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CitySkylineMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi

static func make_clouds_multimesh(seed_val: int, count: int, min_y: float, max_y: float, spread: float, theme: Dictionary) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 1.25
	puff.radial_segments = 12
	puff.rings = 7

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	var puffs_per := 5
	mm.instance_count = count * puffs_per

	var idx := 0
	for i in count:
		var cx := rng.randf_range(-spread, spread)
		var cz := rng.randf_range(-spread, spread)
		var cy := rng.randf_range(min_y, max_y)
		var base_r := rng.randf_range(38.0, 82.0)
		var rot_y := rng.randf_range(0.0, TAU)
		for p in puffs_per:
			var ang := float(p) * (TAU / float(puffs_per)) + rng.randf_range(-0.35, 0.35)
			var dist := 0.0 if p == 0 else base_r * rng.randf_range(0.45, 0.95)
			var ox := cos(ang) * dist
			var oz := sin(ang) * dist
			var oy := rng.randf_range(-6.0, 12.0) if p > 0 else rng.randf_range(4.0, 14.0)
			var rx := base_r * rng.randf_range(0.55, 1.08)
			var ry := base_r * rng.randf_range(0.22, 0.42)
			var rz := base_r * rng.randf_range(0.52, 1.02)
			var basis := Basis(Vector3.UP, rot_y).scaled(Vector3(rx, ry, rz))
			mm.set_instance_transform(idx, Transform3D(basis, Vector3(cx + ox, cy + oy, cz + oz)))
			idx += 1

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/cloud_puff.gdshader")
	mat.set_shader_parameter("top_color", theme.get("cloud_top", Color(0.86, 0.78, 0.74)))
	mat.set_shader_parameter("bottom_color", theme.get("cloud_bottom", Color(0.28, 0.28, 0.38)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.42, 0.40, 0.48)))
	mat.set_shader_parameter("opacity", theme.get("cloud_alpha", 0.52))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CloudsMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi

static func make_explosion_flash(pos: Vector3) -> MeshInstance3D:
	var sp := SphereMesh.new()
	sp.radius = 8.0
	sp.height = 16.0
	sp.radial_segments = 12
	sp.rings = 8
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/roar_shockwave.gdshader")
	mat.set_shader_parameter("wave_color", Color(1.0, 0.52, 0.10))
	mat.set_shader_parameter("alpha_strength", 0.95)
	var mi := MeshInstance3D.new()
	mi.mesh = sp
	mi.material_override = mat
	mi.position = pos
	return mi
