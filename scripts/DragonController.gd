class_name DragonController
extends Node3D

signal flap_triggered
signal roar_triggered

var camera: Camera3D
var audio: AudioController

# Flight state
var active := false
var speed := 80.0
var min_speed := 38.0
var cruise_speed := 82.0
var max_speed := 168.0
var speed_ratio := 0.35
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var vertical_vel := 0.0

# Fire breath & Roar state
var fire_stamina := 1.0
var is_breathing_fire := false
var demo_fire := false
var _fire_intensity := 0.0
var _roar_cooldown := 0.0
var _shake_time := 0.0
var _shake_amp := 0.0

# Wing & Dragon geometry
var _flap_phase := 0.0
var _flap_boost := 0.0
var _wing_left: Node3D
var _wing_right: Node3D
var _snout_node: Node3D
var _fire_outer: MeshInstance3D
var _fire_inner: MeshInstance3D
var _fire_mat: ShaderMaterial
var _fire_core_mat: ShaderMaterial
var _ember_nodes: Array = []
var _dragon_mat: ShaderMaterial
var _sonic_ring: MeshInstance3D
var _sonic_t := 1.0

# Touch & Mobile inputs
var touch_mode := false
var touch_steer := Vector2.ZERO
var touch_fire := false
var touch_boost := false

var _mouse_delta := Vector2.ZERO

func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "DragonCamera"
	camera.fov = 74.0
	camera.near = 0.25
	camera.far = 5400.0
	add_child(camera)

	_build_first_person_dragon()

func _build_first_person_dragon() -> void:
	_dragon_mat = ShaderMaterial.new()
	_dragon_mat.shader = load("res://assets/shaders/dragon_scale.gdshader")

	# Rich Dark Emerald / Forest Green Dragon Palette (Paul's exact request!)
	var emerald_deep := Color(0.72, 0.96, 0.80, 1.0)      # Multiplies shader's deep emerald base
	var emerald_ridge := Color(0.86, 1.00, 0.88, 1.0)     # Brighter jade scale ridges
	var obsidian_spine := Color(0.32, 0.52, 0.42, 1.0)    # Dark obsidian-jade dorsal spines
	var horn_bone := Color(0.92, 0.90, 0.78, 1.0)         # Weathered ivory-obsidian horns
	var wing_mem := Color(0.46, 0.86, 0.64, 1.0)          # Translucent deep emerald-teal wing membrane
	var nostril_glow := Color(1.0, 0.58, 0.14, 0.08)      # Molten amber glowing nostrils

	# Dramatic Articulated Dark Emerald Sweeping Dragon Wings framing viewport edges
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 1.42, -0.54, -0.82)
		var mb := WorldBuilder.MeshBuilder.new()
		var shoulder := Vector3(0.0, 0.0, 0.0)
		var elbow := Vector3(side * 0.90, 0.34, -0.52)
		var wrist := Vector3(side * 1.82, 0.50, -1.06)
		var tip := Vector3(side * 3.24, 0.26, -1.66)
		# Muscular dark emerald leading wing arm + curved thumb talon
		mb.add_beam(shoulder, elbow, 0.075, emerald_deep)
		mb.add_beam(elbow, wrist, 0.058, emerald_ridge)
		mb.add_beam(wrist, tip, 0.038, emerald_ridge)
		mb.add_beam(wrist, wrist + Vector3(side * 0.08, 0.22, -0.24), 0.028, horn_bone)
		# 4 Splayed wing-finger spars & veined emerald-jade membranes
		var f1 := Vector3(side * 2.66, -0.18, -0.94)
		var f2 := Vector3(side * 2.04, -0.32, -0.44)
		var f3 := Vector3(side * 1.32, -0.36, -0.02)
		var f4 := Vector3(side * 0.62, -0.38,  0.28)
		mb.add_beam(wrist, f1, 0.028, obsidian_spine)
		mb.add_beam(wrist, f2, 0.026, obsidian_spine)
		mb.add_beam(wrist, f3, 0.024, obsidian_spine)
		mb.add_beam(elbow, f4, 0.024, obsidian_spine)
		mb.add_quad(shoulder, elbow, f4, shoulder + Vector3(0.0, -0.28, 0.32), wing_mem)
		mb.add_quad(elbow, wrist, f3, f4, wing_mem)
		mb.add_quad(wrist, f1, f2, f3, wing_mem)
		mb.add_quad(wrist, tip, f1, f2, wing_mem)

		var mi := MeshInstance3D.new()
		mi.mesh = mb.commit()
		mi.material_override = _dragon_mat
		pivot.add_child(mi)
		camera.add_child(pivot)
		if side < 0.0:
			_wing_left = pivot
		else:
			_wing_right = pivot

	# Sculpted Dark Emerald Dragon Snout, Ridged Brow Arches, Glowing Nostrils & Curved Twin Horns
	_snout_node = Node3D.new()
	_snout_node.position = Vector3(0.0, -0.90, -1.24)
	var smb := WorldBuilder.MeshBuilder.new()
	# Sculpted cranial plates & tapered emerald snout
	smb.add_box(Vector3(0.0, 0.02, -0.12), Vector3(0.34, 0.13, 0.38), emerald_deep)
	smb.add_box(Vector3(0.0, 0.00, -0.46), Vector3(0.23, 0.10, 0.44), emerald_deep)
	smb.add_pyramid(Vector3(0.0, 0.04, -0.78), 0.19, 0.34, 0.10, emerald_ridge)
	for side_val in [-1.0, 1.0]:
		var s: float = float(side_val)
		# Sculpted emerald brow & snout armour ridges
		smb.add_beam(Vector3(s * 0.14, 0.055, 0.04), Vector3(s * 0.10, 0.032, -0.68), 0.045, emerald_ridge)
		smb.add_beam(Vector3(s * 0.17, 0.095, 0.08), Vector3(s * 0.24, 0.135, -0.14), 0.038, emerald_ridge)
		# Molten amber flared nostrils
		smb.add_sphere(Vector3(s * 0.072, 0.034, -0.72), 0.028, 4, 5, nostril_glow)
		# Gracefully curved sculpted swept twin horns with obsidian-ivory tips
		var h0 := Vector3(s * 0.16, 0.10, 0.05)
		var h1 := Vector3(s * 0.33, 0.23, 0.24)
		var h2 := Vector3(s * 0.48, 0.36, 0.45)
		var h3 := Vector3(s * 0.59, 0.42, 0.64)
		smb.add_beam(h0, h1, 0.046, obsidian_spine)
		smb.add_beam(h1, h2, 0.034, horn_bone)
		smb.add_beam(h2, h3, 0.020, horn_bone)
	# Sharp dark obsidian-jade dorsal crest spines running down the snout
	for nz in [0.04, -0.16, -0.36, -0.56]:
		smb.add_cone(Vector3(0.0, 0.068, nz), 0.026, 0.105, 4, obsidian_spine)

	var smi := MeshInstance3D.new()
	smi.mesh = smb.commit()
	smi.material_override = _dragon_mat
	_snout_node.add_child(smi)
	camera.add_child(_snout_node)

	# Dual-Layer Dramatic Dragon Fire Breath (Wide Billowing Outer Plume + Blazing Inner Core + Glowing Embers!)
	_fire_mat = ShaderMaterial.new()
	_fire_mat.shader = load("res://assets/shaders/fire_breath.gdshader")
	_fire_mat.set_shader_parameter("intensity", 0.0)

	var outer_cyl := CylinderMesh.new()
	outer_cyl.top_radius = 0.42
	outer_cyl.bottom_radius = 6.2
	outer_cyl.height = 66.0
	outer_cyl.radial_segments = 14
	outer_cyl.rings = 10
	outer_cyl.cap_top = false
	outer_cyl.cap_bottom = false
	_fire_outer = MeshInstance3D.new()
	_fire_outer.mesh = outer_cyl
	_fire_outer.material_override = _fire_mat
	_fire_outer.position = Vector3(0.0, -0.72, -34.5)
	_fire_outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_fire_outer.visible = false
	camera.add_child(_fire_outer)

	_fire_core_mat = ShaderMaterial.new()
	_fire_core_mat.shader = load("res://assets/shaders/fire_breath.gdshader")
	_fire_core_mat.set_shader_parameter("intensity", 0.0)
	var inner_cyl := CylinderMesh.new()
	inner_cyl.top_radius = 0.24
	inner_cyl.bottom_radius = 2.6
	inner_cyl.height = 48.0
	inner_cyl.radial_segments = 12
	inner_cyl.rings = 8
	inner_cyl.cap_top = false
	inner_cyl.cap_bottom = false
	_fire_inner = MeshInstance3D.new()
	_fire_inner.mesh = inner_cyl
	_fire_inner.material_override = _fire_core_mat
	_fire_inner.position = Vector3(0.0, -0.72, -25.5)
	_fire_inner.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_fire_inner.visible = false
	camera.add_child(_fire_inner)

	# Glowing rising fire embers/sparks
	var emb_mesh := SphereMesh.new()
	emb_mesh.radius = 0.22
	emb_mesh.height = 0.44
	emb_mesh.radial_segments = 6
	emb_mesh.rings = 4
	var emb_mat := ShaderMaterial.new()
	emb_mat.shader = load("res://assets/shaders/dragon_orb.gdshader")
	for ei in 14:
		var em := MeshInstance3D.new()
		em.mesh = emb_mesh
		em.material_override = emb_mat
		em.visible = false
		camera.add_child(em)
		_ember_nodes.append({ "node": em, "phase": float(ei) / 14.0, "ox": randf_range(-1.8, 1.8), "oy": randf_range(-0.6, 1.8) })

	# Sonic Roar Shockwave Ring
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 1.6
	ring_m.outer_radius = 2.0
	ring_m.rings = 20
	ring_m.ring_segments = 8
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://assets/shaders/sky_ring.gdshader")
	rmat.set_shader_parameter("ring_color", Color(1.0, 0.62, 0.22))
	_sonic_ring = MeshInstance3D.new()
	_sonic_ring.mesh = ring_m
	_sonic_ring.material_override = rmat
	_sonic_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_sonic_ring.visible = false
	camera.add_child(_sonic_ring)

func set_sun_dir(sdir: Vector3) -> void:
	if _dragon_mat:
		_dragon_mat.set_shader_parameter("sun_dir", sdir)

func reset_pose(pos: Vector3, start_yaw: float, start_pitch: float) -> void:
	global_position = pos
	yaw = start_yaw
	pitch = start_pitch
	roll = 0.0
	speed = cruise_speed
	vertical_vel = 0.0
	fire_stamina = 1.0
	_fire_intensity = 0.0
	_apply_transform()

func trigger_flap() -> void:
	if not active:
		return
	_flap_boost = 1.0
	vertical_vel = maxf(vertical_vel, 0.0) + 28.0
	speed = minf(speed + 16.0, max_speed)
	if audio:
		audio.play_wingbeat()
	flap_triggered.emit()

func trigger_roar() -> void:
	if not active or _roar_cooldown > 0.0:
		return
	_roar_cooldown = 1.4
	_shake_time = 0.58
	_shake_amp = 0.18
	_sonic_t = 0.0
	_sonic_ring.visible = true
	if audio:
		audio.play_roar()
	roar_triggered.emit()

func set_demo_fire(on: bool) -> void:
	demo_fire = on
	if on:
		_fire_intensity = 1.0
		_fire_outer.visible = true
		_fire_inner.visible = true
		_fire_mat.set_shader_parameter("intensity", 1.0)
		_fire_core_mat.set_shader_parameter("intensity", 1.0)
		_dragon_mat.set_shader_parameter("fire_glow", 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		touch_mode = true
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_mouse_delta += (event as InputEventMouseMotion).relative
	elif event is InputEventMouseButton and not touch_mode:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_SPACE:
			trigger_flap()
		elif kc == KEY_R:
			trigger_roar()

func _process(delta: float) -> void:
	if not active:
		if audio:
			audio.set_fire_active(false)
			audio.update_wind(0.15)
		return

	_roar_cooldown = maxf(_roar_cooldown - delta, 0.0)

	var steer_x := 0.0
	var steer_y := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		steer_y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		steer_y -= 1.0

	steer_x = clampf(steer_x + touch_steer.x, -1.0, 1.0)
	steer_y = clampf(steer_y - touch_steer.y, -1.0, 1.0)

	if _mouse_delta.length_squared() > 0.0:
		yaw -= _mouse_delta.x * 0.0026
		pitch = clampf(pitch - _mouse_delta.y * 0.0022, -1.18, 1.18)
		roll = lerpf(roll, clampf(-_mouse_delta.x * 0.018, -0.76, 0.76), clampf(delta * 8.5, 0.0, 1.0))
		_mouse_delta = Vector2.ZERO

	# Swoopy, responsive dragon turning & natural banking into curves
	yaw -= steer_x * 1.62 * delta
	pitch = clampf(pitch + steer_y * 1.24 * delta, -1.18, 1.18)
	var target_roll := -steer_x * 0.66
	if Input.is_key_pressed(KEY_Q):
		target_roll = 0.72
	elif Input.is_key_pressed(KEY_E):
		target_roll = -0.72
	roll = lerpf(roll, target_roll, clampf(delta * 5.8, 0.0, 1.0))

	var boosting := Input.is_key_pressed(KEY_SHIFT) or touch_boost
	var target_spd := max_speed if boosting else cruise_speed
	target_spd += -sin(pitch) * 44.0
	target_spd = clampf(target_spd, min_speed, max_speed + 24.0)
	speed = lerpf(speed, target_spd, clampf(delta * (3.6 if boosting else 2.0), 0.0, 1.0))

	vertical_vel = lerpf(vertical_vel, 0.0, clampf(delta * 2.4, 0.0, 1.0))
	_apply_transform()

	var fwd := -global_transform.basis.z
	global_position += (fwd * speed + Vector3.UP * vertical_vel) * delta

	if global_position.y < 10.0:
		global_position.y = 10.0
		if pitch < 0.0:
			pitch = lerpf(pitch, 0.08, delta * 8.0)
	elif global_position.y > 740.0:
		global_position.y = 740.0
	global_position.x = clampf(global_position.x, -1700.0, 1700.0)
	global_position.z = clampf(global_position.z, -1700.0, 1700.0)

	# Juicy dynamic FOV punch during dives & boosts
	speed_ratio = clampf((speed - min_speed) / (max_speed - min_speed), 0.0, 1.25)
	camera.fov = lerpf(camera.fov, lerpf(72.0, 95.0, clampf(speed_ratio, 0.0, 1.0)), clampf(delta * 5.5, 0.0, 1.0))
	if audio:
		audio.update_wind(speed_ratio)

	var mouse_fire := (not touch_mode) and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var want_fire := demo_fire or mouse_fire or Input.is_key_pressed(KEY_F) or touch_fire
	if want_fire and fire_stamina > 0.02:
		is_breathing_fire = true
		fire_stamina = maxf(fire_stamina - delta * 0.25, 0.0)
	else:
		is_breathing_fire = false
		fire_stamina = minf(fire_stamina + delta * 0.22, 1.0)

	_fire_intensity = lerpf(_fire_intensity, 1.0 if is_breathing_fire else 0.0, clampf(delta * 12.0, 0.0, 1.0))
	var fire_vis := _fire_intensity > 0.03
	_fire_outer.visible = fire_vis
	_fire_inner.visible = fire_vis
	_fire_mat.set_shader_parameter("intensity", _fire_intensity)
	_fire_core_mat.set_shader_parameter("intensity", _fire_intensity * 1.15)
	_dragon_mat.set_shader_parameter("fire_glow", _fire_intensity)
	if audio:
		audio.set_fire_active(is_breathing_fire)

	# Animate rising glowing embers while breathing fire
	for e in _ember_nodes:
		var en: MeshInstance3D = e["node"]
		en.visible = fire_vis
		if fire_vis:
			var p: float = fmod(float(e["phase"]) + delta * 1.6, 1.0)
			e["phase"] = p
			en.position = Vector3(float(e["ox"]) * (0.3 + p * 2.2), -0.65 + p * 2.8 + float(e["oy"]) * p, -3.0 - p * 44.0)
			var esc := (1.0 - p) * 1.15 * _fire_intensity
			en.scale = Vector3(esc, esc, esc)

	_flap_boost = maxf(_flap_boost - delta * 1.9, 0.0)
	_flap_phase += delta * (9.5 if _flap_boost > 0.05 else 1.9)
	var flap_ang := sin(_flap_phase) * (0.50 * _flap_boost + 0.055)
	var tuck := 0.36 if boosting else 0.0
	if _wing_left and _wing_right:
		_wing_left.rotation = Vector3(-0.08 - tuck * 0.4, 0.14 + tuck, -flap_ang + roll * 0.24)
		_wing_right.rotation = Vector3(-0.08 - tuck * 0.4, -0.14 - tuck, flap_ang + roll * 0.24)
	if _snout_node:
		var fire_dip := -0.06 * _fire_intensity
		var roar_lift := 0.12 if _shake_time > 0.1 else 0.0
		_snout_node.position.y = -0.90 + sin(_flap_phase * 0.5) * 0.018 + fire_dip + roar_lift

	if _sonic_t < 1.0:
		_sonic_t += delta * 2.2
		_sonic_ring.position = Vector3(0.0, -0.4, -4.0 - _sonic_t * 48.0)
		var sc := 1.0 + _sonic_t * 14.0
		_sonic_ring.scale = Vector3(sc, sc, sc)
		if _sonic_t >= 1.0:
			_sonic_ring.visible = false

	# Roar shake + subtle fire-breath rumble
	var shake := Vector3.ZERO
	if _shake_time > 0.0:
		_shake_time = maxf(_shake_time - delta, 0.0)
		shake += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake_amp * (_shake_time / 0.58)
	if _fire_intensity > 0.15:
		shake += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * 0.025 * _fire_intensity
	camera.position = shake

func _apply_transform() -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	global_transform = Transform3D(b, global_position)

func get_fire_ray_origin() -> Vector3:
	return camera.global_position + (-camera.global_transform.basis.z) * 4.0

func get_fire_ray_dir() -> Vector3:
	return -camera.global_transform.basis.z
