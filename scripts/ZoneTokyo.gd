class_name ZoneTokyo
extends RefCounted

static func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Zone_Tokyo"

	var theme := {
		"sun_dir": Vector3(-0.76, 0.18, -0.62).normalized(),
		"sun_color": Color(1.0, 0.70, 0.56),
		"ambient_color": Color(0.22, 0.24, 0.38),
		"fog_color": Color(0.46, 0.34, 0.44),
		"zenith_color": Color(0.05, 0.08, 0.18),
		"mid_color": Color(0.18, 0.19, 0.33),
		"horizon_color": Color(0.74, 0.42, 0.42),
		"nadir_color": Color(0.04, 0.05, 0.10),
		"water_deep": Color(0.025, 0.05, 0.10),
		"water_shallow": Color(0.07, 0.11, 0.19),
		"city_refl": Color(0.96, 0.44, 0.72),
		"street_glow": Color(0.98, 0.48, 0.68),
		"lamp_color": Color(1.0, 0.78, 0.56, 0.0),
		"window_a": Color(1.0, 0.84, 0.60),
		"window_b": Color(0.48, 0.88, 1.0),
		"window_density": 0.60,
		"cloud_top": Color(0.92, 0.74, 0.72),
		"cloud_bottom": Color(0.24, 0.22, 0.34),
		"star_intensity": 0.42,
		"fog_start": 500.0,
		"fog_end": 3000.0,
	}

	root.add_child(WorldBuilder.make_sky_dome(theme))
	root.add_child(WorldBuilder.make_water_plane(Vector2(7600.0, 7600.0), 0.0, theme))
	root.add_child(WorldBuilder.make_clouds_multimesh(303, 28, 280.0, 480.0, 1600.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Procedural Urban Road Grid Slabs (Tokyo Metropolis & Odaiba) ---
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(0.0, 1.2, -720.0), Vector2(3600.0, 1760.0), theme, 54.0, 14.0))
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(110.0, 1.2, 360.0), Vector2(300.0, 160.0), theme, 48.0, 12.0))

	# --- Bay Seawalls, Rainbow Bridge & Senso-ji / Sakura Park Grounds ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var bay_wall := Color(0.36, 0.38, 0.42, 1.0)
	gmb.add_box(Vector3(0.0, 1.5, 160.0), Vector3(2600.0, 4.5, 12.0), bay_wall)
	# Rainbow Bridge spanning Tokyo Bay to Odaiba
	gmb.add_box(Vector3(60.0, 15.0, 260.0), Vector3(16.0, 2.8, 210.0), Color(0.70, 0.72, 0.76, 1.0))
	for rz in [210.0, 310.0]:
		gmb.add_box(Vector3(52.0, 32.0, rz), Vector3(3.2, 48.0, 4.0), Color(0.84, 0.86, 0.90, 1.0))
		gmb.add_box(Vector3(68.0, 32.0, rz), Vector3(3.2, 48.0, 4.0), Color(0.84, 0.86, 0.90, 1.0))
		gmb.add_box(Vector3(60.0, 52.0, rz), Vector3(19.0, 3.2, 3.6), Color(0.84, 0.86, 0.90, 1.0))
	# Senso-ji Courtyard & Sumida Sakura Park green lawn
	gmb.add_box(Vector3(68.0, 1.6, -18.0), Vector3(136.0, 0.8, 128.0), Color(0.24, 0.23, 0.23, 1.0))
	gmb.add_box(Vector3(165.0, 1.55, 65.0), Vector3(145.0, 0.8, 115.0), Color(0.14, 0.25, 0.14, 1.0))

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "TokyoTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Animated Moving Traffic Streams along Tokyo Bay Expressway, Boulevards & Rainbow Bridge ---
	var traffic_specs := [
		[Vector3(-640.0, 1.8, 140.0), Vector3(640.0, 1.8, 140.0), 13.0, 0.48],
		[Vector3(-640.0, 1.8,  -8.0), Vector3(-12.0, 1.8,  -8.0), 12.0, 0.44],
		[Vector3(-640.0, 1.8, -155.0), Vector3(640.0, 1.8, -155.0), 12.0, 0.42],
		[Vector3(-18.0,  1.8, -560.0), Vector3(-18.0, 1.8, 145.0), 12.0, 0.46],
		[Vector3( 60.0, 16.8,  160.0), Vector3( 60.0, 16.8, 355.0), 12.0, 0.40], # Rainbow Bridge!
	]
	for ts in traffic_specs:
		root.add_child(WorldBuilder.make_traffic_strip(ts[0], ts[1], ts[2], ts[3]))

	# --- Glowing Street Lamps & Warm Red Temple Lanterns ---
	var lamps: Array = []
	for lx in range(-540, 560, 38):
		lamps.append(Vector3(float(lx), 1.6, 152.0))
	for lz in range(-480, 130, 42):
		lamps.append(Vector3(-8.0, 1.6, float(lz)))
		lamps.append(Vector3(-28.0, 1.6, float(lz)))
	for rz in range(170, 345, 22):
		lamps.append(Vector3(52.0, 16.4, float(rz)))
		lamps.append(Vector3(68.0, 16.4, float(rz)))
	root.add_child(WorldBuilder.make_street_lamps_multimesh(lamps, theme))

	# --- Lush Sakura Cherry Blossom Trees (Senso-ji Courtyard + Sumida Sakura Park) ---
	var srng := RandomNumberGenerator.new()
	srng.seed = 3303
	var trees: Array = []
	var sakura_cols := [
		Color(0.95, 0.68, 0.78, 1.0),
		Color(0.98, 0.76, 0.84, 1.0),
		Color(0.88, 0.56, 0.70, 1.0),
	]
	for i in 125:
		var tx := srng.randf_range(95.0, 232.0)
		var tz := srng.randf_range(12.0, 118.0)
		trees.append({ "pos": Vector3(tx, 1.6, tz), "scale": srng.randf_range(0.85, 1.4), "color": sakura_cols[srng.randi() % sakura_cols.size()] })
	for i in 40:
		var ang := TAU * float(i) / 40.0
		var rad := srng.randf_range(34.0, 58.0)
		trees.append({ "pos": Vector3(68.0 + cos(ang) * rad, 1.6, -18.0 + sin(ang) * rad), "scale": srng.randf_range(0.85, 1.3), "color": sakura_cols[srng.randi() % sakura_cols.size()] })
	root.add_child(WorldBuilder.make_trees_multimesh(trees, theme))

	# --- Moving Tokyo Bay Ferries & Water Buses ---
	var boats := []
	var boat_defs := [
		{ "z": 215.0, "x": -180.0, "dir": 1.0,  "speed": 15.0, "col": Color(0.86, 0.88, 0.92, 1.0) },
		{ "z": 255.0, "x":  220.0, "dir": -1.0, "speed": 13.0, "col": Color(0.16, 0.28, 0.42, 1.0) },
		{ "z": 295.0, "x": -340.0, "dir": 1.0,  "speed": 14.0, "col": Color(0.72, 0.20, 0.22, 1.0) },
	]
	for bd in boat_defs:
		var bn := WorldBuilder.make_boat(bd["col"], theme)
		bn.position = Vector3(bd["x"], 0.1, bd["z"])
		bn.rotation.y = PI * 0.5 if bd["dir"] > 0.0 else -PI * 0.5
		root.add_child(bn)
		boats.append({ "node": bn, "axis": "x", "dir": bd["dir"], "speed": bd["speed"], "min": -680.0, "max": 680.0 })

	# --- Iconic Tokyo Landmarks ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Tokyo Tower at (-78, 1, 52)
	var tt := Vector3(-78.0, 1.0, 52.0)
	var tt_red := Color(0.84, 0.20, 0.14, 1.0)
	var tt_white := Color(0.90, 0.91, 0.93, 1.0)
	var tt_glow := Color(1.0, 0.86, 0.62, 0.05)
	var levels := [
		[0.0, 32.0], [34.0, 22.0], [68.0, 14.0], [92.0, 11.0],
		[126.0, 7.2], [156.0, 4.5], [186.0, 2.2]
	]
	for li in range(levels.size() - 1):
		var y0: float = levels[li][0]
		var r0: float = levels[li][1]
		var y1: float = levels[li + 1][0]
		var r1: float = levels[li + 1][1]
		var col := tt_red if li % 2 == 0 else tt_white
		for ci in 4:
			var a := PI * 0.25 + float(ci) * PI * 0.5
			var a_next := a + PI * 0.5
			var p0 := tt + Vector3(cos(a) * r0, y0, sin(a) * r0)
			var p1 := tt + Vector3(cos(a) * r1, y1, sin(a) * r1)
			var q0 := tt + Vector3(cos(a_next) * r0, y0, sin(a_next) * r0)
			var q1 := tt + Vector3(cos(a_next) * r1, y1, sin(a_next) * r1)
			lmb.add_beam(p0, p1, 1.45, col)
			lmb.add_beam(p1, q1, 0.95, col)
			lmb.add_beam(p0, q1, 0.65, col)
	lmb.add_box(tt + Vector3(0.0, 78.0, 0.0), Vector3(24.0, 11.0, 24.0), tt_red)
	lmb.add_box(tt + Vector3(0.0, 78.0, 0.0), Vector3(25.2, 4.0, 25.2), tt_glow)
	lmb.add_box(tt + Vector3(0.0, 146.0, 0.0), Vector3(13.0, 8.0, 13.0), tt_white)
	lmb.add_box(tt + Vector3(0.0, 146.0, 0.0), Vector3(13.8, 3.2, 13.8), tt_glow)
	lmb.add_cylinder(tt + Vector3(0.0, 186.0, 0.0), 1.6, 0.3, 34.0, 6, tt_white)
	lmb.add_sphere(tt + Vector3(0.0, 220.0, 0.0), 2.2, 4, 6, Color(1.0, 0.25, 0.16, 0.0))

	# 2. Tokyo Skytree at (180, 1, -135)
	var st := Vector3(180.0, 1.0, -135.0)
	var sky_ice := Color(0.76, 0.84, 0.92, 1.0)
	var sky_cyan := Color(0.45, 0.86, 1.0, 0.12)
	lmb.add_cylinder(st, 22.0, 11.0, 125.0, 8, sky_ice)
	lmb.add_cylinder(st + Vector3(0.0, 125.0, 0.0), 11.0, 7.2, 95.0, 10, sky_ice)
	lmb.add_cylinder(st + Vector3(0.0, 152.0, 0.0), 18.0, 19.5, 16.0, 14, Color(0.62, 0.72, 0.84, 1.0))
	lmb.add_cylinder(st + Vector3(0.0, 156.0, 0.0), 20.0, 20.0, 5.0, 14, sky_cyan)
	lmb.add_cylinder(st + Vector3(0.0, 206.0, 0.0), 12.5, 13.0, 10.0, 14, Color(0.62, 0.72, 0.84, 1.0))
	lmb.add_cylinder(st + Vector3(0.0, 208.0, 0.0), 13.5, 13.5, 3.6, 14, Color(0.72, 0.56, 1.0, 0.12))
	lmb.add_cylinder(st + Vector3(0.0, 220.0, 0.0), 5.0, 0.6, 78.0, 8, sky_ice)
	lmb.add_sphere(st + Vector3(0.0, 298.0, 0.0), 2.4, 4, 6, sky_cyan)

	# 3. Mount Fuji at (-680, -4, -760)
	var fj := Vector3(-680.0, -4.0, -760.0)
	lmb.add_cylinder(fj, 620.0, 390.0, 140.0, 18, Color(0.18, 0.19, 0.28, 1.0))
	lmb.add_cylinder(fj + Vector3(0.0, 140.0, 0.0), 390.0, 210.0, 150.0, 18, Color(0.28, 0.28, 0.38, 1.0))
	lmb.add_cylinder(fj + Vector3(0.0, 290.0, 0.0), 210.0, 62.0, 165.0, 18, Color(0.94, 0.90, 0.92, 1.0))
	for si in 10:
		var a := TAU * float(si) / 10.0
		lmb.add_cone(fj + Vector3(cos(a) * 185.0, 235.0, sin(a) * 185.0), 42.0, 95.0, 6, Color(0.94, 0.90, 0.92, 1.0))

	# 4. Senso-ji Five-Tiered Red Pagoda & Vermilion Torii Gate at (68, 2, -18)
	var pg := Vector3(68.0, 2.0, -18.0)
	var vermilion := Color(0.76, 0.18, 0.12, 1.0)
	var tile_dark := Color(0.16, 0.17, 0.20, 1.0)
	lmb.add_box(pg + Vector3(0.0, 2.5, 0.0), Vector3(26.0, 5.0, 26.0), Color(0.46, 0.45, 0.42, 1.0))
	var py := 5.0
	for tier in 5:
		var body_w := 16.0 - float(tier) * 1.9
		var roof_w := body_w + 10.0
		lmb.add_box(pg + Vector3(0.0, py + 5.0, 0.0), Vector3(body_w, 10.0, body_w), vermilion)
		lmb.add_box(pg + Vector3(0.0, py + 10.2, 0.0), Vector3(roof_w, 2.2, roof_w), tile_dark)
		lmb.add_pyramid(pg + Vector3(0.0, py + 11.2, 0.0), roof_w, roof_w, 4.5, tile_dark)
		py += 11.5
	lmb.add_cylinder(pg + Vector3(0.0, py + 2.0, 0.0), 1.0, 0.35, 16.0, 6, Color(0.78, 0.64, 0.30, 1.0))
	var tg := pg + Vector3(0.0, 0.0, 42.0)
	lmb.add_cylinder(tg + Vector3(-11.0, 0.0, 0.0), 1.8, 1.5, 22.0, 8, vermilion)
	lmb.add_cylinder(tg + Vector3(11.0, 0.0, 0.0), 1.8, 1.5, 22.0, 8, vermilion)
	lmb.add_box(tg + Vector3(0.0, 21.5, 0.0), Vector3(31.0, 2.8, 3.2), vermilion)
	lmb.add_box(tg + Vector3(0.0, 23.2, 0.0), Vector3(33.0, 1.2, 3.6), tile_dark)
	lmb.add_box(tg + Vector3(0.0, 16.5, 0.0), Vector3(25.0, 1.8, 2.2), vermilion)
	# Warm glowing red temple lanterns flanking the Torii gate
	for lx in [-16.0, 16.0]:
		lmb.add_sphere(tg + Vector3(lx, 12.0, 6.0), 2.4, 5, 6, Color(1.0, 0.28, 0.14, 0.05))

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "TokyoLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Dense Open-World Tokyo Skyline + Architectural Neon LED Signs + Rooftop Props ---
	var nmb := WorldBuilder.MeshBuilder.new()
	var neon_cols := [
		Color(1.0, 0.22, 0.56, 1.0), Color(0.22, 0.86, 1.0, 1.0),
		Color(1.0, 0.74, 0.22, 1.0), Color(0.98, 0.28, 0.24, 1.0), Color(0.68, 0.36, 1.0, 1.0),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 202603
	var blocks: Array = []
	var palettes := [
		Color(0.22, 0.25, 0.32), Color(0.28, 0.31, 0.38),
		Color(0.34, 0.35, 0.40), Color(0.18, 0.22, 0.30), Color(0.30, 0.28, 0.34),
	]
	for i in 350:
		var bx := rng.randf_range(-640.0, 640.0)
		var bz := rng.randf_range(-560.0, 128.0)
		if Vector2(bx - (-78.0), bz - 52.0).length() < 62.0:
			continue
		if Vector2(bx - 180.0, bz - (-135.0)).length() < 65.0:
			continue
		if Vector2(bx - 68.0, bz - (-18.0)).length() < 82.0:
			continue
		if absf(bx - 165.0) < 76.0 and absf(bz - 65.0) < 62.0:
			continue
		if absf(bx - (-18.0)) < 18.0 or absf(bz - (-155.0)) < 16.0:
			continue
		var is_shinjuku := (bx < -80.0 and bz < -60.0)
		var h := rng.randf_range(64.0, 174.0) if is_shinjuku else rng.randf_range(24.0, 92.0)
		var w := rng.randf_range(16.0, 32.0)
		var d := rng.randf_range(16.0, 32.0)
		blocks.append({
			"pos": Vector3(bx, 1.5, bz), "size": Vector3(w, h, d),
			"rot_y": 0.0, "color": palettes[rng.randi() % palettes.size()]
		})
		if rng.randf() < 0.36 and h > 44.0:
			var nc: Color = neon_cols[rng.randi() % neon_cols.size()]
			if rng.randf() < 0.55:
				nmb.add_box(Vector3(bx + w * 0.34, h * 0.65, bz + d * 0.52), Vector3(2.8, h * 0.32, 0.8), nc)
			else:
				nmb.add_box(Vector3(bx, h * 0.86, bz + d * 0.52), Vector3(w * 0.78, 3.2, 0.8), nc)

	root.add_child(WorldBuilder.make_city_multimesh(blocks, theme))
	root.add_child(WorldBuilder.make_rooftop_props(blocks, theme))

	var neon_mat := ShaderMaterial.new()
	neon_mat.shader = load("res://assets/shaders/neon_sign.gdshader")
	neon_mat.set_shader_parameter("fog_color", theme["fog_color"])
	var neon_mi := MeshInstance3D.new()
	neon_mi.name = "TokyoNeonSigns"
	neon_mi.mesh = nmb.commit()
	neon_mi.material_override = neon_mat
	root.add_child(neon_mi)

	# --- Gameplay + 24 Optional Dragon Orbs ---
	var landmarks := [
		{ "name": "Tokyo Tower", "pos": Vector3(-78.0, 110.0, 52.0), "radius": 115.0, "discovered": false },
		{ "name": "Tokyo Skytree", "pos": Vector3(180.0, 165.0, -135.0), "radius": 130.0, "discovered": false },
		{ "name": "Senso-ji Pagoda", "pos": Vector3(68.0, 48.0, -18.0), "radius": 105.0, "discovered": false },
		{ "name": "Shinjuku Neon Skyline", "pos": Vector3(-210.0, 115.0, -165.0), "radius": 130.0, "discovered": false },
		{ "name": "Mount Fuji", "pos": Vector3(-520.0, 260.0, -560.0), "radius": 260.0, "discovered": false },
	]
	var ring_specs := [
		{ "pos": Vector3(-42.0, 92.0, 115.0), "ry": 0.45 },
		{ "pos": Vector3(0.0, 88.0, 18.0), "ry": 0.85 },
		{ "pos": Vector3(68.0, 74.0, -18.0), "ry": 0.35 },
		{ "pos": Vector3(135.0, 145.0, -95.0), "ry": 0.65 },
		{ "pos": Vector3(-165.0, 130.0, -110.0), "ry": 1.1 },
		{ "pos": Vector3(-280.0, 175.0, -280.0), "ry": 0.78 },
	]
	var rings := []
	for rs in ring_specs:
		var rn := WorldBuilder.make_sky_ring(rs["pos"], rs["ry"], 20.0)
		root.add_child(rn)
		rings.append({ "node": rn, "pos": rs["pos"], "radius": 23.0, "cleared": false })

	var thermals := [
		{ "pos": Vector3(10.0, 0.0, 110.0), "radius": 28.0, "height": 220.0 },
		{ "pos": Vector3(110.0, 0.0, -80.0), "radius": 28.0, "height": 260.0 },
		{ "pos": Vector3(-260.0, 0.0, -240.0), "radius": 34.0, "height": 300.0 },
	]
	for th in thermals:
		root.add_child(WorldBuilder.make_thermal_column(th["pos"], th["radius"], th["height"]))

	var lantern_positions := [
		Vector3(-25.0, 76.0, 72.0), Vector3(68.0, 58.0, 28.0),
		Vector3(120.0, 110.0, -55.0), Vector3(-120.0, 95.0, -55.0), Vector3(-210.0, 128.0, -180.0),
	]
	var lanterns := []
	for lp in lantern_positions:
		var ln := WorldBuilder.make_lantern(lp)
		root.add_child(ln)
		lanterns.append({ "node": ln, "pos": lp, "ignited": false })

	var orb_positions := [
		Vector3(-78.0, 232.0, 52.0), Vector3(-78.0, 56.0, 52.0), Vector3(180.0, 308.0, -135.0),
		Vector3(180.0, 178.0, -135.0), Vector3(68.0, 92.0, -18.0), Vector3(68.0, 32.0, 24.0),
		Vector3(165.0, 32.0, 65.0), Vector3(60.0, 34.0, 260.0), Vector3(110.0, 42.0, 360.0),
		Vector3(-18.0, 42.0, 95.0), Vector3(-18.0, 54.0, -45.0), Vector3(-18.0, 66.0, -195.0),
		Vector3(-140.0, 115.0, -155.0), Vector3(-255.0, 145.0, -155.0), Vector3(-340.0, 92.0, -60.0),
		Vector3(-220.0, 46.0, 140.0), Vector3(240.0, 46.0, 140.0), Vector3(310.0, 88.0, -45.0),
		Vector3(-120.0, 38.0, 225.0), Vector3(195.0, 36.0, 235.0), Vector3(-420.0, 210.0, -440.0),
		Vector3(-320.0, 165.0, -320.0), Vector3(65.0, 112.0, -245.0), Vector3(-95.0, 134.0, -280.0),
	]
	var orbs := []
	for op in orb_positions:
		var onode := WorldBuilder.make_dragon_orb(op)
		root.add_child(onode)
		orbs.append({ "node": onode, "pos": op, "collected": false })

	return {
		"id": "tokyo",
		"name": "Japan — Tokyo",
		"subtitle": "Electric Neon Dusk beneath Mount Fuji",
		"root": root,
		"spawn_pos": Vector3(12.0, 98.0, 255.0),
		"spawn_yaw": 0.24,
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
