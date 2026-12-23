class_name DragonController
extends Node3D
## First-person Skyrim-inspired sculpted dark emerald dragon with organic SurfaceTool lofted neck,
## brow ridges, curved swept horns, veined bat-dragon wing membranes, roaring fire cone & roar shockwave!

signal roar_triggered(origin: Vector3)

var audio: AudioController
var camera: Camera3D
var active := false
var touch_mode := false

var yaw := 0.0
var pitch := -0.06
var bank := 0.0
var speed := 48.0
var min_speed := 24.0
var max_speed := 102.0
var boost_speed := 134.0
var fire_energy := 1.0
var is_firing := false
var is_boosting := false
var roar_cooldown := 0.0
var flap_cooldown := 0.0
var _demo_fire := false

# Mobile / Touch inputs
var touch_steer := Vector2.ZERO
var touch_fire := false
var touch_boost := false

# Sculpted First-Person Dragon Rig
var _dragon_root: Node3D
var _neck_node: Node3D
var _wing_left: Node3D
var _wing_right: Node3D
var _fire_cone: MeshInstance3D
var _fire_core: MeshInstance3D
var _fire_sparks: MultiMeshInstance3D
var _roar_wave: MeshInstance3D
var _roar_wave_mat: ShaderMaterial
var _roar_wave_t := 99.0

var _scale_mat: ShaderMaterial
var _wing_mat: ShaderMaterial
var _fire_mat: ShaderMaterial
var _core_mat: ShaderMaterial

var _wing_phase := 0.0
var _flap_impulse := 0.0
var _bob_time := 0.0
var _roar_shake := 0.0
var _fire_glow := 0.0
var _spark_phases: Array[float] = []

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "DragonCamera"
	camera.fov = 76.0
	camera.near = 0.25
	camera.far = 3800.0
	add_child(camera)

	_build_sculpted_dragon()
	_build_fire_breath()
	_build_roar_shockwave()

func _add_lofted_tube(st: SurfaceTool, rings: Array, col_fn: Callable, sides: int = 10) -> void:
	# rings: Array of { pos: Vector3, rx: float, ry: float, v: float }
	var ring_verts: Array = []
	for r in rings:
		var pts: Array = []
		var c: Vector3 = r["pos"]
		var rx: float = r["rx"]
		var ry: float = r["ry"]
		for s in sides + 1:
			var a := float(s) / float(sides) * TAU
			var p := c + Vector3(cos(a) * rx, sin(a) * ry, 0.0)
			pts.append(p)
		ring_verts.append({ "pts": pts, "v": r["v"] })

	for i in range(ring_verts.size() - 1):
		var r0: Dictionary = ring_verts[i]
		var r1: Dictionary = ring_verts[i + 1]
		var p0: Array = r0["pts"]
		var p1: Array = r1["pts"]
		var v0: float = r0["v"]
		var v1: float = r1["v"]
		var c0: Color = col_fn.call(v0)
		var c1: Color = col_fn.call(v1)
		for s in sides:
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p0[s])
			st.set_color(c1); st.set_uv(Vector2(u0, v1)); st.add_vertex(p1[s])
			st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p1[s + 1])

			st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p0[s])
			st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p1[s + 1])
			st.set_color(c0); st.set_uv(Vector2(u1, v0)); st.add_vertex(p0[s + 1])

func _add_curved_limb(st: SurfaceTool, pts: Array, radii: Array, col_base: Color, col_tip: Color, sides: int = 8) -> void:
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var fwd: Vector3
		if i == 0:
			fwd = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			fwd = (pts[i] - pts[i - 1]).normalized()
		else:
			fwd = (pts[i + 1] - pts[i - 1]).normalized()
		var up_ref := Vector3.UP if absf(fwd.y) < 0.92 else Vector3.RIGHT
		var side := fwd.cross(up_ref).normalized()
		var up := side.cross(fwd).normalized()
		var rad: float = radii[i]
		var ring_pts: Array = []
		for s in sides + 1:
			var a := float(s) / float(sides) * TAU
			ring_pts.append(p + side * (cos(a) * rad) + up * (sin(a) * rad))
		rings.append({ "pts": ring_pts, "v": float(i) / maxf(1.0, float(pts.size() - 1)) })

	for i in range(rings.size() - 1):
		var r0: Dictionary = rings[i]
		var r1: Dictionary = rings[i + 1]
		var v0: float = r0["v"]
		var v1: float = r1["v"]
		var c0 := col_base.lerp(col_tip, v0)
		var c1 := col_base.lerp(col_tip, v1)
		for s in sides:
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(r0["pts"][s])
			st.set_color(c1); st.set_uv(Vector2(u0, v1)); st.add_vertex(r1["pts"][s])
			st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(r1["pts"][s + 1])

			st.set_color(c0); st.set_uv(Vector2(u0, v0)); st.add_vertex(r0["pts"][s])
			st.set_color(c1); st.set_uv(Vector2(u1, v1)); st.add_vertex(r1["pts"][s + 1])
			st.set_color(c0); st.set_uv(Vector2(u1, v0)); st.add_vertex(r0["pts"][s + 1])

func _add_dorsal_blade(st: SurfaceTool, base: Vector3, tip: Vector3, half_w: float, col_base: Color, col_tip: Color) -> void:
	var fwd := (tip - base)
	var b_front := base + Vector3(0.0, 0.0, -0.22)
	var b_back := base + Vector3(0.0, 0.0, 0.22)
	var b_l := base + Vector3(-half_w, 0.0, 0.0)
	var b_r := base + Vector3(half_w, 0.0, 0.0)
	var tris := [
		[b_front, b_l, tip], [b_l, b_back, tip], [b_back, b_r, tip], [b_r, b_front, tip]
	]
	for t in tris:
		st.set_color(col_base); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(t[0])
		st.set_color(col_base); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(t[1])
		st.set_color(col_tip);  st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(t[2])

func _build_sculpted_dragon() -> void:
	_dragon_root = Node3D.new()
	_dragon_root.name = "DragonBody"
	camera.add_child(_dragon_root)

	_scale_mat = ShaderMaterial.new()
	_scale_mat.shader = load("res://assets/shaders/dragon_scale.gdshader")
	_scale_mat.set_shader_parameter("scale_tex", load("res://assets/textures/dragon_scale.png"))

	_wing_mat = ShaderMaterial.new()
	_wing_mat.shader = load("res://assets/shaders/dragon_wing.gdshader")
	_wing_mat.set_shader_parameter("wing_tex", load("res://assets/textures/dragon_wing.png"))

	# --- SCULPTED ORGANIC NECK, HEAD, SNOUT, HORNS & DORSAL SPINES ---
	_neck_node = Node3D.new()
	_neck_node.position = Vector3(0.0, -1.32, -1.85)
	_dragon_root.add_child(_neck_node)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Smooth curved dragon neck -> muscular crest -> angular Skyrim head -> tapering snout
	var neck_rings := [
		{ "pos": Vector3(0.0, -0.34, 1.45), "rx": 0.62, "ry": 0.44, "v": 0.0 },
		{ "pos": Vector3(0.0, -0.18, 0.85), "rx": 0.50, "ry": 0.37, "v": 0.18 },
		{ "pos": Vector3(0.0, -0.02, 0.25), "rx": 0.41, "ry": 0.32, "v": 0.36 },
		{ "pos": Vector3(0.0, 0.10, -0.38), "rx": 0.37, "ry": 0.29, "v": 0.52 },
		{ "pos": Vector3(0.0, 0.16, -0.88), "rx": 0.45, "ry": 0.30, "v": 0.66 }, # Skull / brow ridge
		{ "pos": Vector3(0.0, 0.12, -1.42), "rx": 0.32, "ry": 0.23, "v": 0.80 }, # Mid snout
		{ "pos": Vector3(0.0, 0.06, -1.96), "rx": 0.21, "ry": 0.16, "v": 0.93 }, # Nose bridge
		{ "pos": Vector3(0.0, 0.02, -2.22), "rx": 0.09, "ry": 0.07, "v": 0.99 }, # Snout tip
		{ "pos": Vector3(0.0, 0.01, -2.27), "rx": 0.003, "ry": 0.003, "v": 1.00 }, # Sealed tip
	]
	_add_lofted_tube(st, neck_rings, func(v: float) -> Color:
		return Color(0.14, 0.42, 0.22, 1.0).lerp(Color(0.22, 0.54, 0.28, 1.0), v * 0.6)
	, 12)

	# Curved swept obsidian-tipped twin Skyrim horns (alpha ~0.70 triggers rugged bone/horn shading)
	for side in [-1.0, 1.0]:
		var h_pts := [
			Vector3(side * 0.30, 0.28, -0.78),
			Vector3(side * 0.52, 0.46, -0.42),
			Vector3(side * 0.68, 0.58, 0.08),
			Vector3(side * 0.74, 0.64, 0.62),
			Vector3(side * 0.68, 0.74, 1.06),
		]
		var h_rads := [0.11, 0.09, 0.07, 0.045, 0.015]
		_add_curved_limb(st, h_pts, h_rads, Color(0.18, 0.22, 0.18, 0.70), Color(0.06, 0.07, 0.07, 0.70), 8)

		# Secondary lower cheek-horns
		var c_pts := [
			Vector3(side * 0.36, 0.10, -0.72),
			Vector3(side * 0.56, 0.14, -0.35),
			Vector3(side * 0.64, 0.18, 0.08),
		]
		_add_curved_limb(st, c_pts, [0.065, 0.045, 0.012], Color(0.20, 0.24, 0.19, 0.70), Color(0.07, 0.08, 0.08, 0.70), 6)

		# Glowing molten-amber nostrils (alpha = 0.0 triggers molten glow!)
		var n_pts := [
			Vector3(side * 0.13, 0.10, -1.86),
			Vector3(side * 0.12, 0.08, -2.02),
		]
		_add_curved_limb(st, n_pts, [0.045, 0.032], Color(1.0, 0.52, 0.08, 0.0), Color(1.0, 0.68, 0.12, 0.0), 6)

	# Sleek curved obsidian-jade dorsal spine blades along neck & head crest
	var spine_z := [1.20, 0.78, 0.36, -0.04, -0.42, -0.78]
	var spine_y := [-0.02, 0.10, 0.22, 0.31, 0.35, 0.36]
	for i in spine_z.size():
		var h_sp := 0.32 - float(i) * 0.025
		var base := Vector3(0.0, spine_y[i], spine_z[i])
		var tip := base + Vector3(0.0, h_sp, 0.26)
		_add_dorsal_blade(st, base, tip, 0.065, Color(0.10, 0.24, 0.14, 0.70), Color(0.04, 0.08, 0.06, 0.70))

	st.generate_normals()
	var neck_mi := MeshInstance3D.new()
	neck_mi.mesh = st.commit()
	neck_mi.material_override = _scale_mat
	_neck_node.add_child(neck_mi)

	# --- ARTICULATED ORGANIC BAT-DRAGON WINGS (LEFT & RIGHT) ---
	_wing_left = _build_sculpted_wing(-1.0)
	_wing_left.position = Vector3(-0.46, -1.16, -1.35)
	_dragon_root.add_child(_wing_left)

	_wing_right = _build_sculpted_wing(1.0)
	_wing_right.position = Vector3(0.46, -1.16, -1.35)
	_dragon_root.add_child(_wing_right)

func _build_sculpted_wing(side: float) -> Node3D:
	var w := Node3D.new()

	# 1. Curved organic wing arm + thumb claw + 4 sweeping finger spars (dragon_scale.gdshader)
	var b_st := SurfaceTool.new()
	b_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var p_sh := Vector3(0.0, 0.0, 0.0)
	var p_el := Vector3(side * 1.15, 0.24, -0.45)
	var p_wr := Vector3(side * 2.25, 0.64, -1.05)
	var p_tip := Vector3(side * 4.45, 0.48, -0.45)

	# Main muscular leading-edge arm
	_add_curved_limb(b_st, [p_sh, p_el, p_wr, p_tip], [0.22, 0.17, 0.13, 0.035], Color(0.14, 0.42, 0.22, 1.0), Color(0.10, 0.30, 0.16, 1.0), 8)

	# Sharp obsidian thumb claw at wrist bend
	var claw_pts := [p_wr, p_wr + Vector3(side * 0.15, 0.28, -0.36), p_wr + Vector3(side * 0.10, 0.42, -0.58)]
	_add_curved_limb(b_st, claw_pts, [0.065, 0.04, 0.01], Color(0.14, 0.16, 0.14, 0.70), Color(0.05, 0.06, 0.06, 0.70), 6)

	# Sweeping curved finger spars radiating from wrist
	var f1_mid := Vector3(side * 3.45, 0.10, 0.20)
	var f1_end := Vector3(side * 3.95, 0.08, 0.95)
	var f2_mid := Vector3(side * 2.65, -0.04, 0.48)
	var f2_end := Vector3(side * 2.75, -0.02, 1.35)
	var f3_mid := Vector3(side * 1.65, -0.10, 0.55)
	var f3_end := Vector3(side * 1.55, -0.04, 1.35)

	_add_curved_limb(b_st, [p_wr, f1_mid, f1_end], [0.08, 0.05, 0.02], Color(0.12, 0.34, 0.18, 1.0), Color(0.08, 0.22, 0.12, 1.0), 6)
	_add_curved_limb(b_st, [p_wr, f2_mid, f2_end], [0.075, 0.045, 0.018], Color(0.12, 0.34, 0.18, 1.0), Color(0.08, 0.22, 0.12, 1.0), 6)
	_add_curved_limb(b_st, [p_wr, f3_mid, f3_end], [0.07, 0.04, 0.016], Color(0.12, 0.34, 0.18, 1.0), Color(0.08, 0.22, 0.12, 1.0), 6)

	b_st.generate_normals()
	var bones_mi := MeshInstance3D.new()
	bones_mi.mesh = b_st.commit()
	bones_mi.material_override = _scale_mat
	w.add_child(bones_mi)

	# 2. Organic curved & scalloped veined wing membrane (dragon_wing.gdshader)
	var m_st := SurfaceTool.new()
	m_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var p_body_back := Vector3(side * 0.10, -0.22, 1.38)
	# 4 arched membrane panels with realistic scalloped trailing edges
	var panels := [
		[p_wr, p_tip, f1_end, f1_mid],
		[p_wr, f1_mid, f1_end, f2_end],
		[p_wr, f2_mid, f2_end, f3_end],
		[p_sh, p_el, p_wr, f3_end],
		[p_sh, p_wr, f3_end, p_body_back],
	]
	for pn in panels:
		var a: Vector3 = pn[0]
		var b: Vector3 = pn[1]
		var c: Vector3 = pn[2]
		var d: Vector3 = pn[3]
		var mid := (a + b + c + d) * 0.25 + Vector3(0.0, 0.14, 0.0) # Subtle aerodynamic cambered arch!
		var tris := [[a, b, mid], [b, c, mid], [c, d, mid], [d, a, mid]]
		for tr in tris:
			m_st.set_uv(Vector2(absf(tr[0].x) * 0.22, (tr[0].z + 1.0) * 0.35)); m_st.add_vertex(tr[0])
			m_st.set_uv(Vector2(absf(tr[1].x) * 0.22, (tr[1].z + 1.0) * 0.35)); m_st.add_vertex(tr[1])
			m_st.set_uv(Vector2(absf(tr[2].x) * 0.22, (tr[2].z + 1.0) * 0.35)); m_st.add_vertex(tr[2])

	m_st.generate_normals()
	var mem_mi := MeshInstance3D.new()
	mem_mi.mesh = m_st.commit()
	mem_mi.material_override = _wing_mat
	w.add_child(mem_mi)
	return w

func _build_fire_breath() -> void:
	var flame_tex := load("res://assets/textures/flame_puff.png")

	var cyl := CylinderMesh.new()
	cyl.top_radius = 4.6
	cyl.bottom_radius = 0.30
	cyl.height = 68.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 16
	cyl.rings = 14
	cyl.cap_top = false
	cyl.cap_bottom = false

	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = load("res://assets/shaders/fire_breath.gdshader")
	_fire_mat.set_shader_parameter("flame_tex", flame_tex)
	_fire_mat.set_shader_parameter("intensity", 1.0)

	_fire_cone = MeshInstance3D.new()
	_fire_cone.mesh = cyl
	_fire_cone.material_override = _fire_mat
	_fire_cone.position = Vector3(0.0, -1.42, -39.8)
	_fire_cone.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_fire_cone.visible = false
	camera.add_child(_fire_cone)

	# Incandescent white-gold core stream
	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 2.0
	core_cyl.bottom_radius = 0.14
	core_cyl.height = 46.0
	core_cyl.cap_top = false
	core_cyl.cap_bottom = false
	core_cyl.radial_segments = 12
	core_cyl.rings = 10
	core_cyl.cap_top = false
	core_cyl.cap_bottom = false

	_core_mat = ShaderMaterial.new()
	_core_mat.shader = load("res://assets/shaders/fire_breath.gdshader")
	_core_mat.set_shader_parameter("flame_tex", flame_tex)
	_core_mat.set_shader_parameter("intensity", 1.45)

	_fire_core = MeshInstance3D.new()
	_fire_core.mesh = core_cyl
	_fire_core.material_override = _core_mat
	_fire_core.position = Vector3(0.0, -1.40, -28.8)
	_fire_core.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_fire_core.visible = false
	camera.add_child(_fire_core)

	# Flying fiery sparks inside the breath jet
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 34
	for i in 34:
		_spark_phases.append(float(i) / 34.0)
	var smat := ShaderMaterial.new()
	smat.shader = load("res://assets/shaders/billboard_fire.gdshader")
	smat.set_shader_parameter("flame_tex", flame_tex)

	_fire_sparks = MultiMeshInstance3D.new()
	_fire_sparks.multimesh = mm
	_fire_sparks.material_override = smat
	_fire_sparks.visible = false
	camera.add_child(_fire_sparks)

func _build_roar_shockwave() -> void:
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 24
	sph.rings = 14
	_roar_wave_mat = ShaderMaterial.new()
	_roar_wave_mat.shader = load("res://assets/shaders/roar_shockwave.gdshader")
	_roar_wave_mat.set_shader_parameter("alpha_strength", 0.0)
	_roar_wave = MeshInstance3D.new()
	_roar_wave.mesh = sph
	_roar_wave.material_override = _roar_wave_mat
	_roar_wave.visible = false
	add_child(_roar_wave)

func set_sun_dir(dir: Vector3) -> void:
	var d := dir.normalized()
	_scale_mat.set_shader_parameter("sun_dir", d)
	_wing_mat.set_shader_parameter("sun_dir", d)

func set_demo_fire(on: bool) -> void:
	_demo_fire = on
	if on:
		fire_energy = 1.0
		_fire_glow = 1.0

func stop_actions() -> void:
	is_firing = false
	is_boosting = false
	touch_fire = false
	touch_boost = false
	touch_steer = Vector2.ZERO
	_fire_glow = 0.0
	if _fire_cone:
		_fire_cone.visible = false
	if _fire_core:
		_fire_core.visible = false
	if _fire_sparks:
		_fire_sparks.visible = false
	if _scale_mat:
		_scale_mat.set_shader_parameter("fire_glow", 0.0)
	if _wing_mat:
		_wing_mat.set_shader_parameter("fire_glow", 0.0)
	if audio:
		audio.update_fire(false, 1.0)

func reset_pose(pos: Vector3, new_yaw: float, new_pitch: float = -0.05) -> void:
	position = pos
	yaw = new_yaw
	pitch = new_pitch
	bank = 0.0
	speed = 52.0
	fire_energy = 1.0
	_roar_shake = 0.0
	_roar_wave_t = 99.0
	if _roar_wave:
		_roar_wave.visible = false
	stop_actions()
	rotation = Vector3(pitch, yaw, 0.0)

func trigger_flap() -> void:
	if flap_cooldown > 0.0:
		return
	flap_cooldown = 0.40
	_flap_impulse = 1.0
	speed = minf(speed + 16.0, boost_speed)
	position.y += 2.6
	if audio:
		audio.play_wing_flap()

func trigger_roar() -> void:
	if roar_cooldown > 0.0:
		return
	roar_cooldown = 2.2
	_roar_shake = 1.15
	_fire_glow = 1.0
	_roar_wave_t = 0.0
	_roar_wave.visible = true
	_roar_wave.position = Vector3.ZERO
	_roar_wave.scale = Vector3.ONE * 6.0
	if audio:
		audio.play_roar()
	roar_triggered.emit(global_position)

func add_rumble(amount: float) -> void:
	_roar_shake = maxf(_roar_shake, amount)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * 0.0024
		pitch = clampf(pitch - mm.relative.y * 0.0022, -0.95, 0.85)
		bank = clampf(bank - mm.relative.x * 0.0038, -0.78, 0.78)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if not touch_mode and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_SPACE:
			trigger_flap()
		elif kc == KEY_R:
			trigger_roar()

func _process(delta: float) -> void:
	_bob_time += delta
	flap_cooldown = maxf(0.0, flap_cooldown - delta)
	roar_cooldown = maxf(0.0, roar_cooldown - delta)
	_roar_shake = maxf(0.0, _roar_shake - delta * 2.2)

	if _roar_wave_t < 1.1:
		_roar_wave_t += delta
		var p := clampf(_roar_wave_t / 1.1, 0.0, 1.0)
		var r := lerpf(6.0, 225.0, 1.0 - pow(1.0 - p, 2.2))
		_roar_wave.scale = Vector3(r, r * 0.72, r)
		_roar_wave_mat.set_shader_parameter("alpha_strength", (1.0 - p) * 0.92)
		if p >= 1.0:
			_roar_wave.visible = false

	if not active:
		if is_firing:
			stop_actions()
		elif audio:
			audio.update_fire(false, delta)
		_animate_dragon(delta, 0.0)
		return

	var turn_in := 0.0
	var pitch_in := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		turn_in += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		turn_in -= 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pitch_in += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pitch_in -= 1.0

	turn_in -= touch_steer.x * 1.45
	pitch_in += touch_steer.y * 1.25

	yaw += turn_in * 1.48 * delta
	pitch = clampf(pitch + pitch_in * 1.15 * delta, -0.95, 0.85)
	bank = lerpf(bank, clampf(turn_in * 0.60, -0.78, 0.78), clampf(delta * 5.0, 0.0, 1.0))

	is_boosting = Input.is_key_pressed(KEY_SHIFT) or touch_boost
	var dive_factor := -sin(pitch)
	var target_speed := boost_speed if is_boosting else clampf(54.0 + dive_factor * 42.0, min_speed, max_speed)
	speed = lerpf(speed, target_speed, clampf(delta * 2.5, 0.0, 1.0))

	rotation = Vector3(pitch, yaw, bank * 0.56)
	var fwd := -global_transform.basis.z
	position += fwd * speed * delta

	position.y = clampf(position.y, 12.0, 440.0)
	position.x = clampf(position.x, -920.0, 920.0)
	position.z = clampf(position.z, -920.0, 920.0)

	var want_fire := _demo_fire or Input.is_key_pressed(KEY_F) or touch_fire or (
		not touch_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	)
	if want_fire and fire_energy > 0.04:
		is_firing = true
		fire_energy = maxf(0.0, fire_energy - delta * 0.24)
		_roar_shake = maxf(_roar_shake, 0.14)
	else:
		is_firing = false
		fire_energy = minf(1.0, fire_energy + delta * 0.34)

	_fire_glow = lerpf(_fire_glow, 1.0 if is_firing else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_scale_mat.set_shader_parameter("fire_glow", _fire_glow)
	_wing_mat.set_shader_parameter("fire_glow", _fire_glow)

	_fire_cone.visible = is_firing
	_fire_core.visible = is_firing
	_fire_sparks.visible = is_firing
	if is_firing:
		var pulse := 0.92 + 0.16 * sin(_bob_time * 30.0)
		_fire_mat.set_shader_parameter("intensity", pulse * 0.85)
		_core_mat.set_shader_parameter("intensity", pulse * 1.05)
		var smm := _fire_sparks.multimesh
		for i in smm.instance_count:
			var t := fmod(_bob_time * 2.2 + _spark_phases[i], 1.0)
			var spread := 0.4 + t * 8.5
			var ang := _spark_phases[i] * TAU * 7.0 + _bob_time * 4.0
			var pos := Vector3(cos(ang) * spread, -1.15 + sin(ang) * spread * 0.50 + t * 4.0, -4.5 - t * 68.0)
			var s := (1.0 - t) * 1.8 + 0.35
			smm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), pos))
			smm.set_instance_custom_data(i, Color(_spark_phases[i], (1.0 - t) * 0.95, 1.0, 1.0))

	if audio:
		audio.update_wind((speed - min_speed) / maxf(1.0, boost_speed - min_speed))
		audio.update_fire(is_firing, delta)

	camera.fov = lerpf(camera.fov, 89.0 if is_boosting else (81.0 if is_firing else 76.0), clampf(delta * 4.5, 0.0, 1.0))
	_animate_dragon(delta, turn_in)

func _animate_dragon(delta: float, turn_in: float) -> void:
	_flap_impulse = maxf(0.0, _flap_impulse - delta * 2.3)
	var flap_rate := 3.2 + _flap_impulse * 5.0
	_wing_phase += delta * flap_rate
	var wing_ang := sin(_wing_phase) * (0.20 + _flap_impulse * 0.34)
	var wing_sweep := cos(_wing_phase) * (0.06 + _flap_impulse * 0.08)

	_wing_left.rotation = Vector3(wing_sweep, 0.0, -wing_ang - bank * 0.28)
	_wing_right.rotation = Vector3(wing_sweep, 0.0, wing_ang - bank * 0.28)
	_neck_node.rotation = Vector3(sin(_bob_time * 2.2) * 0.025 + (0.07 if is_firing else 0.0), -turn_in * 0.14, -bank * 0.20)

	var shake := Vector3.ZERO
	if _roar_shake > 0.0:
		shake = Vector3(sin(_bob_time * 62.0), cos(_bob_time * 54.0), 0.0) * _roar_shake * 0.14
	_dragon_root.position = Vector3(0.0, sin(_bob_time * 2.8) * 0.04, 0.0) + shake

func get_fire_origin() -> Vector3:
	return camera.global_position + (-camera.global_transform.basis.z * 3.8) + Vector3(0.0, -0.9, 0.0)

func get_forward() -> Vector3:
	return -camera.global_transform.basis.z

func set_flame_skin(core: Color, mid: Color, tip: Color) -> void:
	if _fire_mat:
		_fire_mat.set_shader_parameter("flame_core_col", Vector3(core.r, core.g, core.b))
		_fire_mat.set_shader_parameter("flame_mid_col", Vector3(mid.r, mid.g, mid.b))
		_fire_mat.set_shader_parameter("flame_tip_col", Vector3(tip.r, tip.g, tip.b))
	if _core_mat:
		_core_mat.set_shader_parameter("flame_core_col", Vector3(core.r, core.g, core.b))
		_core_mat.set_shader_parameter("flame_mid_col", Vector3(mid.r, mid.g, mid.b))
		_core_mat.set_shader_parameter("flame_tip_col", Vector3(tip.r, tip.g, tip.b))
