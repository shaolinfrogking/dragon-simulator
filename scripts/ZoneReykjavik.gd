class_name ZoneReykjavik
extends RefCounted

static func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Zone_Reykjavik"

	var theme := {
		"sun_dir": Vector3(-0.62, 0.14, -0.77).normalized(),
		"sun_color": Color(0.84, 0.88, 1.0),
		"ambient_color": Color(0.18, 0.28, 0.36),
		"fog_color": Color(0.14, 0.22, 0.30),
		"zenith_color": Color(0.018, 0.035, 0.09),
		"mid_color": Color(0.06, 0.13, 0.22),
		"horizon_color": Color(0.24, 0.32, 0.42),
		"nadir_color": Color(0.02, 0.04, 0.08),
		"water_deep": Color(0.018, 0.055, 0.10),
		"water_shallow": Color(0.06, 0.16, 0.23),
		"city_refl": Color(0.24, 0.86, 0.68),
		"street_glow": Color(1.0, 0.72, 0.34),
		"lamp_color": Color(1.0, 0.82, 0.48, 0.0),
		"window_a": Color(1.0, 0.80, 0.42),
		"window_b": Color(0.66, 0.90, 1.0),
		"window_density": 0.58,
		"cloud_top": Color(0.46, 0.72, 0.76),
		"cloud_bottom": Color(0.10, 0.16, 0.24),
		"star_intensity": 0.75,
		"aurora_strength": 1.0,
		"fog_start": 250.0,
		"fog_end": 2000.0,
		"water_reflect": Color(0.18, 0.56, 0.52),
		"albedo_tex": "res://assets/textures/stone_building_albedo.png",
		"emit_tex": "res://assets/textures/stone_building_emit.png",
		"tex_scale": 0.034,
	}

	var sky_node := WorldBuilder.make_sky_dome(theme)
	root.add_child(sky_node)
	var water_node := WorldBuilder.make_water_plane(Vector2(7800.0, 7800.0), 0.0, theme)
	root.add_child(water_node)
	root.add_child(WorldBuilder.make_clouds_multimesh(505, 22, 185.0, 380.0, 1650.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Urban Road Grid Slab (Reykjavik Harbour & Town) ---
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(0.0, 1.15, -260.0), Vector2(1620.0, 820.0), theme, 48.0, 12.0))

	# --- Snowy Hills, Basalt Harbour Seawalls, Floating Sea Ice, Icebergs & Volcanic Mountain Ring ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var snow_white := Color(0.86, 0.91, 0.96, 1.0)
	var snow_blue := Color(0.72, 0.82, 0.92, 1.0)
	var ice_cyan := Color(0.60, 0.86, 0.96, 1.0)
	var basalt_dark := Color(0.18, 0.20, 0.24, 1.0)
	var magma_glow := Color(1.0, 0.36, 0.08, 0.0)

	# Basalt seawalls & snowy harbour promenade
	gmb.add_box(Vector3(0.0, 1.5, 146.0), Vector3(1720.0, 4.4, 14.0), basalt_dark)
	gmb.add_box(Vector3(0.0, 1.6, 128.0), Vector3(1600.0, 1.1, 24.0), snow_white)
	# Elevated snowy hilltop for Hallgrimskirkja & Perlan
	gmb.add_box(Vector3(0.0, 2.8, -85.0), Vector3(145.0, 3.8, 125.0), snow_white)
	gmb.add_box(Vector3(215.0, 5.2, -195.0), Vector3(135.0, 9.0, 135.0), snow_blue)
	# Snowy inland apron
	gmb.add_box(Vector3(0.0, 1.0, -960.0), Vector3(3600.0, 2.4, 760.0), snow_blue)

	# Floating Sea Ice Chunks & Jagged Icebergs in the Fjord Harbour!
	var irng := RandomNumberGenerator.new()
	irng.seed = 50501
	for ii in 42:
		var ix := irng.randf_range(-720.0, 720.0)
		var iz := irng.randf_range(172.0, 460.0)
		if absf(ix) < 62.0 and iz > 260.0 and iz < 370.0:
			continue
		var floe_w := irng.randf_range(10.0, 34.0)
		var floe_d := irng.randf_range(8.0, 26.0)
		gmb.add_box(Vector3(ix, 0.5, iz), Vector3(floe_w, 1.6, floe_d), snow_white, irng.randf_range(0.0, TAU))
		if ii % 3 == 0:
			var berg_h := irng.randf_range(12.0, 36.0)
			gmb.add_cone(Vector3(ix, 0.4, iz), floe_w * 0.42, berg_h, 5, ice_cyan if ii % 2 == 0 else snow_white)

	# Snow-Dusted Volcanic Mountain Ring with Glowing Magma Fissures & Lava Veins!
	var peaks := [
		Vector3(-920.0, -2.0, -780.0),
		Vector3(-480.0, -2.0, -940.0),
		Vector3(  20.0, -2.0, -1040.0),
		Vector3( 520.0, -2.0, -920.0),
		Vector3( 960.0, -2.0, -740.0),
		Vector3(-1080.0, -2.0, -220.0),
		Vector3( 1080.0, -2.0, -220.0),
	]
	for pi in peaks.size():
		var pk: Vector3 = peaks[pi]
		var r := 310.0 + float(pi % 3) * 65.0
		var h := 240.0 + float(pi % 2) * 85.0
		# Dark volcanic basalt lower slopes
		gmb.add_cylinder(pk, r, r * 0.52, h * 0.55, 10, basalt_dark)
		# Snow-dusted upper volcanic cone
		gmb.add_cylinder(pk + Vector3(0.0, h * 0.55, 0.0), r * 0.52, r * 0.14, h * 0.45, 10, snow_white)
		# Glowing molten caldera rim & magma fissure veins!
		gmb.add_sphere(pk + Vector3(0.0, h - 4.0, 0.0), r * 0.13, 4, 6, magma_glow)
		for vi in 3:
			var va := float(vi) * 0.85 - 0.85 + (0.3 if pi % 2 == 0 else -0.2)
			var top_p := pk + Vector3(sin(va) * r * 0.16, h * 0.92, cos(va) * r * 0.16)
			var bot_p := pk + Vector3(sin(va) * r * 0.72, h * 0.18, cos(va) * r * 0.72)
			gmb.add_beam(top_p, bot_p, 4.2, magma_glow)

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "ReykjavikTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Animated Moving Traffic Streams along Reykjavik Waterfront & Ring Road ---
	var traffic_specs := [
		[Vector3(-640.0, 1.8, 128.0), Vector3(640.0, 1.8, 128.0), 12.0, 0.42],
		[Vector3(-640.0, 1.8, -16.0), Vector3(640.0, 1.8, -16.0), 11.0, 0.40],
		[Vector3(-640.0, 1.8, -220.0), Vector3(640.0, 1.8, -220.0), 12.0, 0.42],
		[Vector3(-92.0, 1.8, -560.0), Vector3(-92.0, 1.8, 130.0), 11.0, 0.38],
		[Vector3( 96.0, 1.8, -560.0), Vector3( 96.0, 1.8, 130.0), 11.0, 0.38],
	]
	for ts in traffic_specs:
		root.add_child(WorldBuilder.make_traffic_strip(ts[0], ts[1], ts[2], ts[3]))

	# --- Warm Golden Nordic Streetlamps ---
	var lamps: Array = []
	for lx in range(-580, 600, 40):
		lamps.append(Vector3(float(lx), 1.6, 138.0))
	for lz in range(-480, 125, 44):
		lamps.append(Vector3(-82.0, 1.6, float(lz)))
		lamps.append(Vector3( 86.0, 1.6, float(lz)))
	root.add_child(WorldBuilder.make_street_lamps_multimesh(lamps, theme))

	# --- Snow-Dusted Nordic Pine & Birch Trees ---
	var trng := RandomNumberGenerator.new()
	trng.seed = 5505
	var trees: Array = []
	var pine_cols := [
		Color(0.18, 0.30, 0.26, 1.0),
		Color(0.24, 0.36, 0.34, 1.0),
		Color(0.76, 0.84, 0.90, 1.0),
	]
	for i in 95:
		var tx := trng.randf_range(-520.0, 520.0)
		var tz := trng.randf_range(-460.0, 110.0)
		if Vector2(tx, tz - (-85.0)).length() < 70.0:
			continue
		trees.append({ "pos": Vector3(tx, 1.6, tz), "scale": trng.randf_range(0.85, 1.35), "color": pine_cols[trng.randi() % pine_cols.size()] })
	root.add_child(WorldBuilder.make_trees_multimesh(trees, theme))

	# --- Nordic Fishing Trawlers & Fjord Ferries ---
	var boats := []
	var boat_defs := [
		{ "z": 210.0, "x": -240.0, "dir": 1.0,  "speed": 11.0, "col": Color(0.78, 0.20, 0.18, 1.0) },
		{ "z": 265.0, "x":  260.0, "dir": -1.0, "speed": 10.0, "col": Color(0.18, 0.36, 0.56, 1.0) },
		{ "z": 310.0, "x": -120.0, "dir": 1.0,  "speed": 12.0, "col": Color(0.86, 0.72, 0.22, 1.0) },
	]
	for bd in boat_defs:
		var bn := WorldBuilder.make_boat(bd["col"], theme)
		bn.position = Vector3(bd["x"], 0.1, bd["z"])
		bn.rotation.y = PI * 0.5 if bd["dir"] > 0.0 else -PI * 0.5
		root.add_child(bn)
		boats.append({ "node": bn, "axis": "x", "dir": bd["dir"], "speed": bd["speed"], "min": -680.0, "max": 680.0 })

	# --- 5 Iconic Reykjavik Landmarks ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Hallgrimskirkja at (0, 4.5, -85) — Iconic Stepped Basalt-Column Cathedral Spire (~195m!)
	var hk := Vector3(0.0, 4.5, -85.0)
	var hk_stone := Color(0.78, 0.80, 0.84, 1.0)
	var hk_shade := Color(0.62, 0.66, 0.72, 1.0)
	var hk_uplight := Color(1.0, 0.82, 0.44, 0.10)
	# Central tower shaft & gothic pointed spire
	lmb.add_box(hk + Vector3(0.0, 72.0, 0.0), Vector3(24.0, 144.0, 26.0), hk_stone)
	lmb.add_pyramid(hk + Vector3(0.0, 144.0, 0.0), 22.0, 24.0, 52.0, hk_stone)
	# Clock face & warm lit gothic entrance arch
	lmb.add_sphere(hk + Vector3(0.0, 122.0, 13.4), 5.2, 5, 8, hk_uplight)
	lmb.add_box(hk + Vector3(0.0, 18.0, 13.6), Vector3(11.0, 34.0, 2.0), hk_uplight)
	# Cascading stepped basalt organ-pipe wings on both left & right!
	for step_i in range(1, 9):
		var col_h := 132.0 - float(step_i) * 14.5
		var col_x := 11.0 + float(step_i) * 6.8
		var col_c := hk_stone if step_i % 2 == 0 else hk_shade
		lmb.add_box(hk + Vector3(-col_x, col_h * 0.5, 0.0), Vector3(6.2, col_h, 20.0 - float(step_i) * 1.1), col_c)
		lmb.add_box(hk + Vector3( col_x, col_h * 0.5, 0.0), Vector3(6.2, col_h, 20.0 - float(step_i) * 1.1), col_c)
		# Warm golden architectural uplight along base of each column
		lmb.add_box(hk + Vector3(-col_x, 5.0, 9.8), Vector3(5.6, 10.0, 1.4), hk_uplight)
		lmb.add_box(hk + Vector3( col_x, 5.0, 9.8), Vector3(5.6, 10.0, 1.4), hk_uplight)
	# Rear cathedral nave
	lmb.add_box(hk + Vector3(0.0, 24.0, -34.0), Vector3(36.0, 48.0, 56.0), hk_shade)
	lmb.add_pyramid(hk + Vector3(0.0, 48.0, -34.0), 38.0, 58.0, 18.0, basalt_dark)

	# 2. Harpa Concert Hall at (-155, 2, 92) — Faceted Crystal-Glass Waterfront Hall
	var hp := Vector3(-155.0, 2.0, 92.0)
	var hp_glass := Color(0.28, 0.68, 0.86, 1.0)
	var hp_aurora := Color(0.22, 0.92, 0.72, 0.14)
	var hp_amber := Color(1.0, 0.74, 0.32, 0.14)
	lmb.add_box(hp + Vector3(0.0, 24.0, 0.0), Vector3(74.0, 48.0, 46.0), Color(0.18, 0.24, 0.32, 1.0))
	lmb.add_box(hp + Vector3(14.0, 32.0, -6.0), Vector3(44.0, 62.0, 36.0), hp_glass, 0.14)
	# Shimmering honeycomb crystal facade panels facing the harbour
	for gx in 6:
		for gy in 4:
			var pcol := hp_aurora if (gx + gy) % 2 == 0 else hp_amber
			lmb.add_box(hp + Vector3(-28.0 + float(gx) * 11.2, 8.0 + float(gy) * 10.5, 23.6), Vector3(9.4, 8.6, 1.6), pcol)

	# 3. Perlan Glass Dome at (215, 10, -195) — Geothermal Tanks & Crystal Dome
	var pl := Vector3(215.0, 10.0, -195.0)
	for ti in 6:
		var a := TAU * float(ti) / 6.0
		lmb.add_cylinder(pl + Vector3(cos(a) * 26.0, 0.0, sin(a) * 26.0), 11.5, 11.5, 34.0, 10, hk_stone)
	lmb.add_cylinder(pl + Vector3(0.0, 32.0, 0.0), 42.0, 42.0, 6.0, 12, basalt_dark)
	lmb.add_sphere(pl + Vector3(0.0, 36.0, 0.0), 34.0, 6, 12, hp_glass, Vector3(1.0, 0.72, 1.0))
	lmb.add_sphere(pl + Vector3(0.0, 42.0, 0.0), 22.0, 5, 10, hp_aurora, Vector3(1.0, 0.60, 1.0))

	# 4. Sun Voyager & Harbour Pier at (145, 2, 104) — Gleaming Steel Viking Ship Sculpture
	var sv := Vector3(145.0, 2.0, 104.0)
	var steel_col := Color(0.84, 0.90, 0.96, 1.0)
	lmb.add_box(sv + Vector3(0.0, 2.0, 18.0), Vector3(44.0, 4.0, 54.0), basalt_dark)
	lmb.add_beam(sv + Vector3(-20.0, 14.0, 18.0), sv + Vector3(20.0, 14.0, 18.0), 2.2, steel_col)
	for ri in 7:
		var rx := -16.0 + float(ri) * 5.3
		lmb.add_beam(sv + Vector3(rx, 5.0, 10.0), sv + Vector3(rx, 24.0, 18.0), 1.1, steel_col)
		lmb.add_beam(sv + Vector3(rx, 5.0, 26.0), sv + Vector3(rx, 24.0, 18.0), 1.1, steel_col)
	lmb.add_beam(sv + Vector3(-20.0, 14.0, 18.0), sv + Vector3(-28.0, 34.0, 18.0), 1.6, steel_col)
	lmb.add_beam(sv + Vector3( 20.0, 14.0, 18.0), sv + Vector3( 28.0, 32.0, 18.0), 1.6, steel_col)

	# 5. Old Town Colourful Nordic Quarter & Althingi Hall at (-185, 2, -135)
	var ot := Vector3(-185.0, 2.0, -135.0)
	var nordic_roofs := [
		Color(0.76, 0.20, 0.18, 1.0),
		Color(0.18, 0.42, 0.68, 1.0),
		Color(0.84, 0.64, 0.20, 1.0),
		Color(0.18, 0.52, 0.44, 1.0),
	]
	for oi in 6:
		var ox := -36.0 + float(oi % 3) * 36.0
		var oz := -22.0 + float(oi / 3) * 44.0
		var oh := 28.0 + float(oi % 2) * 14.0
		lmb.add_box(ot + Vector3(ox, oh * 0.5, oz), Vector3(26.0, oh, 28.0), hk_stone if oi % 2 == 0 else Color(0.28, 0.34, 0.42, 1.0))
		lmb.add_pyramid(ot + Vector3(ox, oh, oz), 28.0, 30.0, 14.0, nordic_roofs[oi % nordic_roofs.size()])

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "ReykjavikLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Colourful Nordic Town Buildings (Red, Blue, Ochre, Teal, Slate & Snow) ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 202605
	var blocks: Array = []
	var palettes := [
		Color(0.68, 0.22, 0.20), Color(0.22, 0.40, 0.60),
		Color(0.76, 0.60, 0.24), Color(0.22, 0.48, 0.42),
		Color(0.46, 0.50, 0.56), Color(0.74, 0.78, 0.84),
	]
	for i in 310:
		var bx := rng.randf_range(-620.0, 620.0)
		var bz := rng.randf_range(-520.0, 114.0)
		if Vector2(bx, bz - (-85.0)).length() < 86.0:
			continue
		if Vector2(bx - (-155.0), bz - 92.0).length() < 68.0:
			continue
		if Vector2(bx - 215.0, bz - (-195.0)).length() < 78.0:
			continue
		if Vector2(bx - 145.0, bz - 104.0).length() < 56.0:
			continue
		if Vector2(bx - (-185.0), bz - (-135.0)).length() < 74.0:
			continue
		if absf(bx - (-92.0)) < 16.0 or absf(bx - 96.0) < 16.0 or absf(bz - (-16.0)) < 16.0 or absf(bz - (-220.0)) < 16.0:
			continue
		var is_core := (absf(bx) < 260.0 and bz > -260.0 and bz < 90.0)
		var h := rng.randf_range(24.0, 64.0) if is_core else rng.randf_range(16.0, 46.0)
		var w := rng.randf_range(16.0, 30.0)
		var d := rng.randf_range(16.0, 30.0)
		blocks.append({
			"pos": Vector3(bx, 1.5, bz), "size": Vector3(w, h, d),
			"rot_y": 0.0, "color": palettes[rng.randi() % palettes.size()]
		})

	var city_mmi := WorldBuilder.make_city_multimesh(blocks, theme)
	root.add_child(city_mmi)

	# --- 5 Burnable Landmarks & Articulated Fleeing Pedestrians ---
	var landmarks := [
		{ "name": "Hallgrimskirkja", "pos": Vector3(0.0, 95.0, -85.0), "radius": 96.0, "height": 198.0, "mat": world_mat },
		{ "name": "Harpa Concert Hall", "pos": Vector3(-155.0, 38.0, 92.0), "radius": 82.0, "height": 74.0, "mat": world_mat },
		{ "name": "Perlan Glass Dome", "pos": Vector3(215.0, 44.0, -195.0), "radius": 84.0, "height": 78.0, "mat": world_mat },
		{ "name": "Sun Voyager Pier", "pos": Vector3(145.0, 22.0, 104.0), "radius": 72.0, "height": 42.0, "mat": world_mat },
		{ "name": "Old Town Quarter", "pos": Vector3(-185.0, 36.0, -135.0), "radius": 88.0, "height": 64.0, "mat": world_mat },
	]
	var people_zones := [
		{ "pos": Vector3(0.0, 1.0, 18.0), "spread": Vector2(120.0, 60.0) },
		{ "pos": Vector3(-155.0, 1.0, 128.0), "spread": Vector2(110.0, 28.0) },
		{ "pos": Vector3(145.0, 1.0, 126.0), "spread": Vector2(110.0, 28.0) },
		{ "pos": Vector3(-185.0, 1.0, -65.0), "spread": Vector2(95.0, 75.0) },
	]
	var burner := CityBurner.new()
	burner.name = "CityBurner"
	root.add_child(burner)
	burner.setup(city_mmi, blocks, landmarks, people_zones, 4405)

	var ground_mats: Array = []
	for ch in root.get_children():
		if ch is MeshInstance3D and ch.material_override is ShaderMaterial:
			var sm := ch.material_override as ShaderMaterial
			if sm.shader and sm.shader.resource_path.ends_with("urban_ground.gdshader"):
				ground_mats.append(sm)

	return {
		"id": "reykjavik",
		"name": "Iceland - Reykjavik",
		"subtitle": "Seal of Frost and Ash",
		"root": root,
		"burner": burner,
		"sky_mat": sky_node.material_override,
		"water_mat": water_node.material_override,
		"ground_mats": ground_mats,
		"spawn_pos": Vector3(24.0, 92.0, 295.0),
		"spawn_yaw": 0.08,
		"spawn_pitch": -0.05,
		"boats": boats,
		"anim_nodes": [],
		"sun_dir": theme["sun_dir"],
	}
