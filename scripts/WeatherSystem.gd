class_name WeatherSystem
extends Node3D
## Compatibility-safe (WebGL2/SwiftShader) camera-anchored MultiMesh weather system:
## - "rain_fog": London hammering diagonal rain
## - "thunderstorm": New York heavy storm rain + periodic 3D forked lightning bolts & sky flashes
## - "snowstorm": Tokyo dense swirling snowflakes
## - "none": cleanly disabled (Dubai & Reykjavik)

var mode := "none"
var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _mat: ShaderMaterial
var _count := 0
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _scale_arr: PackedFloat32Array = PackedFloat32Array()
var _base_basis := Basis.IDENTITY
var _half_box := Vector3(62.0, 42.0, 62.0)
var _time := 0.0
var _rng := RandomNumberGenerator.new()

# Thunderstorm lightning state (New York)
var _next_flash_timer := 1.6
var _flash_age := -1.0
var _flash_duration := 0.65
var _flash_intensity := 0.0
var _flash_dir := Vector3(0.18, 0.36, -0.91)
var _bolt_mi: MeshInstance3D
var _bolt_mat: StandardMaterial3D

func setup(weather_mode: String) -> void:
	mode = weather_mode
	_clear_nodes()
	_time = 0.0
	_flash_age = -1.0
	_flash_intensity = 0.0
	_next_flash_timer = 1.6
	_rng.seed = hash(weather_mode) + 9103

	if mode == "none" or mode == "":
		visible = false
		return

	visible = true
	var mesh: ArrayMesh
	var p_color: Color
	var p_mode := 0

	if mode == "rain_fog":
		_count = 420
		_half_box = Vector3(58.0, 40.0, 58.0)
		mesh = _make_crossed_quad(0.24, 8.6)
		p_color = Color(0.80, 0.85, 0.88, 0.62)
		p_mode = 0
		var vdir := Vector3(-20.0, -84.0, -10.0).normalized()
		_base_basis = _basis_aligned_to_y(-vdir)
	elif mode == "thunderstorm":
		_count = 480
		_half_box = Vector3(60.0, 42.0, 60.0)
		mesh = _make_crossed_quad(0.26, 9.4)
		p_color = Color(0.72, 0.84, 1.0, 0.66)
		p_mode = 0
		var vdir := Vector3(26.0, -96.0, -14.0).normalized()
		_base_basis = _basis_aligned_to_y(-vdir)
		_setup_lightning_bolt()
	elif mode == "snowstorm":
		_count = 540
		_half_box = Vector3(58.0, 40.0, 58.0)
		mesh = _make_crossed_quad(1.15, 1.15)
		p_color = Color(0.95, 0.97, 1.0, 0.90)
		p_mode = 1
		_base_basis = Basis.IDENTITY
	else:
		visible = false
		return

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = mesh
	_mm.instance_count = _count

	_pos.resize(_count)
	_vel.resize(_count)
	_phase.resize(_count)
	_scale_arr.resize(_count)

	for i in _count:
		_pos[i] = Vector3(
			_rng.randf_range(-_half_box.x, _half_box.x),
			_rng.randf_range(-_half_box.y, _half_box.y),
			_rng.randf_range(-_half_box.z, _half_box.z)
		)
		_phase[i] = _rng.randf_range(0.0, TAU)
		if mode == "rain_fog":
			var spd := _rng.randf_range(0.85, 1.25)
			_vel[i] = Vector3(-20.0, -84.0, -10.0) * spd
			_scale_arr[i] = _rng.randf_range(0.78, 1.25)
			var tint := _rng.randf_range(0.82, 1.0)
			_mm.set_instance_color(i, Color(tint, tint, tint * 0.98, _rng.randf_range(0.55, 1.0)))
		elif mode == "thunderstorm":
			var spd := _rng.randf_range(0.88, 1.28)
			_vel[i] = Vector3(26.0, -96.0, -14.0) * spd
			_scale_arr[i] = _rng.randf_range(0.82, 1.32)
			var tint := _rng.randf_range(0.80, 1.0)
			_mm.set_instance_color(i, Color(tint * 0.92, tint * 0.98, 1.0, _rng.randf_range(0.58, 1.0)))
		else:
			_vel[i] = Vector3(_rng.randf_range(-10.0, -4.0), _rng.randf_range(-21.0, -12.0), _rng.randf_range(-5.0, 5.0))
			_scale_arr[i] = _rng.randf_range(0.62, 1.48)
			var rcol := _rng.randf()
			if rcol < 0.20:
				_mm.set_instance_color(i, Color(1.0, 0.88, 0.98, _rng.randf_range(0.72, 1.0)))
			elif rcol < 0.42:
				_mm.set_instance_color(i, Color(0.84, 0.96, 1.0, _rng.randf_range(0.72, 1.0)))
			else:
				_mm.set_instance_color(i, Color(0.96, 0.98, 1.0, _rng.randf_range(0.75, 1.0)))
		_mm.set_instance_transform(i, Transform3D(_base_basis.scaled(Vector3.ONE * _scale_arr[i]), _pos[i]))

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/weather_particle.gdshader")
	_mat.set_shader_parameter("particle_color", p_color)
	_mat.set_shader_parameter("particle_mode", p_mode)
	_mat.set_shader_parameter("lightning_flash", 0.0)

	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "WeatherParticles"
	_mmi.multimesh = _mm
	_mmi.material_override = _mat
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.extra_cull_margin = 16384.0
	add_child(_mmi)

func _clear_nodes() -> void:
	if is_instance_valid(_mmi):
		_mmi.queue_free()
	_mmi = null
	if is_instance_valid(_bolt_mi):
		_bolt_mi.queue_free()
	_bolt_mi = null
	_bolt_mat = null

func _make_crossed_quad(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hh := h * 0.5
	# Quad 1 (XY plane)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-hw, -hh, 0.0))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3( hw, -hh, 0.0))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3( hw,  hh, 0.0))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(-hw, -hh, 0.0))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3( hw,  hh, 0.0))
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(-hw,  hh, 0.0))
	# Quad 2 (ZY plane, perpendicular)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(0.0, -hh, -hw))
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(Vector3(0.0, -hh,  hw))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.0,  hh,  hw))
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(Vector3(0.0, -hh, -hw))
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(Vector3(0.0,  hh,  hw))
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(Vector3(0.0,  hh, -hw))
	return st.commit()

func _basis_aligned_to_y(up_dir: Vector3) -> Basis:
	var u := up_dir.normalized()
	var ref := Vector3.RIGHT if absf(u.x) < 0.9 else Vector3.FORWARD
	var r := u.cross(ref).normalized()
	var f := r.cross(u).normalized()
	return Basis(r, u, f)

func _setup_lightning_bolt() -> void:
	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bolt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bolt_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.0)
	_bolt_mat.no_depth_test = false

	_bolt_mi = MeshInstance3D.new()
	_bolt_mi.name = "LightningBolt"
	_bolt_mi.material_override = _bolt_mat
	_bolt_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt_mi.visible = false
	add_child(_bolt_mi)

func _rebuild_lightning_bolt_mesh(start_pos: Vector3, end_pos: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	var segs := 14
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var p := start_pos.lerp(end_pos, t)
		if i > 0 and i < segs:
			var jitter := (1.0 - absf(t - 0.5) * 1.4) * 34.0
			p.x += _rng.randf_range(-jitter, jitter)
			p.z += _rng.randf_range(-jitter * 0.6, jitter * 0.6)
		pts.append(p)

	for i in segs:
		var w := lerpf(5.8, 2.4, float(i) / float(segs))
		_add_bolt_ribbon(st, pts[i], pts[i + 1], w)

	# Add 3 dramatic jagged fork branches
	for b in 3:
		var bi := _rng.randi_range(3, segs - 4)
		var bp := pts[bi]
		var bdir := Vector3(_rng.randf_range(-1.0, 1.0), -_rng.randf_range(0.8, 1.4), _rng.randf_range(-0.5, 0.5)).normalized()
		var prev := bp
		for s in 5:
			var nxt := prev + bdir * _rng.randf_range(22.0, 38.0) + Vector3(_rng.randf_range(-14.0, 14.0), -8.0, _rng.randf_range(-10.0, 10.0))
			_add_bolt_ribbon(st, prev, nxt, lerpf(3.2, 1.1, float(s) / 4.0))
			prev = nxt

	return st.commit()

func _add_bolt_ribbon(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float) -> void:
	var d := (b - a)
	if d.length_squared() < 0.01:
		return
	var u := d.normalized()
	var s1 := u.cross(Vector3.FORWARD)
	if s1.length_squared() < 0.01:
		s1 = u.cross(Vector3.RIGHT)
	s1 = s1.normalized() * half_w
	var s2 := u.cross(s1.normalized()).normalized() * half_w
	# Two crossed ribbons so bolt reads bright from any camera angle
	for side in [s1, s2]:
		st.add_vertex(a - side); st.add_vertex(a + side); st.add_vertex(b + side)
		st.add_vertex(a - side); st.add_vertex(b + side); st.add_vertex(b - side)

func trigger_lightning_now(cam_pos: Vector3, cam_fwd: Vector3) -> void:
	if mode != "thunderstorm":
		return
	var flat_fwd := Vector3(cam_fwd.x, 0.0, cam_fwd.z)
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3(0.0, 0.0, -1.0)
	flat_fwd = flat_fwd.normalized()
	var right := flat_fwd.cross(Vector3.UP).normalized()
	var lateral := _rng.randf_range(-135.0, 135.0)
	var dist := _rng.randf_range(310.0, 430.0)
	var base := cam_pos + flat_fwd * dist + right * lateral
	var top_p := Vector3(base.x + _rng.randf_range(-32.0, 32.0), maxf(cam_pos.y + 260.0, 360.0), base.z + _rng.randf_range(-24.0, 24.0))
	var bot_p := Vector3(base.x, 28.0, base.z)
	if is_instance_valid(_bolt_mi):
		_bolt_mi.mesh = _rebuild_lightning_bolt_mesh(top_p, bot_p)
		_bolt_mi.visible = true
	_flash_dir = (top_p - cam_pos).normalized()
	_flash_age = 0.0
	_flash_intensity = 1.0
	_next_flash_timer = _rng.randf_range(3.6, 6.4)

func get_flash_intensity() -> float:
	return _flash_intensity

func get_flash_dir() -> Vector3:
	return _flash_dir

func step(delta: float, cam_pos: Vector3, cam_fwd: Vector3) -> void:
	if mode == "none" or not is_instance_valid(_mm):
		return

	_time += delta
	var anchor := cam_pos + cam_fwd * 24.0
	var sx := _half_box.x * 2.0
	var sy := _half_box.y * 2.0
	var sz := _half_box.z * 2.0

	if mode == "snowstorm":
		for i in _count:
			var ph := _phase[i]
			var v := _vel[i]
			var swirl_x := sin(_time * 1.45 + ph) * 15.0 + cos(_time * 0.72 + ph * 1.7) * 6.0
			var swirl_z := cos(_time * 1.18 + ph * 1.3) * 12.0
			var p := _pos[i] + Vector3(v.x + swirl_x, v.y, v.z + swirl_z) * delta
			p.x = anchor.x + fposmod(p.x - anchor.x + _half_box.x, sx) - _half_box.x
			p.y = anchor.y + fposmod(p.y - anchor.y + _half_box.y, sy) - _half_box.y
			p.z = anchor.z + fposmod(p.z - anchor.z + _half_box.z, sz) - _half_box.z
			_pos[i] = p
			var ang := _time * 1.6 + ph
			var b := Basis(Vector3.UP, ang).rotated(Vector3.RIGHT, sin(ang * 0.7) * 0.55).scaled(Vector3.ONE * _scale_arr[i])
			_mm.set_instance_transform(i, Transform3D(b, p))
	else:
		for i in _count:
			var p := _pos[i] + _vel[i] * delta
			p.x = anchor.x + fposmod(p.x - anchor.x + _half_box.x, sx) - _half_box.x
			p.y = anchor.y + fposmod(p.y - anchor.y + _half_box.y, sy) - _half_box.y
			p.z = anchor.z + fposmod(p.z - anchor.z + _half_box.z, sz) - _half_box.z
			_pos[i] = p
			_mm.set_instance_transform(i, Transform3D(_base_basis.scaled(Vector3.ONE * _scale_arr[i]), p))

	if mode == "thunderstorm":
		if _flash_age >= 0.0:
			_flash_age += delta
			var t := _flash_age
			if t < 0.16:
				_flash_intensity = 1.0
			elif t < 0.24:
				_flash_intensity = 0.35
			elif t < 0.38:
				_flash_intensity = 0.94
			elif t < _flash_duration:
				var rem := 1.0 - (t - 0.38) / maxf(_flash_duration - 0.38, 0.01)
				_flash_intensity = rem * rem * 0.88
			else:
				_flash_age = -1.0
				_flash_intensity = 0.0
				if is_instance_valid(_bolt_mi):
					_bolt_mi.visible = false
			if is_instance_valid(_bolt_mat) and is_instance_valid(_bolt_mi) and _bolt_mi.visible:
				_bolt_mat.albedo_color = Color(0.84, 0.94, 1.0, clampf(_flash_intensity * 1.15, 0.0, 1.0))
		else:
			_flash_intensity = 0.0
			_next_flash_timer -= delta
			if _next_flash_timer <= 0.0:
				trigger_lightning_now(cam_pos, cam_fwd)

		if is_instance_valid(_mat):
			_mat.set_shader_parameter("lightning_flash", _flash_intensity)
