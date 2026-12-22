class_name WorldBuilder
extends RefCounted
## Shared procedural geometry, MultiMesh batching, sky, water, cloud and gameplay prop builders.
## All materials use custom lightweight unshaded GLSL shaders (zero StandardMaterial3D PBR overhead).

class MeshBuilder:
	var st: SurfaceTool

	func _init() -> void:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		if n.length_squared() < 0.0001:
			n = Vector3.UP
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(a)
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(b)
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(c)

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
		# Front (+Z), Back (-Z), Right (+X), Left (-X), Top (+Y), Bottom (-Y)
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
			var c0 := cos(a0)
			var s0 := sin(a0)
			var c1 := cos(a1)
			var s1 := sin(a1)
			var b0 := base_center + Vector3(c0 * r_bot, 0.0, s0 * r_bot)
			var b1 := base_center + Vector3(c1 * r_bot, 0.0, s1 * r_bot)
			var t0 := top_center + Vector3(c0 * r_top, 0.0, s0 * r_top)
			var t1 := top_center + Vector3(c1 * r_top, 0.0, s1 * r_top)
			add_quad(b0, b1, t1, t0, col)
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

static func make_world_material(theme: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world_lit.gdshader")
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.84, 0.62)))
	mat.set_shader_parameter("ambient_color", theme.get("ambient_color", Color(0.32, 0.34, 0.48)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.88, 0.52, 0.34)))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 460.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 2800.0))
	return mat

static func make_sky_dome(theme: Dictionary) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 3400.0
	sphere.height = 6800.0
	sphere.radial_segments = 24
	sphere.rings = 14
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/sky_dome.gdshader")
	mat.set_shader_parameter("zenith_color", theme.get("zenith_color", Color(0.09, 0.11, 0.28)))
	mat.set_shader_parameter("mid_color", theme.get("mid_color", Color(0.34, 0.22, 0.42)))
	mat.set_shader_parameter("horizon_color", theme.get("horizon_color", Color(0.96, 0.52, 0.26)))
	mat.set_shader_parameter("nadir_color", theme.get("nadir_color", Color(0.08, 0.07, 0.14)))
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.24, -0.76)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.88, 0.62)))
	mat.set_shader_parameter("star_intensity", theme.get("star_intensity", 0.45))
	var mi := MeshInstance3D.new()
	mi.name = "SkyDome"
	mi.mesh = sphere
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func make_water_plane(size: Vector2, y: float, theme: Dictionary) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 1
	plane.subdivide_depth = 1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/water_shimmer.gdshader")
	mat.set_shader_parameter("deep_color", theme.get("water_deep", Color(0.06, 0.14, 0.24)))
	mat.set_shader_parameter("shallow_color", theme.get("water_shallow", Color(0.16, 0.30, 0.44)))
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.24, -0.76)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.78, 0.45)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.88, 0.52, 0.34)))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 460.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 2800.0))
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = plane
	mi.position = Vector3(0.0, y, 0.0)
	mi.material_override = mat
	return mi

static func make_city_multimesh(blocks: Array, theme: Dictionary) -> MultiMeshInstance3D:
	## blocks: Array of { "pos": Vector3, "size": Vector3, "rot_y": float, "color": Color }
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = blocks.size()

	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var sz: Vector3 = b["size"]
		var pos: Vector3 = b["pos"]
		var ry: float = b.get("rot_y", 0.0)
		var basis := Basis(Vector3.UP, ry).scaled(sz)
		mm.set_instance_transform(i, Transform3D(basis, pos + Vector3(0.0, sz.y * 0.5, 0.0)))
		mm.set_instance_color(i, b.get("color", Color(0.32, 0.35, 0.44)))

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/city_windows.gdshader")
	mat.set_shader_parameter("sun_dir", theme.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	mat.set_shader_parameter("sun_color", theme.get("sun_color", Color(1.0, 0.84, 0.62)))
	mat.set_shader_parameter("ambient_color", theme.get("ambient_color", Color(0.24, 0.26, 0.42)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.88, 0.52, 0.34)))
	mat.set_shader_parameter("window_color_a", theme.get("window_a", Color(1.0, 0.84, 0.48)))
	mat.set_shader_parameter("window_color_b", theme.get("window_b", Color(0.72, 0.90, 1.0)))
	mat.set_shader_parameter("window_density", theme.get("window_density", 0.52))
	mat.set_shader_parameter("fog_start", theme.get("fog_start", 420.0))
	mat.set_shader_parameter("fog_end", theme.get("fog_end", 2600.0))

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
	puff.height = 1.2
	puff.radial_segments = 10
	puff.rings = 6

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	mm.instance_count = count * 3

	var idx := 0
	for i in count:
		var cx := rng.randf_range(-spread, spread)
		var cz := rng.randf_range(-spread, spread)
		var cy := rng.randf_range(min_y, max_y)
		var main_r := rng.randf_range(38.0, 82.0)
		for sub in 3:
			var ox := rng.randf_range(-main_r * 0.7, main_r * 0.7) if sub > 0 else 0.0
			var oz := rng.randf_range(-main_r * 0.5, main_r * 0.5) if sub > 0 else 0.0
			var oy := rng.randf_range(-8.0, 10.0) if sub > 0 else 0.0
			var s := main_r * (1.0 if sub == 0 else rng.randf_range(0.55, 0.85))
			var basis := Basis.IDENTITY.scaled(Vector3(s * 1.45, s * 0.42, s * 1.05))
			mm.set_instance_transform(idx, Transform3D(basis, Vector3(cx + ox, cy + oy, cz + oz)))
			idx += 1

	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/cloud_puff.gdshader")
	mat.set_shader_parameter("top_color", theme.get("cloud_top", Color(1.0, 0.94, 0.86)))
	mat.set_shader_parameter("bottom_color", theme.get("cloud_bottom", Color(0.76, 0.46, 0.50)))
	mat.set_shader_parameter("fog_color", theme.get("fog_color", Color(0.88, 0.52, 0.34)))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CloudsMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi

static func make_sky_ring(pos: Vector3, rot_y: float, radius: float = 20.0) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 1.6
	torus.outer_radius = radius + 1.6
	torus.rings = 24
	torus.ring_segments = 10
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/sky_ring.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	mi.position = pos
	# Stand the torus upright so the dragon flies through it
	mi.rotation = Vector3(PI * 0.5, rot_y, 0.0)
	return mi

static func make_thermal_column(pos: Vector3, radius: float = 26.0, height: float = 190.0) -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 1.25
	cyl.bottom_radius = radius * 0.85
	cyl.height = height
	cyl.radial_segments = 16
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/thermal_updraft.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.5, 0.0)
	return mi

static func make_lantern(pos: Vector3) -> MeshInstance3D:
	var mb := MeshBuilder.new()
	# Warm glowing paper/brass sky lantern
	mb.add_cylinder(Vector3(0.0, -4.5, 0.0), 3.4, 4.4, 8.5, 8, Color(1.0, 0.58, 0.16, 0.05))
	mb.add_cylinder(Vector3(0.0, 4.0, 0.0), 4.4, 2.0, 1.8, 8, Color(0.28, 0.12, 0.08, 1.0))
	mb.add_cylinder(Vector3(0.0, -5.6, 0.0), 2.2, 3.4, 1.1, 8, Color(1.0, 0.92, 0.55, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world_lit.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit()
	mi.material_override = mat
	mi.position = pos
	return mi
