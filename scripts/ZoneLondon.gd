class_name ZoneLondon
extends RefCounted

static func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Zone_London"

	var theme := {
		"sun_dir": Vector3(-0.72, 0.22, -0.66).normalized(),
		"sun_color": Color(1.0, 0.80, 0.56),
		"ambient_color": Color(0.28, 0.32, 0.44),
		"fog_color": Color(0.76, 0.55, 0.42),
		"zenith_color": Color(0.08, 0.14, 0.26),
		"mid_color": Color(0.32, 0.34, 0.46),
		"horizon_color": Color(0.86, 0.56, 0.38),
		"nadir_color": Color(0.07, 0.08, 0.12),
		"water_deep": Color(0.04, 0.08, 0.12),
		"water_shallow": Color(0.10, 0.16, 0.21),
		"window_a": Color(1.0, 0.82, 0.52),
		"window_b": Color(0.76, 0.86, 0.96),
		"window_density": 0.46,
		"cloud_top": Color(0.98, 0.88, 0.78),
		"cloud_bottom": Color(0.38, 0.35, 0.44),
		"star_intensity": 0.18,
		"fog_start": 440.0,
		"fog_end": 2600.0,
	}

	root.add_child(WorldBuilder.make_sky_dome(theme))
	root.add_child(WorldBuilder.make_water_plane(Vector2(6500.0, 6500.0), 0.0, theme))
	root.add_child(WorldBuilder.make_clouds_multimesh(101, 28, 260.0, 440.0, 1400.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Terrain & Thames Embankments (1 merged mesh) ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var asphalt := Color(0.16, 0.17, 0.19, 1.0)
	var stone_wall := Color(0.46, 0.44, 0.40, 1.0)
	var park_green := Color(0.15, 0.26, 0.14, 1.0)
	# North Bank & South Bank terrain slabs flanking the River Thames (channel z: -56 .. +56)
	gmb.add_box(Vector3(0.0, -2.0, -760.0), Vector3(3600.0, 6.0, 1400.0), asphalt)
	gmb.add_box(Vector3(0.0, -2.0, 760.0), Vector3(3600.0, 6.0, 1400.0), asphalt)
	# Stone embankments along Thames
	gmb.add_box(Vector3(0.0, 1.5, -60.0), Vector3(2400.0, 5.0, 10.0), stone_wall)
	gmb.add_box(Vector3(0.0, 1.5, 60.0), Vector3(2400.0, 5.0, 10.0), stone_wall)
	# St James's Park & Southbank green strips
	gmb.add_box(Vector3(-340.0, 1.2, -165.0), Vector3(220.0, 0.8, 130.0), park_green)
	gmb.add_box(Vector3(-120.0, 1.2, 95.0), Vector3(130.0, 0.8, 52.0), park_green)
	# Westminster Bridge connecting Big Ben to South Bank
	gmb.add_box(Vector3(-150.0, 6.5, 0.0), Vector3(18.0, 2.6, 128.0), Color(0.20, 0.28, 0.24, 1.0))
	for pz in [-42.0, -14.0, 14.0, 42.0]:
		gmb.add_box(Vector3(-150.0, 2.5, pz), Vector3(20.0, 7.0, 5.5), stone_wall)

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "LondonTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Iconic Landmarks (merged into 1 hero mesh + 1 rotating London Eye wheel) ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Big Ben (Elizabeth Tower) & Houses of Parliament at (-170, 0, -90)
	var bb := Vector3(-170.0, 1.0, -90.0)
	var bath_stone := Color(0.68, 0.61, 0.48, 1.0)
	var dark_stone := Color(0.50, 0.45, 0.37, 1.0)
	var slate := Color(0.18, 0.21, 0.26, 1.0)
	var gold := Color(0.86, 0.72, 0.36, 1.0)
	var clock_glow := Color(1.0, 0.88, 0.56, 0.0)
	# Palace of Westminster main range
	lmb.add_box(bb + Vector3(-52.0, 14.0, 0.0), Vector3(108.0, 28.0, 34.0), bath_stone)
	lmb.add_box(bb + Vector3(-52.0, 30.0, 0.0), Vector3(104.0, 5.0, 28.0), slate)
	# Gothic buttress rhythm along river facade
	for bx in range(-98, -2, 12):
		lmb.add_box(bb + Vector3(float(bx), 15.0, 17.5), Vector3(2.4, 30.0, 2.5), dark_stone)
		lmb.add_cone(bb + Vector3(float(bx), 30.0, 17.5), 1.4, 6.0, 4, gold)
	# Victoria Tower (west end)
	lmb.add_box(bb + Vector3(-102.0, 38.0, 0.0), Vector3(22.0, 76.0, 22.0), bath_stone)
	for cx in [-10.0, 10.0]:
		for cz in [-10.0, 10.0]:
			lmb.add_cone(bb + Vector3(-102.0 + cx, 76.0, cz), 2.0, 11.0, 4, dark_stone)
	# Central Lobby spire
	lmb.add_cylinder(bb + Vector3(-52.0, 31.0, 0.0), 8.5, 5.0, 16.0, 8, dark_stone)
	lmb.add_cone(bb + Vector3(-52.0, 47.0, 0.0), 5.2, 26.0, 8, slate)
	# Elizabeth Tower (Big Ben!)
	lmb.add_box(bb + Vector3(12.0, 36.0, 2.0), Vector3(16.0, 72.0, 16.0), bath_stone)
	lmb.add_box(bb + Vector3(12.0, 79.0, 2.0), Vector3(17.6, 15.0, 17.6), dark_stone)
	# 4 Glowing Clock Faces + Hands
	lmb.add_box(bb + Vector3(12.0, 79.0, 11.1), Vector3(10.5, 10.5, 0.6), clock_glow)
	lmb.add_box(bb + Vector3(12.0, 79.0, -7.1), Vector3(10.5, 10.5, 0.6), clock_glow)
	lmb.add_box(bb + Vector3(21.1, 79.0, 2.0), Vector3(0.6, 10.5, 10.5), clock_glow)
	lmb.add_box(bb + Vector3(2.9, 79.0, 2.0), Vector3(0.6, 10.5, 10.5), clock_glow)
	# Clock hands (front & right faces)
	lmb.add_box(bb + Vector3(12.0, 81.2, 11.5), Vector3(0.9, 4.4, 0.3), slate)
	lmb.add_box(bb + Vector3(14.0, 79.0, 11.5), Vector3(3.8, 0.9, 0.3), slate)
	lmb.add_box(bb + Vector3(21.5, 81.2, 2.0), Vector3(0.3, 4.4, 0.9), slate)
	# Belfry & Steep Gothic Spire
	lmb.add_box(bb + Vector3(12.0, 91.0, 2.0), Vector3(12.5, 10.0, 12.5), slate)
	lmb.add_pyramid(bb + Vector3(12.0, 96.0, 2.0), 14.5, 14.5, 24.0, slate)
	lmb.add_cylinder(bb + Vector3(12.0, 120.0, 2.0), 0.7, 0.2, 8.0, 6, gold)

	# 2. London Eye Static Support A-Frame at (-85, 1, 82)
	var eye_pos := Vector3(-85.0, 1.0, 82.0)
	var eye_hub := eye_pos + Vector3(0.0, 72.0, -14.0)
	var eye_white := Color(0.86, 0.88, 0.91, 1.0)
	lmb.add_beam(eye_pos + Vector3(-28.0, 0.0, 26.0), eye_hub, 2.1, eye_white)
	lmb.add_beam(eye_pos + Vector3(28.0, 0.0, 26.0), eye_hub, 2.1, eye_white)
	lmb.add_beam(eye_pos + Vector3(-22.0, 0.0, 52.0), eye_hub, 1.1, Color(0.62, 0.66, 0.72, 1.0))
	lmb.add_beam(eye_pos + Vector3(22.0, 0.0, 52.0), eye_hub, 1.1, Color(0.62, 0.66, 0.72, 1.0))
	lmb.add_box(eye_pos + Vector3(0.0, 2.5, 26.0), Vector3(72.0, 5.0, 20.0), stone_wall)

	# Rotating London Eye Wheel (separate Node3D so it rotates smoothly!)
	var wheel_node := Node3D.new()
	wheel_node.name = "LondonEyeWheel"
	wheel_node.position = eye_hub
	var wmb := WorldBuilder.MeshBuilder.new()
	var wheel_r := 62.0
	var rim_segs := 32
	var rim_glow := Color(0.75, 0.88, 1.0, 0.25)
	for i in rim_segs:
		var a0 := TAU * float(i) / float(rim_segs)
		var a1 := TAU * float(i + 1) / float(rim_segs)
		var p0 := Vector3(cos(a0) * wheel_r, sin(a0) * wheel_r, 0.0)
		var p1 := Vector3(cos(a1) * wheel_r, sin(a1) * wheel_r, 0.0)
		var pi0 := Vector3(cos(a0) * (wheel_r - 5.5), sin(a0) * (wheel_r - 5.5), 0.0)
		var pi1 := Vector3(cos(a1) * (wheel_r - 5.5), sin(a1) * (wheel_r - 5.5), 0.0)
		wmb.add_beam(p0, p1, 1.15, eye_white)
		wmb.add_beam(pi0, pi1, 0.85, rim_glow)
		# Radial spokes every second segment
		if i % 2 == 0:
			wmb.add_beam(Vector3(0.0, 0.0, 3.0), pi0, 0.42, Color(0.78, 0.82, 0.88, 1.0))
			wmb.add_beam(Vector3(0.0, 0.0, -3.0), pi0, 0.42, Color(0.78, 0.82, 0.88, 1.0))
		# Glass passenger pod
		var pod_c := Vector3(cos(a0) * (wheel_r + 3.2), sin(a0) * (wheel_r + 3.2), 0.0)
		wmb.add_sphere(pod_c, 2.7, 5, 7, Color(0.84, 0.90, 0.96, 0.65), Vector3(1.1, 0.9, 1.5))
	# Central hub spindle
	wmb.add_box(Vector3.ZERO, Vector3(6.5, 6.5, 13.0), eye_white)
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.mesh = wmb.commit()
	wheel_mi.material_override = world_mat
	wheel_node.add_child(wheel_mi)
	root.add_child(wheel_node)

	# 3. Tower Bridge at (185, 0, 0) spanning the Thames
	var tb := Vector3(185.0, 0.0, 0.0)
	var tb_stone := Color(0.68, 0.64, 0.57, 1.0)
	var tb_blue := Color(0.24, 0.46, 0.66, 1.0)
	var tb_roof := Color(0.20, 0.25, 0.32, 1.0)
	# Twin Gothic Towers on piers in the Thames
	for tz in [-34.0, 34.0]:
		lmb.add_box(tb + Vector3(0.0, 6.0, tz), Vector3(26.0, 14.0, 16.0), stone_wall)
		lmb.add_box(tb + Vector3(0.0, 38.0, tz), Vector3(16.0, 56.0, 14.0), tb_stone)
		# Dark window bands on towers
		lmb.add_box(tb + Vector3(0.0, 28.0, tz), Vector3(16.5, 4.0, 9.0), tb_roof)
		lmb.add_box(tb + Vector3(0.0, 44.0, tz), Vector3(16.5, 4.0, 9.0), tb_roof)
		# Steep Victorian roof + 4 corner turrets
		lmb.add_pyramid(tb + Vector3(0.0, 66.0, tz), 15.0, 13.0, 17.0, tb_roof)
		for cx in [-7.2, 7.2]:
			for cz in [-6.2, 6.2]:
				lmb.add_cylinder(tb + Vector3(cx, 12.0, tz + cz), 2.1, 2.0, 56.0, 6, tb_stone)
				lmb.add_cone(tb + Vector3(cx, 68.0, tz + cz), 2.4, 9.5, 6, tb_roof)
	# Twin High-Level Walkways
	lmb.add_box(tb + Vector3(-5.0, 53.0, 0.0), Vector3(3.6, 5.2, 58.0), tb_blue)
	lmb.add_box(tb + Vector3(5.0, 53.0, 0.0), Vector3(3.6, 5.2, 58.0), tb_blue)
	# Road Deck & Bascules
	lmb.add_box(tb + Vector3(0.0, 13.0, 0.0), Vector3(16.0, 2.8, 176.0), Color(0.24, 0.25, 0.28, 1.0))
	lmb.add_box(tb + Vector3(-8.2, 14.8, 0.0), Vector3(0.8, 2.0, 176.0), tb_blue)
	lmb.add_box(tb + Vector3(8.2, 14.8, 0.0), Vector3(0.8, 2.0, 176.0), tb_blue)
	# Iconic Sweeping Blue Suspension Chains from Towers to Shore Piers
	for side in [-1.0, 1.0]:
		var z_tower: float = float(side) * 34.0
		var z_shore: float = float(side) * 86.0
		lmb.add_box(tb + Vector3(0.0, 18.0, z_shore), Vector3(18.0, 24.0, 10.0), tb_stone)
		for side_x in [-7.6, 7.6]:
			var prev := tb + Vector3(side_x, 54.0, z_tower)
			for step in range(1, 9):
				var t := float(step) / 8.0
				var zz := lerpf(z_tower, z_shore, t)
				var yy := lerpf(54.0, 22.0, t) - sin(t * PI) * 11.0
				var cur := tb + Vector3(side_x, yy, zz)
				lmb.add_beam(prev, cur, 0.95, tb_blue)
				lmb.add_beam(cur, tb + Vector3(side_x, 14.0, zz), 0.35, Color(0.76, 0.78, 0.80, 1.0))
				prev = cur

	# 4. The Shard at (95, 1, 145) in Southwark
	var sh := Vector3(95.0, 1.0, 145.0)
	var shard_glass := Color(0.54, 0.66, 0.76, 1.0)
	var shard_edge := Color(0.72, 0.82, 0.90, 1.0)
	lmb.add_pyramid(sh, 54.0, 54.0, 238.0, shard_glass, 0.25)
	lmb.add_pyramid(sh + Vector3(4.0, 0.0, -3.0), 42.0, 42.0, 248.0, shard_edge, 0.65)
	lmb.add_pyramid(sh + Vector3(-3.0, 0.0, 4.0), 34.0, 34.0, 228.0, Color(0.44, 0.56, 0.68, 1.0), 1.05)

	# 5. The Gherkin (30 St Mary Axe) & City Cluster at (205, 1, -165)
	var gh := Vector3(205.0, 1.0, -165.0)
	var gherkin_glass := Color(0.28, 0.38, 0.46, 1.0)
	var gherkin_rib := Color(0.16, 0.20, 0.25, 1.0)
	var gh_radii := [14.0, 17.5, 20.0, 21.0, 19.5, 16.5, 12.0, 6.5, 1.2]
	var gh_y := 0.0
	for i in range(gh_radii.size() - 1):
		var seg_h := 19.0
		lmb.add_cylinder(gh + Vector3(0.0, gh_y, 0.0), gh_radii[i], gh_radii[i + 1], seg_h, 12, gherkin_glass if i % 2 == 0 else gherkin_rib)
		gh_y += seg_h
	# One Canada Square (Canary Wharf iconic pyramid tower) further east
	var cw := Vector3(420.0, 1.0, -110.0)
	lmb.add_box(cw + Vector3(0.0, 95.0, 0.0), Vector3(36.0, 190.0, 36.0), Color(0.56, 0.58, 0.62, 1.0))
	lmb.add_pyramid(cw + Vector3(0.0, 190.0, 0.0), 36.0, 36.0, 26.0, Color(0.72, 0.74, 0.78, 1.0))
	lmb.add_sphere(cw + Vector3(0.0, 218.0, 0.0), 2.2, 4, 6, Color(1.0, 0.24, 0.16, 0.0))

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "LondonLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Batched London Skyline MultiMesh (1 draw call!) ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 202601
	var blocks: Array = []
	var palettes := [
		Color(0.36, 0.34, 0.32),
		Color(0.42, 0.39, 0.35),
		Color(0.28, 0.32, 0.38),
		Color(0.32, 0.30, 0.28),
		Color(0.38, 0.42, 0.48),
	]
	for i in 240:
		var bx := rng.randf_range(-560.0, 620.0)
		var bz := rng.randf_range(-460.0, 460.0)
		# Keep Thames river corridor & landmark footprints clear
		if absf(bz) < 82.0:
			continue
		if Vector2(bx - (-170.0), bz - (-90.0)).length() < 95.0:
			continue
		if Vector2(bx - (-85.0), bz - 82.0).length() < 85.0:
			continue
		if Vector2(bx - 95.0, bz - 145.0).length() < 65.0:
			continue
		if Vector2(bx - 205.0, bz - (-165.0)).length() < 55.0:
			continue
		var is_city := (bx > 80.0 and bz < -85.0)
		var h := rng.randf_range(55.0, 145.0) if is_city else rng.randf_range(18.0, 56.0)
		var w := rng.randf_range(18.0, 38.0)
		var d := rng.randf_range(18.0, 38.0)
		blocks.append({
			"pos": Vector3(bx, 1.0, bz),
			"size": Vector3(w, h, d),
			"rot_y": rng.randf_range(-0.08, 0.08),
			"color": palettes[rng.randi() % palettes.size()]
		})
	root.add_child(WorldBuilder.make_city_multimesh(blocks, theme))

	# --- Gameplay: Landmarks, Sky Rings, Thermals, Fire Lanterns ---
	var landmarks := [
		{ "name": "Big Ben & Parliament", "pos": Vector3(-158.0, 78.0, -88.0), "radius": 115.0, "discovered": false },
		{ "name": "London Eye", "pos": Vector3(-85.0, 72.0, 68.0), "radius": 110.0, "discovered": false },
		{ "name": "Tower Bridge", "pos": Vector3(185.0, 44.0, 0.0), "radius": 110.0, "discovered": false },
		{ "name": "The Shard", "pos": Vector3(95.0, 130.0, 145.0), "radius": 120.0, "discovered": false },
		{ "name": "The Gherkin & City", "pos": Vector3(205.0, 95.0, -165.0), "radius": 120.0, "discovered": false },
	]

	var ring_specs := [
		{ "pos": Vector3(-150.0, 68.0, 12.0), "ry": 0.45 },
		{ "pos": Vector3(-18.0, 62.0, 4.0), "ry": 1.48 },
		{ "pos": Vector3(185.0, 34.0, 0.0), "ry": 1.57 },  # Fly right through Tower Bridge!
		{ "pos": Vector3(130.0, 98.0, 90.0), "ry": 0.72 },
		{ "pos": Vector3(185.0, 118.0, -110.0), "ry": 0.35 },
		{ "pos": Vector3(-115.0, 112.0, -68.0), "ry": 1.2 },
	]
	var rings := []
	for rs in ring_specs:
		var rn := WorldBuilder.make_sky_ring(rs["pos"], rs["ry"], 19.0)
		root.add_child(rn)
		rings.append({ "node": rn, "pos": rs["pos"], "radius": 22.0, "cleared": false })

	var thermals := [
		{ "pos": Vector3(-10.0, 0.0, -12.0), "radius": 28.0, "height": 200.0 },
		{ "pos": Vector3(150.0, 0.0, 115.0), "radius": 28.0, "height": 230.0 },
		{ "pos": Vector3(-210.0, 0.0, 40.0), "radius": 28.0, "height": 190.0 },
	]
	for th in thermals:
		root.add_child(WorldBuilder.make_thermal_column(th["pos"], th["radius"], th["height"]))

	var lantern_positions := [
		Vector3(-125.0, 56.0, -25.0),
		Vector3(35.0, 54.0, 18.0),
		Vector3(145.0, 58.0, -18.0),
		Vector3(90.0, 88.0, 85.0),
		Vector3(230.0, 74.0, -90.0),
	]
	var lanterns := []
	for lp in lantern_positions:
		var ln := WorldBuilder.make_lantern(lp)
		root.add_child(ln)
		lanterns.append({ "node": ln, "pos": lp, "ignited": false })

	return {
		"id": "london",
		"name": "England — London",
		"subtitle": "Golden Sunset over the River Thames",
		"root": root,
		"spawn_pos": Vector3(-315.0, 96.0, 118.0),
		"spawn_yaw": -1.16,
		"spawn_pitch": -0.10,
		"landmarks": landmarks,
		"rings": rings,
		"thermals": thermals,
		"lanterns": lanterns,
		"anim_nodes": [{ "node": wheel_node, "axis": Vector3.BACK, "speed": 0.14 }],
		"sun_dir": theme["sun_dir"],
	}
