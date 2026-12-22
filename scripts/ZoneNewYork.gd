class_name ZoneNewYork
extends RefCounted

static func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Zone_NewYork"

	var theme := {
		"sun_dir": Vector3(-0.78, 0.20, -0.59).normalized(),
		"sun_color": Color(1.0, 0.78, 0.55),
		"ambient_color": Color(0.24, 0.30, 0.44),
		"fog_color": Color(0.70, 0.52, 0.46),
		"zenith_color": Color(0.06, 0.11, 0.24),
		"mid_color": Color(0.24, 0.30, 0.44),
		"horizon_color": Color(0.84, 0.52, 0.38),
		"nadir_color": Color(0.05, 0.07, 0.12),
		"water_deep": Color(0.025, 0.06, 0.11),
		"water_shallow": Color(0.07, 0.13, 0.20),
		"city_refl": Color(1.0, 0.80, 0.48),
		"street_glow": Color(1.0, 0.74, 0.38),
		"lamp_color": Color(1.0, 0.86, 0.52, 0.0),
		"window_a": Color(1.0, 0.84, 0.56),
		"window_b": Color(0.72, 0.86, 1.0),
		"window_density": 0.56,
		"cloud_top": Color(0.95, 0.86, 0.80),
		"cloud_bottom": Color(0.32, 0.34, 0.44),
		"star_intensity": 0.28,
		"fog_start": 460.0,
		"fog_end": 2850.0,
	}

	root.add_child(WorldBuilder.make_sky_dome(theme))
	root.add_child(WorldBuilder.make_water_plane(Vector2(7200.0, 7200.0), 0.0, theme))
	root.add_child(WorldBuilder.make_clouds_multimesh(202, 30, 290.0, 480.0, 1550.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Procedural Urban Road Grid Slabs (Manhattan, Brooklyn, Jersey City) ---
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(0.0, 1.2, -230.0), Vector2(310.0, 920.0), theme, 52.0, 13.0))
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(700.0, 1.2, -140.0), Vector2(880.0, 1480.0), theme, 58.0, 14.0))
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(-760.0, 1.2, -140.0), Vector2(820.0, 1480.0), theme, 58.0, 14.0))

	# --- Seawalls, Liberty Island, Central Park & Reservoir ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var seawall := Color(0.40, 0.40, 0.42, 1.0)
	var grass := Color(0.13, 0.26, 0.13, 1.0)
	gmb.add_box(Vector3(0.0, 0.6, 232.0), Vector3(230.0, 3.8, 42.0), seawall)
	gmb.add_box(Vector3(-156.0, 0.6, -230.0), Vector3(8.0, 3.8, 920.0), seawall)
	gmb.add_box(Vector3( 156.0, 0.6, -230.0), Vector3(8.0, 3.8, 920.0), seawall)
	# Liberty Island
	gmb.add_cylinder(Vector3(-175.0, -2.0, 290.0), 44.0, 40.0, 5.0, 12, grass)
	# Central Park & Reservoir Lake
	gmb.add_box(Vector3(0.0, 1.6, -385.0), Vector3(132.0, 0.8, 295.0), grass)
	gmb.add_box(Vector3(0.0, 2.1, -385.0), Vector3(54.0, 0.35, 96.0), Color(0.06, 0.15, 0.24, 1.0))
	# Battery Park southern tip greenery
	gmb.add_box(Vector3(0.0, 1.6, 198.0), Vector3(110.0, 0.8, 44.0), grass)

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "NYCTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Animated Moving Traffic Streams along Manhattan Avenues, West Side Hwy, FDR & Brooklyn Bridge ---
	var traffic_specs := [
		[Vector3(-140.0, 1.8, -640.0), Vector3(-140.0, 1.8, 210.0), 12.0, 0.44], # West Side Hwy
		[Vector3( 140.0, 1.8, -640.0), Vector3( 140.0, 1.8, 210.0), 12.0, 0.42], # FDR Drive
		[Vector3( -78.0, 1.8, -640.0), Vector3( -78.0, 1.8, 200.0), 11.0, 0.38], # 7th / Broadway
		[Vector3(  78.0, 1.8, -640.0), Vector3(  78.0, 1.8, 200.0), 11.0, 0.36], # 5th / Park Ave
		[Vector3(-145.0, 1.8,  -30.0), Vector3( 145.0, 1.8, -30.0), 11.0, 0.40], # Canal / 14th
		[Vector3(  95.0, 19.8, 128.0), Vector3( 305.0, 19.8, 128.0), 16.0, 0.46], # Brooklyn Bridge!
	]
	for ts in traffic_specs:
		root.add_child(WorldBuilder.make_traffic_strip(ts[0], ts[1], ts[2], ts[3]))

	# --- Glowing Street Lamps along Waterfronts & Avenues ---
	var lamps: Array = []
	for lz in range(-600, 200, 38):
		lamps.append(Vector3(-148.0, 1.6, float(lz)))
		lamps.append(Vector3( 148.0, 1.6, float(lz)))
		if lz > -230 or lz < -535:
			lamps.append(Vector3(-70.0, 1.6, float(lz)))
			lamps.append(Vector3( 70.0, 1.6, float(lz)))
	for lx in range(110, 290, 22):
		lamps.append(Vector3(float(lx), 19.4, 116.0))
		lamps.append(Vector3(float(lx), 19.4, 140.0))
	root.add_child(WorldBuilder.make_street_lamps_multimesh(lamps, theme))

	# --- Lush Central Park & Battery Park Trees (Batched MultiMesh) ---
	var trng := RandomNumberGenerator.new()
	trng.seed = 2202
	var trees: Array = []
	var leaf_cols := [
		Color(0.10, 0.24, 0.11, 1.0),
		Color(0.15, 0.28, 0.13, 1.0),
		Color(0.22, 0.25, 0.11, 1.0),
	]
	for i in 165:
		var tx := trng.randf_range(-62.0, 62.0)
		var tz := trng.randf_range(-525.0, -242.0)
		if absf(tx) < 32.0 and absf(tz - (-385.0)) < 54.0:
			continue
		trees.append({ "pos": Vector3(tx, 1.6, tz), "scale": trng.randf_range(0.85, 1.45), "color": leaf_cols[trng.randi() % leaf_cols.size()] })
	for i in 25:
		trees.append({ "pos": Vector3(trng.randf_range(-48.0, 48.0), 1.6, trng.randf_range(180.0, 214.0)), "scale": 1.0, "color": leaf_cols[0] })
	root.add_child(WorldBuilder.make_trees_multimesh(trees, theme))

	# --- Moving New York Harbour & Hudson/East River Ferries ---
	var boats := []
	var boat_defs := [
		{ "x": -235.0, "z": 180.0, "dir": -1.0, "speed": 16.0, "col": Color(0.86, 0.44, 0.10, 1.0) }, # Staten Island Ferry orange!
		{ "x": -265.0, "z": -160.0, "dir": 1.0, "speed": 14.0, "col": Color(0.16, 0.26, 0.38, 1.0) },
		{ "x":  212.0, "z": -90.0, "dir": 1.0,  "speed": 13.0, "col": Color(0.18, 0.32, 0.44, 1.0) },
		{ "x": -105.0, "z": 310.0, "dir": -1.0, "speed": 12.0, "col": Color(0.22, 0.28, 0.32, 1.0) },
	]
	for bd in boat_defs:
		var bn := WorldBuilder.make_boat(bd["col"], theme)
		bn.position = Vector3(bd["x"], 0.1, bd["z"])
		bn.rotation.y = 0.0 if bd["dir"] > 0.0 else PI
		root.add_child(bn)
		boats.append({ "node": bn, "axis": "z", "dir": bd["dir"], "speed": bd["speed"], "min": -580.0, "max": 480.0 })

	# --- Iconic NYC Landmarks ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Statue of Liberty at (-175, 3, 290)
	var sl := Vector3(-175.0, 3.0, 290.0)
	var granite := Color(0.56, 0.54, 0.50, 1.0)
	var verdigris := Color(0.36, 0.58, 0.52, 1.0)
	var verdigris_dark := Color(0.26, 0.46, 0.41, 1.0)
	var torch_gold := Color(0.92, 0.72, 0.28, 1.0)
	var flame_glow := Color(1.0, 0.84, 0.36, 0.0)
	lmb.add_box(sl + Vector3(0.0, 5.0, 0.0), Vector3(34.0, 10.0, 34.0), granite, 0.0)
	lmb.add_box(sl + Vector3(0.0, 5.0, 0.0), Vector3(34.0, 10.0, 34.0), granite, 0.785)
	lmb.add_box(sl + Vector3(0.0, 22.0, 0.0), Vector3(17.0, 26.0, 17.0), granite)
	lmb.add_box(sl + Vector3(0.0, 36.5, 0.0), Vector3(19.5, 3.5, 19.5), Color(0.64, 0.62, 0.58, 1.0))
	lmb.add_cylinder(sl + Vector3(0.0, 38.0, 0.0), 8.2, 5.6, 26.0, 10, verdigris)
	lmb.add_cylinder(sl + Vector3(0.0, 64.0, 0.0), 5.6, 4.4, 15.0, 10, verdigris_dark)
	var head_c := sl + Vector3(0.0, 83.5, 0.0)
	lmb.add_sphere(head_c, 4.2, 6, 8, verdigris)
	for ray in range(-3, 4):
		var ang := float(ray) * 0.36
		lmb.add_beam(head_c + Vector3(0.0, 2.0, 1.0), head_c + Vector3(sin(ang) * 9.5, cos(ang) * 8.5 + 1.5, 2.2), 0.45, verdigris)
	lmb.add_beam(sl + Vector3(-4.5, 75.0, 0.0), sl + Vector3(-7.5, 67.0, 4.0), 1.6, verdigris)
	lmb.add_box(sl + Vector3(-8.5, 68.0, 5.5), Vector3(2.4, 8.5, 6.2), verdigris_dark, 0.35)
	var hand := sl + Vector3(8.5, 97.0, 2.0)
	lmb.add_beam(sl + Vector3(4.5, 75.0, 0.0), hand, 1.65, verdigris)
	lmb.add_cylinder(hand, 1.5, 2.8, 6.0, 8, verdigris)
	lmb.add_cylinder(hand + Vector3(0.0, 6.0, 0.0), 3.2, 2.6, 2.2, 8, torch_gold)
	lmb.add_cone(hand + Vector3(0.0, 8.0, 0.0), 2.5, 8.5, 8, flame_glow)
	lmb.add_sphere(hand + Vector3(0.0, 10.0, 0.0), 2.8, 5, 7, flame_glow)

	# 2. One World Trade Center at (-35, 1, 105)
	var owtc := Vector3(-35.0, 1.0, 105.0)
	lmb.add_box(owtc + Vector3(0.0, 18.0, 0.0), Vector3(38.0, 36.0, 38.0), Color(0.32, 0.38, 0.46, 1.0))
	lmb.add_cylinder(owtc + Vector3(0.0, 36.0, 0.0), 25.0, 17.0, 184.0, 8, Color(0.46, 0.58, 0.70, 1.0))
	lmb.add_cylinder(owtc + Vector3(0.0, 220.0, 0.0), 14.0, 13.5, 6.0, 10, Color(0.86, 0.90, 0.96, 0.2))
	lmb.add_cylinder(owtc + Vector3(0.0, 226.0, 0.0), 2.0, 0.35, 56.0, 8, Color(0.85, 0.88, 0.92, 1.0))
	lmb.add_sphere(owtc + Vector3(0.0, 282.0, 0.0), 2.2, 4, 6, Color(1.0, 0.95, 0.85, 0.0))

	# 3. Brooklyn Bridge at (198, 0, 128)
	var bb := Vector3(198.0, 0.0, 128.0)
	var bb_stone := Color(0.58, 0.53, 0.47, 1.0)
	var bb_cable := Color(0.68, 0.70, 0.72, 1.0)
	for tx in [-46.0, 46.0]:
		lmb.add_box(bb + Vector3(tx, 10.0, 0.0), Vector3(15.0, 22.0, 34.0), bb_stone)
		for pz in [-13.0, 0.0, 13.0]:
			lmb.add_box(bb + Vector3(tx, 41.0, pz), Vector3(11.0, 44.0, 6.0), bb_stone)
		lmb.add_box(bb + Vector3(tx, 66.0, 0.0), Vector3(12.5, 11.0, 33.0), bb_stone)
		lmb.add_box(bb + Vector3(tx, 72.5, 0.0), Vector3(13.8, 2.5, 35.0), Color(0.66, 0.62, 0.56, 1.0))
	lmb.add_box(bb + Vector3(0.0, 18.0, 0.0), Vector3(220.0, 3.2, 26.0), Color(0.24, 0.25, 0.28, 1.0))
	for cz in [-12.0, 0.0, 12.0]:
		var prev := bb + Vector3(-46.0, 70.0, cz)
		for step in range(1, 11):
			var t := float(step) / 10.0
			var xx := lerpf(-46.0, 46.0, t)
			var yy := 70.0 - sin(t * PI) * 44.0
			var cur := bb + Vector3(xx, yy, cz)
			lmb.add_beam(prev, cur, 0.72, bb_cable)
			lmb.add_beam(cur, bb + Vector3(xx, 19.0, cz), 0.28, bb_cable)
			prev = cur
		lmb.add_beam(bb + Vector3(-46.0, 70.0, cz), bb + Vector3(-108.0, 20.0, cz), 0.72, bb_cable)
		lmb.add_beam(bb + Vector3(46.0, 70.0, cz), bb + Vector3(108.0, 20.0, cz), 0.72, bb_cable)
		for dstep in [18.0, 32.0, 42.0]:
			lmb.add_beam(bb + Vector3(-46.0, 68.0, cz), bb + Vector3(-46.0 + dstep, 19.0, cz), 0.22, bb_cable)
			lmb.add_beam(bb + Vector3(46.0, 68.0, cz), bb + Vector3(46.0 - dstep, 19.0, cz), 0.22, bb_cable)

	# 4. Empire State Building at (-18, 1, -135)
	var esb := Vector3(-18.0, 1.0, -135.0)
	lmb.add_box(esb + Vector3(0.0, 18.0, 0.0), Vector3(54.0, 36.0, 38.0), Color(0.46, 0.46, 0.48, 1.0))
	lmb.add_box(esb + Vector3(0.0, 88.0, 0.0), Vector3(36.0, 118.0, 26.0), Color(0.68, 0.66, 0.62, 1.0))
	lmb.add_box(esb + Vector3(0.0, 158.0, 0.0), Vector3(26.0, 28.0, 20.0), Color(0.68, 0.66, 0.62, 1.0))
	lmb.add_box(esb + Vector3(0.0, 182.0, 0.0), Vector3(18.0, 22.0, 16.0), Color(1.0, 0.88, 0.62, 0.15))
	lmb.add_cylinder(esb + Vector3(0.0, 193.0, 0.0), 7.5, 5.2, 22.0, 10, Color(0.78, 0.80, 0.84, 1.0))
	lmb.add_cylinder(esb + Vector3(0.0, 215.0, 0.0), 1.8, 0.3, 44.0, 8, Color(0.85, 0.87, 0.90, 1.0))
	lmb.add_sphere(esb + Vector3(0.0, 259.0, 0.0), 2.4, 4, 6, Color(1.0, 0.25, 0.18, 0.0))

	# 5. Chrysler Building at (78, 1, -148)
	var cb := Vector3(78.0, 1.0, -148.0)
	var steel := Color(0.76, 0.78, 0.82, 1.0)
	lmb.add_box(cb + Vector3(0.0, 20.0, 0.0), Vector3(42.0, 40.0, 42.0), Color(0.58, 0.56, 0.54, 1.0))
	lmb.add_box(cb + Vector3(0.0, 96.0, 0.0), Vector3(28.0, 118.0, 28.0), Color(0.68, 0.67, 0.66, 1.0))
	var cy := 155.0
	for tier in 6:
		var tw := 24.0 - float(tier) * 3.2
		lmb.add_box(cb + Vector3(0.0, cy + 3.5, 0.0), Vector3(tw, 7.5, tw), steel)
		lmb.add_box(cb + Vector3(0.0, cy + 4.5, 0.0), Vector3(tw + 0.5, 1.6, tw * 0.55), Color(1.0, 0.92, 0.72, 0.05))
		lmb.add_box(cb + Vector3(0.0, cy + 4.5, 0.0), Vector3(tw * 0.55, 1.6, tw + 0.5), Color(1.0, 0.92, 0.72, 0.05))
		cy += 6.8
	lmb.add_cone(cb + Vector3(0.0, cy, 0.0), 3.6, 36.0, 8, steel)

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "NYCLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Dense Open-World Manhattan, Brooklyn & Jersey Skyline + Rooftop Props ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 202602
	var blocks: Array = []
	var palettes := [
		Color(0.28, 0.32, 0.38), Color(0.38, 0.38, 0.40),
		Color(0.44, 0.42, 0.39), Color(0.24, 0.28, 0.34), Color(0.34, 0.38, 0.44),
	]
	for i in 360:
		var region := i % 10
		var bx := 0.0
		var bz := 0.0
		if region < 7:
			bx = rng.randf_range(-128.0, 128.0)
			bz = rng.randf_range(-630.0, 172.0)
			if absf(bx) < 70.0 and bz < -232.0 and bz > -538.0:
				continue
			if absf(absf(bx) - 78.0) < 12.0:
				continue
			if Vector2(bx - (-35.0), bz - 105.0).length() < 46.0:
				continue
			if Vector2(bx - (-18.0), bz - (-135.0)).length() < 48.0:
				continue
			if Vector2(bx - 78.0, bz - (-148.0)).length() < 42.0:
				continue
		elif region < 9:
			bx = rng.randf_range(290.0, 620.0)
			bz = rng.randf_range(-420.0, 320.0)
		else:
			bx = rng.randf_range(-580.0, -370.0)
			bz = rng.randf_range(-380.0, 220.0)
		var is_dense := (region < 7) and (bz > 20.0 or (bz > -225.0 and bz < -45.0))
		var h := rng.randf_range(62.0, 168.0) if is_dense else rng.randf_range(26.0, 80.0)
		var w := rng.randf_range(16.0, 30.0)
		var d := rng.randf_range(16.0, 30.0)
		blocks.append({
			"pos": Vector3(bx, 1.5, bz), "size": Vector3(w, h, d),
			"rot_y": 0.0, "color": palettes[rng.randi() % palettes.size()]
		})
	root.add_child(WorldBuilder.make_city_multimesh(blocks, theme))
	root.add_child(WorldBuilder.make_rooftop_props(blocks, theme))

	# --- Gameplay + 24 Optional Dragon Orbs ---
	var landmarks := [
		{ "name": "Statue of Liberty", "pos": Vector3(-175.0, 78.0, 290.0), "radius": 110.0, "discovered": false },
		{ "name": "One World Trade Center", "pos": Vector3(-35.0, 140.0, 105.0), "radius": 120.0, "discovered": false },
		{ "name": "Brooklyn Bridge", "pos": Vector3(198.0, 48.0, 128.0), "radius": 115.0, "discovered": false },
		{ "name": "Empire State Building", "pos": Vector3(-18.0, 155.0, -135.0), "radius": 125.0, "discovered": false },
		{ "name": "Chrysler Building", "pos": Vector3(78.0, 145.0, -148.0), "radius": 120.0, "discovered": false },
	]
	var ring_specs := [
		{ "pos": Vector3(-148.0, 102.0, 255.0), "ry": 0.65 },
		{ "pos": Vector3(-92.0, 118.0, 170.0), "ry": 0.62 },
		{ "pos": Vector3(198.0, 42.0, 128.0), "ry": 0.0 },
		{ "pos": Vector3(28.0, 155.0, -140.0), "ry": 0.15 },
		{ "pos": Vector3(0.0, 78.0, -340.0), "ry": 0.0 },
		{ "pos": Vector3(55.0, 130.0, 40.0), "ry": 0.9 },
	]
	var rings := []
	for rs in ring_specs:
		var rn := WorldBuilder.make_sky_ring(rs["pos"], rs["ry"], 20.0)
		root.add_child(rn)
		rings.append({ "node": rn, "pos": rs["pos"], "radius": 23.0, "cleared": false })

	var thermals := [
		{ "pos": Vector3(-110.0, 0.0, 200.0), "radius": 28.0, "height": 230.0 },
		{ "pos": Vector3(120.0, 0.0, 120.0), "radius": 28.0, "height": 220.0 },
		{ "pos": Vector3(0.0, 0.0, -320.0), "radius": 32.0, "height": 250.0 },
	]
	for th in thermals:
		root.add_child(WorldBuilder.make_thermal_column(th["pos"], th["radius"], th["height"]))

	var lantern_positions := [
		Vector3(-125.0, 92.0, 225.0), Vector3(65.0, 95.0, 145.0),
		Vector3(198.0, 72.0, 95.0), Vector3(30.0, 135.0, -65.0), Vector3(-35.0, 108.0, -280.0),
	]
	var lanterns := []
	for lp in lantern_positions:
		var ln := WorldBuilder.make_lantern(lp)
		root.add_child(ln)
		lanterns.append({ "node": ln, "pos": lp, "ignited": false })

	var orb_positions := [
		Vector3(-175.0, 118.0, 290.0), Vector3(-115.0, 54.0, 235.0), Vector3(0.0, 32.0, 205.0),
		Vector3(-35.0, 290.0, 105.0), Vector3(198.0, 32.0, 128.0), Vector3(198.0, 82.0, 128.0),
		Vector3(140.0, 38.0, 55.0), Vector3(-140.0, 38.0, 40.0), Vector3(-78.0, 62.0, -20.0),
		Vector3(78.0, 66.0, -30.0), Vector3(-18.0, 268.0, -135.0), Vector3(78.0, 236.0, -148.0),
		Vector3(0.0, 32.0, -385.0), Vector3(-36.0, 48.0, -310.0), Vector3(36.0, 48.0, -455.0),
		Vector3(-140.0, 42.0, -360.0), Vector3(140.0, 42.0, -360.0), Vector3(0.0, 86.0, -560.0),
		Vector3(330.0, 56.0, 128.0), Vector3(340.0, 64.0, -60.0), Vector3(-240.0, 34.0, 80.0),
		Vector3(-240.0, 44.0, -180.0), Vector3(205.0, 28.0, -40.0), Vector3(25.0, 148.0, 65.0),
	]
	var orbs := []
	for op in orb_positions:
		var onode := WorldBuilder.make_dragon_orb(op)
		root.add_child(onode)
		orbs.append({ "node": onode, "pos": op, "collected": false })

	return {
		"id": "newyork",
		"name": "America — New York",
		"subtitle": "Golden-Hour Twilight over Manhattan",
		"root": root,
		"spawn_pos": Vector3(-285.0, 94.0, 415.0),
		"spawn_yaw": -0.68,
		"spawn_pitch": -0.05,
		"landmarks": landmarks,
		"rings": rings,
		"thermals": thermals,
		"lanterns": lanterns,
		"orbs": orbs,
		"boats": boats,
		"anim_nodes": [],
		"sun_dir": theme["sun_dir"],
	}
