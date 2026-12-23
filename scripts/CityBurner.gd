class_name CityBurner
extends Node3D
## Manages destructible skyscrapers & landmarks, pooled MultiMesh flames, rising black smoke plumes,
## drifting glowing embers, ground scorch fires, and animated pedestrians who panic & scatter from dragon fire!

const MAX_FLAMES := 260
const MAX_SMOKE := 280
const MAX_EMBERS := 220
const MAX_GROUND_FIRES := 48
const MAX_PEOPLE := 360

var _city_mm: MultiMesh
var _buildings: Array = []    # { idx, pos, size, rot_y, seed, burn, collapse, is_burning, is_destroyed }
var _landmarks: Array = []    # { name, pos, radius, height, mat, burn, is_burning, is_destroyed, announced }

var _flames_mm: MultiMesh
var _smoke_mm: MultiMesh
var _embers_mm: MultiMesh
var _ground_mm: MultiMesh
var _people_walk_mm: MultiMesh
var _people_panic_mm: MultiMesh

var _ground_fires: Array = [] # { pos, size, life, max_life, phase }
var _embers: Array = []       # { pos, vel, phase, size }
var _people: Array = []       # { pos, dir, speed, panic_timer, phase, height }
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _ground_fire_cooldown := 0.0

var burning_count := 0
var destroyed_count := 0
var total_count := 1
var inferno_level := 0.0

func setup(city_mmi: MultiMeshInstance3D, blocks: Array, landmarks: Array, people_zones: Array, seed_val: int) -> void:
	_rng.seed = seed_val
	_city_mm = city_mmi.multimesh
	_buildings.clear()
	_landmarks.clear()
	_ground_fires.clear()
	_embers.clear()
	_people.clear()

	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var sd := _rng.randf()
		_buildings.append({
			"idx": i,
			"pos": b["pos"],
			"size": b["size"],
			"rot_y": b.get("rot_y", 0.0),
			"seed": sd,
			"burn": 0.0,
			"collapse": 0.0,
			"is_burning": false,
			"is_destroyed": false,
			"tilt_axis": Vector3.RIGHT,
			"tilt_angle": 0.0,
			"target_tilt": 0.0,
		})
		_city_mm.set_instance_custom_data(i, Color(0.0, sd, 0.0, 0.0))

	for lm in landmarks:
		_landmarks.append({
			"name": lm["name"],
			"pos": lm["pos"],
			"radius": lm.get("radius", 65.0),
			"height": lm.get("height", 110.0),
			"mat": lm.get("mat", null),
			"burn": 0.0,
			"is_burning": false,
			"is_destroyed": false,
			"announced": false,
		})

	total_count = maxi(1, _buildings.size() + _landmarks.size())
	_build_vfx_multimeshes()
	_spawn_pedestrians(people_zones)

func _build_vfx_multimeshes() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)

	# 1. Pooled Billboard Flames
	_flames_mm = MultiMesh.new()
	_flames_mm.transform_format = MultiMesh.TRANSFORM_3D
	_flames_mm.use_custom_data = true
	_flames_mm.mesh = quad
	_flames_mm.instance_count = MAX_FLAMES
	var fmat := ShaderMaterial.new()
	fmat.shader = load("res://assets/shaders/billboard_fire.gdshader")
	fmat.set_shader_parameter("flame_tex", load("res://assets/textures/flame_puff.png"))
	var fmmi := MultiMeshInstance3D.new()
	fmmi.name = "CityFlamesMM"
	fmmi.multimesh = _flames_mm
	fmmi.material_override = fmat
	add_child(fmmi)

	# 2. Pooled Billboard Rising Black Smoke Plumes
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_smoke_mm.use_custom_data = true
	_smoke_mm.mesh = quad
	_smoke_mm.instance_count = MAX_SMOKE
	var smat := ShaderMaterial.new()
	smat.shader = load("res://assets/shaders/billboard_smoke.gdshader")
	smat.set_shader_parameter("smoke_tex", load("res://assets/textures/smoke_puff.png"))
	var smmi := MultiMeshInstance3D.new()
	smmi.name = "CitySmokeMM"
	smmi.multimesh = _smoke_mm
	smmi.material_override = smat
	add_child(smmi)

	# 3. Drifting Glowing Ash & Embers
	_embers_mm = MultiMesh.new()
	_embers_mm.transform_format = MultiMesh.TRANSFORM_3D
	_embers_mm.use_custom_data = true
	_embers_mm.mesh = quad
	_embers_mm.instance_count = MAX_EMBERS
	var emmi := MultiMeshInstance3D.new()
	emmi.name = "CityEmbersMM"
	emmi.multimesh = _embers_mm
	emmi.material_override = fmat
	add_child(emmi)

	# 4. Ground Fire / Scorch Patches on Streets & Bridges
	_ground_mm = MultiMesh.new()
	_ground_mm.transform_format = MultiMesh.TRANSFORM_3D
	_ground_mm.use_custom_data = true
	_ground_mm.mesh = quad
	_ground_mm.instance_count = MAX_GROUND_FIRES
	var gmmi := MultiMeshInstance3D.new()
	gmmi.name = "GroundFiresMM"
	gmmi.multimesh = _ground_mm
	gmmi.material_override = fmat
	add_child(gmmi)

	# Zero out all VFX slots initially
	var hide_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -500.0, 0.0))
	for i in MAX_FLAMES:
		_flames_mm.set_instance_transform(i, hide_xf)
		_flames_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in MAX_SMOKE:
		_smoke_mm.set_instance_transform(i, hide_xf)
		_smoke_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in MAX_EMBERS:
		_embers_mm.set_instance_transform(i, hide_xf)
		_embers_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
		_embers.append({
			"pos": Vector3(_rng.randf_range(-420.0, 420.0), _rng.randf_range(8.0, 180.0), _rng.randf_range(-380.0, 380.0)),
			"vel": Vector3(_rng.randf_range(-6.0, 6.0), _rng.randf_range(7.0, 16.0), _rng.randf_range(-6.0, 6.0)),
			"phase": _rng.randf(),
			"size": _rng.randf_range(1.4, 3.6),
		})
	for i in MAX_GROUND_FIRES:
		_ground_mm.set_instance_transform(i, hide_xf)
		_ground_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))

func _add_limb_box(st: SurfaceTool, center: Vector3, size: Vector3, rot_x: float, rot_z: float, part_uv: float) -> void:
	var h := size * 0.5
	var b := Basis(Vector3.RIGHT, rot_x) * Basis(Vector3.BACK, rot_z)
	var corners := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	for i in 8:
		corners[i] = center + b * corners[i]
	var faces := [
		[4, 5, 6, 7, Vector3(0, 0, 1)],
		[1, 0, 3, 2, Vector3(0, 0, -1)],
		[5, 1, 2, 6, Vector3(1, 0, 0)],
		[0, 4, 7, 3, Vector3(-1, 0, 0)],
		[7, 6, 2, 3, Vector3(0, 1, 0)],
		[0, 1, 5, 4, Vector3(0, -1, 0)],
	]
	var uv := Vector2(part_uv, 0.5)
	for f in faces:
		var n: Vector3 = (b * f[4]).normalized()
		var idx: Array = [f[0], f[1], f[2], f[0], f[2], f[3]]
		for vi in idx:
			st.set_normal(n)
			st.set_uv(uv)
			st.add_vertex(corners[vi])

func _build_person_mesh(is_panic: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# UV.x part IDs: 0.12 = skin, 0.36 = hair/cap, 0.62 = jacket/torso, 0.88 = trousers/legs
	# Sculpted human figure (~3.2m hero readability from low dragon swoops!)
	# Head + hair/cap
	_add_limb_box(st, Vector3(0.0, 2.75, 0.02), Vector3(0.54, 0.56, 0.52), 0.0, 0.0, 0.12)
	_add_limb_box(st, Vector3(0.0, 3.00, -0.02), Vector3(0.58, 0.24, 0.56), 0.0, 0.0, 0.36)
	# Neck
	_add_limb_box(st, Vector3(0.0, 2.40, 0.0), Vector3(0.26, 0.22, 0.26), 0.0, 0.0, 0.12)
	# Torso / Jacket (leaning forward slightly when sprinting in panic!)
	var lean := 0.22 if is_panic else 0.04
	_add_limb_box(st, Vector3(0.0, 1.78, 0.04 if is_panic else 0.0), Vector3(0.86, 1.06, 0.48), lean, 0.0, 0.62)
	# Pelvis / waist
	_add_limb_box(st, Vector3(0.0, 1.18, 0.0), Vector3(0.76, 0.28, 0.44), 0.0, 0.0, 0.88)

	if is_panic:
		# Raised flailing arms + wide pumping sprint stride!
		_add_limb_box(st, Vector3(-0.62, 2.48, 0.12), Vector3(0.26, 0.94, 0.26), -0.35, 0.48, 0.62)
		_add_limb_box(st, Vector3(-0.82, 2.98, 0.24), Vector3(0.24, 0.24, 0.24), 0.0, 0.0, 0.12)
		_add_limb_box(st, Vector3(0.62, 2.52, -0.06), Vector3(0.26, 0.94, 0.26), 0.28, -0.52, 0.62)
		_add_limb_box(st, Vector3(0.84, 3.02, -0.18), Vector3(0.24, 0.24, 0.24), 0.0, 0.0, 0.12)
		# Pumping sprint legs
		_add_limb_box(st, Vector3(-0.24, 0.56, 0.28), Vector3(0.32, 1.16, 0.32), -0.55, 0.0, 0.88)
		_add_limb_box(st, Vector3(0.24, 0.56, -0.26), Vector3(0.32, 1.16, 0.32), 0.55, 0.0, 0.88)
	else:
		# Natural walking arms + stride
		_add_limb_box(st, Vector3(-0.56, 1.72, 0.10), Vector3(0.24, 0.92, 0.24), -0.28, 0.10, 0.62)
		_add_limb_box(st, Vector3(-0.58, 1.24, 0.22), Vector3(0.22, 0.22, 0.22), 0.0, 0.0, 0.12)
		_add_limb_box(st, Vector3(0.56, 1.72, -0.10), Vector3(0.24, 0.92, 0.24), 0.28, -0.10, 0.62)
		_add_limb_box(st, Vector3(0.58, 1.24, -0.22), Vector3(0.22, 0.22, 0.22), 0.0, 0.0, 0.12)
		# Walking legs
		_add_limb_box(st, Vector3(-0.22, 0.56, 0.12), Vector3(0.30, 1.14, 0.30), -0.24, 0.0, 0.88)
		_add_limb_box(st, Vector3(0.22, 0.56, -0.12), Vector3(0.30, 1.14, 0.30), 0.24, 0.0, 0.88)

	return st.commit()

func _spawn_pedestrians(zones: Array) -> void:
	var walk_mesh := _build_person_mesh(false)
	var panic_mesh := _build_person_mesh(true)

	_people_walk_mm = MultiMesh.new()
	_people_walk_mm.transform_format = MultiMesh.TRANSFORM_3D
	_people_walk_mm.use_colors = true
	_people_walk_mm.use_custom_data = true
	_people_walk_mm.mesh = walk_mesh
	_people_walk_mm.instance_count = MAX_PEOPLE

	_people_panic_mm = MultiMesh.new()
	_people_panic_mm.transform_format = MultiMesh.TRANSFORM_3D
	_people_panic_mm.use_colors = true
	_people_panic_mm.use_custom_data = true
	_people_panic_mm.mesh = panic_mesh
	_people_panic_mm.instance_count = MAX_PEOPLE

	var coat_colors := [
		Color(0.84, 0.20, 0.18), Color(0.18, 0.42, 0.82), Color(0.92, 0.78, 0.18), # Red, Blue, Hi-Vis Yellow
		Color(0.86, 0.84, 0.78), Color(0.18, 0.22, 0.28), Color(0.68, 0.32, 0.64), # Cream, Navy Suit, Plum
		Color(0.22, 0.58, 0.38), Color(0.92, 0.48, 0.14), Color(0.46, 0.32, 0.22), # Emerald, Hi-Vis Orange, Trench Brown
		Color(0.32, 0.62, 0.78), Color(0.76, 0.26, 0.42), Color(0.36, 0.38, 0.42), # Sky, Burgundy, Charcoal
	]

	var hide_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -500.0, 0.0))

	for i in MAX_PEOPLE:
		var z: Dictionary = zones[i % zones.size()]
		var center: Vector3 = z["pos"]
		var spread: Vector2 = z["spread"]
		var px := center.x + _rng.randf_range(-spread.x, spread.x)
		var pz := center.z + _rng.randf_range(-spread.y, spread.y)
		var ang := _rng.randf_range(0.0, TAU)
		var h := _rng.randf_range(0.85, 1.18)
		var col: Color = coat_colors[_rng.randi() % coat_colors.size()]
		var cust := Color(_rng.randf(), _rng.randf(), _rng.randf(), 0.0)
		_people.append({
			"pos": Vector3(px, center.y, pz),
			"home": center,
			"spread": spread,
			"dir": Vector2(cos(ang), sin(ang)),
			"speed": _rng.randf_range(3.8, 6.8),
			"panic": 0.0,
			"phase": _rng.randf_range(0.0, TAU),
			"scale": h,
			"custom": cust,
		})
		_people_walk_mm.set_instance_color(i, col)
		_people_walk_mm.set_instance_custom_data(i, cust)
		_people_panic_mm.set_instance_color(i, col)
		_people_panic_mm.set_instance_custom_data(i, Color(cust.r, cust.g, cust.b, 1.0))

		var basis := Basis(Vector3.UP, atan2(cos(ang), sin(ang))).scaled(Vector3(h, h, h))
		_people_walk_mm.set_instance_transform(i, Transform3D(basis, Vector3(px, center.y, pz)))
		_people_panic_mm.set_instance_transform(i, hide_xf)

	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://assets/shaders/pedestrian.gdshader")

	var wmmi := MultiMeshInstance3D.new()
	wmmi.name = "CityPedestriansWalkMM"
	wmmi.multimesh = _people_walk_mm
	wmmi.material_override = pmat
	add_child(wmmi)

	var pmmi := MultiMeshInstance3D.new()
	pmmi.name = "CityPedestriansPanicMM"
	pmmi.multimesh = _people_panic_mm
	pmmi.material_override = pmat
	add_child(pmmi)

func apply_fire_cone(origin: Vector3, forward: Vector3, dt: float) -> void:
	var max_dist := 290.0
	var min_dot := 0.78 # Forgiving ~38 deg half-angle cone so sweeping fire feels awesome!

	for b in _buildings:
		if b["is_destroyed"]:
			continue
		var sz: Vector3 = b["size"]
		var target: Vector3 = b["pos"] + Vector3(0.0, sz.y * 0.52, 0.0)
		var to_b := target - origin
		var d := to_b.length()
		if d < max_dist and d > 4.0:
			var align := to_b.normalized().dot(forward)
			if align > min_dot or d < 55.0:
				var dmg := (0.48 + 0.45 * clampf(1.0 - d / max_dist, 0.0, 1.0)) * dt
				b["burn"] = minf(1.0, b["burn"] + dmg)
				b["is_burning"] = true

	for lm in _landmarks:
		if lm["is_destroyed"]:
			continue
		var to_l: Vector3 = lm["pos"] - origin
		var d := to_l.length()
		if d < max_dist + lm["radius"] * 0.5:
			var align := to_l.normalized().dot(forward)
			if align > min_dot - 0.06 or d < lm["radius"]:
				lm["burn"] = minf(1.0, lm["burn"] + 0.34 * dt)
				lm["is_burning"] = true

	# Drop glowing ground fire patches wherever dragon fire aims toward streets/bridges
	_ground_fire_cooldown -= dt
	if _ground_fire_cooldown <= 0.0 and forward.y < 0.05:
		var t_hit := clampf((origin.y - 2.0) / maxf(-forward.y, 0.14), 25.0, 240.0)
		var gpos := origin + forward * t_hit
		gpos.y = 4.5
		_add_ground_fire(gpos, _rng.randf_range(12.0, 22.0))
		_ground_fire_cooldown = 0.22

	_panic_people_near(origin + forward * 75.0, 175.0)

func apply_roar_blast(origin: Vector3, radius: float = 230.0) -> int:
	var hit_count := 0
	for b in _buildings:
		if b["is_destroyed"]:
			continue
		var sz: Vector3 = b["size"]
		var target: Vector3 = b["pos"] + Vector3(0.0, sz.y * 0.45, 0.0)
		var d := target.distance_to(origin)
		if d < radius:
			var falloff := clampf(1.0 - d / radius, 0.25, 1.0)
			b["burn"] = minf(1.0, b["burn"] + 0.68 * falloff)
			b["is_burning"] = true
			var push := Vector3(b["pos"].x - origin.x, 0.0, b["pos"].z - origin.z)
			if push.length_squared() < 1.0:
				push = Vector3.FORWARD
			var axis := Vector3.UP.cross(push.normalized()).normalized()
			b["tilt_axis"] = axis
			b["target_tilt"] = maxf(b["target_tilt"], deg_to_rad(_rng.randf_range(18.0, 38.0) * (0.55 + 0.45 * falloff)))
			hit_count += 1

	for lm in _landmarks:
		if lm["is_destroyed"]:
			continue
		var d: float = lm["pos"].distance_to(origin)
		if d < radius + lm["radius"] * 0.5:
			lm["burn"] = minf(1.0, lm["burn"] + 0.36)
			lm["is_burning"] = true
			hit_count += 1

	# Scatter several fiery ground patches beneath the dragon roar
	for k in 5:
		var ang := float(k) * (TAU / 5.0) + _rng.randf_range(-0.3, 0.3)
		var dist := _rng.randf_range(22.0, 95.0)
		_add_ground_fire(Vector3(origin.x + cos(ang) * dist, 4.5, origin.z + sin(ang) * dist), _rng.randf_range(14.0, 26.0))

	_panic_people_near(origin, 260.0)
	return hit_count

func _add_ground_fire(pos: Vector3, size: float) -> void:
	if _ground_fires.size() >= MAX_GROUND_FIRES:
		_ground_fires.pop_front()
	_ground_fires.append({
		"pos": pos, "size": size, "life": 0.0, "max_life": _rng.randf_range(14.0, 24.0), "phase": _rng.randf()
	})

func _panic_people_near(center: Vector3, radius: float) -> void:
	var c2 := Vector2(center.x, center.z)
	for p in _people:
		var p2 := Vector2(p["pos"].x, p["pos"].z)
		var diff := p2 - c2
		var d := diff.length()
		if d < radius:
			p["panic"] = maxf(p["panic"], _rng.randf_range(5.0, 9.0))
			if d > 0.5:
				p["dir"] = diff.normalized()

func ignite_demo_inferno(focus_pos: Vector3, radius: float = 280.0) -> void:
	# Helper used in automated v4 showcase screenshots to show an epic live burning city!
	for b in _buildings:
		var d: float = b["pos"].distance_to(focus_pos)
		if d < radius:
			var f := clampf(1.0 - d / radius, 0.15, 1.0)
			if _rng.randf() < 0.72 * f + 0.18:
				b["is_burning"] = true
				b["burn"] = clampf(_rng.randf_range(0.38, 0.96) * f + 0.22, 0.25, 1.0)
				if b["burn"] >= 0.86:
					b["is_destroyed"] = true
					b["collapse"] = _rng.randf_range(0.25, 0.82)
					var push := Vector3(b["pos"].x - focus_pos.x, 0.0, b["pos"].z - focus_pos.z)
					b["tilt_axis"] = Vector3.UP.cross(push.normalized() if push.length_squared() > 1.0 else Vector3.FORWARD).normalized()
					b["target_tilt"] = deg_to_rad(_rng.randf_range(20.0, 36.0))
					b["tilt_angle"] = b["target_tilt"] * 0.85
	for lm in _landmarks:
		if lm["pos"].distance_to(focus_pos) < radius * 1.05:
			lm["is_burning"] = true
			lm["burn"] = _rng.randf_range(0.45, 0.85)
			lm["announced"] = true
	for k in 14:
		var ang := float(k) * (TAU / 14.0)
		var dist := _rng.randf_range(28.0, radius * 0.72)
		_add_ground_fire(Vector3(focus_pos.x + cos(ang) * dist, 5.0, focus_pos.z + sin(ang) * dist), _rng.randf_range(16.0, 28.0))
	_panic_people_near(focus_pos, radius * 1.2)
	step(0.05, focus_pos + Vector3(0.0, 60.0, 0.0), 60.0, true, false)

func step(dt: float, dragon_pos: Vector3, dragon_alt: float, _is_firing: bool, _roar_active: bool) -> Dictionary:
	_time += dt
	var newly_destroyed := 0
	var collapse_positions: Array = []
	var landmark_callouts: Array = []
	var active_burning := 0
	var total_destroyed := 0

	var burning_sources: Array = []

	# 1. Advance burning skyscrapers & smooth collapse
	for b in _buildings:
		if b["is_burning"]:
			if not b["is_destroyed"]:
				b["burn"] = minf(1.0, b["burn"] + dt * 0.14)
				if b["burn"] >= 1.0:
					b["is_destroyed"] = true
					newly_destroyed += 1
					var sz0: Vector3 = b["size"]
					collapse_positions.append(b["pos"] + Vector3(0.0, sz0.y * 0.55, 0.0))
				else:
					active_burning += 1
			else:
				total_destroyed += 1
				if b["collapse"] < 1.0:
					b["collapse"] = minf(1.0, b["collapse"] + dt * 0.46)
				if b["tilt_angle"] < b["target_tilt"]:
					b["tilt_angle"] = minf(b["target_tilt"], b["tilt_angle"] + dt * 1.45)
				var sz: Vector3 = b["size"]
				var col_h := sz.y * lerpf(1.0, 0.08, b["collapse"])
				var basis := Basis(b["tilt_axis"], b["tilt_angle"]) * Basis(Vector3.UP, b["rot_y"])
				basis = basis.scaled(Vector3(sz.x, col_h, sz.z))
				_city_mm.set_instance_transform(b["idx"], Transform3D(basis, b["pos"] + Vector3(0.0, col_h * 0.42, 0.0)))

			if not b["is_destroyed"] and b["target_tilt"] > 0.01 and b["tilt_angle"] < b["target_tilt"]:
				b["tilt_angle"] = minf(b["target_tilt"], b["tilt_angle"] + dt * 1.55)
				var sz_t: Vector3 = b["size"]
				var b_t := (Basis(b["tilt_axis"], b["tilt_angle"]) * Basis(Vector3.UP, b["rot_y"])).scaled(sz_t)
				_city_mm.set_instance_transform(b["idx"], Transform3D(b_t, b["pos"] + Vector3(0.0, sz_t.y * 0.46, 0.0)))
			_city_mm.set_instance_custom_data(b["idx"], Color(b["burn"], b["seed"], b["collapse"], 1.0))

			# Prioritize nearby burning buildings for flame/smoke plume slots
			var sz2: Vector3 = b["size"]
			var cur_h := sz2.y * lerpf(1.0, 0.24, b["collapse"])
			burning_sources.append({
				"pos": b["pos"],
				"top_y": b["pos"].y + cur_h,
				"size": maxf(sz2.x, sz2.z),
				"burn": b["burn"],
				"destroyed": b["is_destroyed"],
				"seed": b["seed"],
				"dist": b["pos"].distance_squared_to(dragon_pos),
			})

	# 2. Advance burning iconic landmarks
	for lm in _landmarks:
		if lm["is_burning"]:
			if not lm["announced"]:
				lm["announced"] = true
				landmark_callouts.append("%s IN FLAMES!" % String(lm["name"]).to_upper())
			if not lm["is_destroyed"]:
				lm["burn"] = minf(1.0, lm["burn"] + dt * 0.11)
				if lm["burn"] >= 1.0:
					lm["is_destroyed"] = true
					newly_destroyed += 1
					collapse_positions.append(lm["pos"])
					landmark_callouts.append("%s ENGULFED!" % String(lm["name"]).to_upper())
				else:
					active_burning += 1
			else:
				total_destroyed += 1
			if lm["mat"] is ShaderMaterial:
				(lm["mat"] as ShaderMaterial).set_shader_parameter("burn_amount", lm["burn"])
			burning_sources.append({
				"pos": Vector3(lm["pos"].x, 1.0, lm["pos"].z),
				"top_y": lm["pos"].y + lm["height"] * 0.28,
				"size": lm["radius"] * 0.45,
				"burn": lm["burn"],
				"destroyed": lm["is_destroyed"],
				"seed": 0.42,
				"dist": lm["pos"].distance_squared_to(dragon_pos) * 0.4, # Always prioritize hero landmarks!
			})

	burning_sources.sort_custom(func(a, b): return a["dist"] < b["dist"])

	# 3. Populate pooled Billboard Flames & Towering Black Smoke Plumes
	var hide_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -500.0, 0.0))
	var f_idx := 0
	var s_idx := 0

	for src in burning_sources:
		if f_idx >= MAX_FLAMES and s_idx >= MAX_SMOKE:
			break
		var base_p: Vector3 = src["pos"]
		var top_y: float = src["top_y"]
		var w: float = clampf(src["size"], 16.0, 44.0)
		var b_amt: float = src["burn"]
		var sd: float = src["seed"]
		var is_dest: bool = src["destroyed"]

		var flames_for := 1 if is_dest else 3
		for k in flames_for:
			if f_idx >= MAX_FLAMES:
				break
			var ang := sd * TAU + float(k) * 2.1
			var rad := w * (0.18 if k == 0 else 0.42)
			var fy := top_y + (w * 0.32 if k == 0 else -w * 0.45 * float(k))
			fy = maxf(fy, 10.0)
			var fsz := w * (1.65 if k == 0 else 1.20) * (0.75 + 0.55 * b_amt)
			var pos := Vector3(base_p.x + cos(ang) * rad, fy, base_p.z + sin(ang) * rad)
			_flames_mm.set_instance_transform(f_idx, Transform3D(Basis.IDENTITY.scaled(Vector3(fsz, fsz * 1.38, fsz)), pos))
			_flames_mm.set_instance_custom_data(f_idx, Color(sd + float(k) * 0.31, 0.85 + 0.35 * b_amt, 1.0, 1.0))
			f_idx += 1

		for k in 3:
			if s_idx >= MAX_SMOKE:
				break
			var cycle := fmod(_time * 0.22 + sd * 5.0 + float(k) * 0.333, 1.0)
			var sy := top_y + 12.0 + cycle * 115.0
			var drift_x := sin(_time * 0.4 + sd * 11.0 + cycle * 3.0) * 14.0 + cycle * 24.0
			var drift_z := cos(_time * 0.35 + sd * 7.0) * 10.0 - cycle * 12.0
			var ssz := w * (1.55 + cycle * 2.45)
			var alpha := sin(cycle * PI) * (0.82 if is_dest else 0.94)
			var under := (1.0 - cycle) * b_amt
			_smoke_mm.set_instance_transform(s_idx, Transform3D(Basis.IDENTITY.scaled(Vector3(ssz, ssz, ssz)), Vector3(base_p.x + drift_x, sy, base_p.z + drift_z)))
			_smoke_mm.set_instance_custom_data(s_idx, Color(sd + float(k) * 0.27, alpha, under, 1.0))
			s_idx += 1

	while f_idx < MAX_FLAMES:
		_flames_mm.set_instance_transform(f_idx, hide_xf)
		f_idx += 1
	while s_idx < MAX_SMOKE:
		_smoke_mm.set_instance_transform(s_idx, hide_xf)
		s_idx += 1

	# 4. Update Ground Fire Patches
	var gf_i := 0
	var keep_gf: Array = []
	for gf in _ground_fires:
		gf["life"] += dt
		if gf["life"] < gf["max_life"]:
			keep_gf.append(gf)
			if gf_i < MAX_GROUND_FIRES:
				var fade := 1.0 - smoothstep_f(0.7, 1.0, gf["life"] / gf["max_life"])
				var sz: float = gf["size"]
				_ground_mm.set_instance_transform(gf_i, Transform3D(Basis.IDENTITY.scaled(Vector3(sz, sz * 1.25, sz)), gf["pos"]))
				_ground_mm.set_instance_custom_data(gf_i, Color(gf["phase"], fade * 0.95, 1.0, 1.0))
				gf_i += 1
	_ground_fires = keep_gf
	while gf_i < MAX_GROUND_FIRES:
		_ground_mm.set_instance_transform(gf_i, hide_xf)
		gf_i += 1

	# 5. Update Drifting Glowing Skyrim Ash & Embers
	burning_count = active_burning
	destroyed_count = total_destroyed
	var pct := clampf(float(destroyed_count) / float(total_count), 0.0, 1.0)
	inferno_level = clampf((float(burning_count) * 0.035 + pct * 1.25), 0.0, 1.0)
	var active_embers := int(lerpf(18.0, float(MAX_EMBERS), clampf(inferno_level * 1.4, 0.0, 1.0)))
	for i in MAX_EMBERS:
		if i < active_embers:
			var e: Dictionary = _embers[i]
			e["pos"] += e["vel"] * dt
			e["pos"].x += sin(_time * 1.4 + e["phase"] * 12.0) * 5.0 * dt
			if e["pos"].y > 230.0 or e["pos"].distance_squared_to(dragon_pos) > 480.0 * 480.0:
				e["pos"] = Vector3(
					dragon_pos.x + _rng.randf_range(-240.0, 240.0),
					_rng.randf_range(8.0, 95.0),
					dragon_pos.z + _rng.randf_range(-240.0, 240.0)
				)
			var esz: float = e["size"]
			_embers_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(esz, esz, esz)), e["pos"]))
			_embers_mm.set_instance_custom_data(i, Color(e["phase"], 0.85, 1.0, 1.0))
		else:
			_embers_mm.set_instance_transform(i, hide_xf)

	# 6. Update Articulated Reactive City Pedestrians (Walk vs Panicked Sprint)
	if dragon_alt < 105.0:
		_panic_people_near(dragon_pos, 130.0)
	for i in _people.size():
		var p: Dictionary = _people[i]
		var spd: float = p["speed"]
		var is_panicked: bool = p["panic"] > 0.0
		if is_panicked:
			p["panic"] = maxf(0.0, p["panic"] - dt)
			spd *= 3.4
		p["pos"].x += p["dir"].x * spd * dt
		p["pos"].z += p["dir"].y * spd * dt
		var home: Vector3 = p["home"]
		var spr: Vector2 = p["spread"]
		if absf(p["pos"].x - home.x) > spr.x * 1.35:
			p["dir"].x = -signf(p["pos"].x - home.x)
		if absf(p["pos"].z - home.z) > spr.y * 1.35:
			p["dir"].y = -signf(p["pos"].z - home.z)
		var bob_freq := 16.0 if is_panicked else 7.2
		var bob := absf(sin(_time * bob_freq + p["phase"])) * (0.52 if is_panicked else 0.20)
		var sway := sin(_time * bob_freq * 0.5 + p["phase"]) * (0.14 if is_panicked else 0.06)
		var sc: float = p["scale"]
		var facing := atan2(p["dir"].x, p["dir"].y)
		var basis := (Basis(Vector3.UP, facing) * Basis(Vector3.FORWARD, sway)).scaled(Vector3(sc, sc, sc))
		var xf := Transform3D(basis, Vector3(p["pos"].x, home.y + bob, p["pos"].z))
		if is_panicked:
			_people_panic_mm.set_instance_transform(i, xf)
			_people_walk_mm.set_instance_transform(i, hide_xf)
		else:
			_people_walk_mm.set_instance_transform(i, xf)
			_people_panic_mm.set_instance_transform(i, hide_xf)

	var lm_destroyed := 0
	for lm in _landmarks:
		if lm["is_destroyed"]:
			lm_destroyed += 1
	return {
		"burning": burning_count,
		"destroyed": destroyed_count,
		"total": total_count,
		"remaining": maxi(0, total_count - destroyed_count),
		"landmarks_destroyed": lm_destroyed,
		"landmarks_total": _landmarks.size(),
		"destroyed_pct": int(round(pct * 100.0)),
		"newly_destroyed": newly_destroyed,
		"collapse_positions": collapse_positions,
		"landmark_callouts": landmark_callouts,
		"inferno_level": inferno_level,
	}

static func smoothstep_f(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(e1 - e0, 0.0001), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func get_nearest_intact_info(from_pos: Vector3) -> Dictionary:
	var best_d2 := 1e18
	var best_pos := Vector3.ZERO
	var rem := 0
	for lm in _landmarks:
		if not lm["is_destroyed"]:
			rem += 1
			var d2 := from_pos.distance_squared_to(lm["pos"])
			if d2 < best_d2:
				best_d2 = d2
				best_pos = lm["pos"]
	for b in _buildings:
		if not b["is_destroyed"]:
			rem += 1
			var d2 := from_pos.distance_squared_to(b["pos"])
			if d2 < best_d2:
				best_d2 = d2
				best_pos = b["pos"]
	return { "remaining": rem, "pos": best_pos, "dist": sqrt(best_d2) if rem > 0 else 0.0 }
