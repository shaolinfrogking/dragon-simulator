class_name ZoneDubai
extends RefCounted

static func build() -> Dictionary:
	var root := Node3D.new()
	root.name = "Zone_Dubai"

	var theme := {
		"sun_dir": Vector3(-0.74, 0.16, -0.65).normalized(),
		"sun_color": Color(1.0, 0.82, 0.44),
		"ambient_color": Color(0.32, 0.24, 0.22),
		"fog_color": Color(0.56, 0.36, 0.26),
		"zenith_color": Color(0.05, 0.05, 0.14),
		"mid_color": Color(0.30, 0.19, 0.27),
		"horizon_color": Color(0.92, 0.52, 0.24),
		"nadir_color": Color(0.08, 0.06, 0.08),
		"water_deep": Color(0.025, 0.09, 0.14),
		"water_shallow": Color(0.08, 0.22, 0.26),
		"city_refl": Color(1.0, 0.72, 0.30),
		"street_glow": Color(1.0, 0.74, 0.32),
		"lamp_color": Color(1.0, 0.84, 0.46, 0.0),
		"window_a": Color(1.0, 0.86, 0.50),
		"window_b": Color(0.58, 0.88, 0.98),
		"window_density": 0.64,
		"cloud_top": Color(0.98, 0.78, 0.54),
		"cloud_bottom": Color(0.34, 0.22, 0.24),
		"star_intensity": 0.34,
		"aurora_strength": 0.0,
		"fog_start": 260.0,
		"fog_end": 2050.0,
		"water_reflect": Color(0.76, 0.48, 0.24),
		"albedo_tex": "res://assets/textures/glass_tower_albedo.png",
		"emit_tex": "res://assets/textures/glass_tower_emit.png",
		"tex_scale": 0.026,
	}

	var sky_node := WorldBuilder.make_sky_dome(theme)
	root.add_child(sky_node)
	var water_node := WorldBuilder.make_water_plane(Vector2(7800.0, 7800.0), 0.0, theme)
	root.add_child(water_node)
	root.add_child(WorldBuilder.make_clouds_multimesh(404, 30, 175.0, 390.0, 1700.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Procedural Urban Road Grid Slabs (Sheikh Zayed Corridor & Marina) ---
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(0.0, 1.2, -310.0), Vector2(1800.0, 920.0), theme, 58.0, 15.0))
	# Offshore artificial island for Burj Al Arab
	root.add_child(WorldBuilder.make_urban_ground_slab(Vector3(220.0, 1.2, 230.0), Vector2(150.0, 130.0), theme, 36.0, 10.0))

	# --- Golden Desert Sand Dunes, Coastal Marina Seawall, Beach & Causeway ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var sand_warm := Color(0.76, 0.56, 0.34, 1.0)
	var sand_crest := Color(0.86, 0.66, 0.42, 1.0)
	var sand_deep := Color(0.62, 0.44, 0.26, 1.0)
	var seawall_col := Color(0.54, 0.48, 0.40, 1.0)

	# Coastal seawall & golden Jumeirah beach strip
	gmb.add_box(Vector3(0.0, 1.5, 152.0), Vector3(1900.0, 4.2, 14.0), seawall_col)
	gmb.add_box(Vector3(-420.0, 1.0, 170.0), Vector3(720.0, 2.2, 34.0), sand_crest)
	# Burj Al Arab causeway bridge from shore (220, 152) to island (220, 195)
	gmb.add_box(Vector3(220.0, 4.5, 174.0), Vector3(16.0, 2.4, 72.0), Color(0.72, 0.68, 0.60, 1.0))
	# Island ring & pier
	gmb.add_cylinder(Vector3(220.0, -1.0, 230.0), 88.0, 82.0, 3.6, 16, seawall_col)

	# Downtown Dubai Fountain Lake around Burj Khalifa
	gmb.add_box(Vector3(0.0, 1.55, -80.0), Vector3(175.0, 0.8, 130.0), Color(0.10, 0.34, 0.42, 1.0))
	gmb.add_box(Vector3(0.0, 1.70, -120.0), Vector3(92.0, 1.0, 92.0), Color(0.66, 0.60, 0.50, 1.0))

	# Sweeping Desert Sand Dunes framing the inland horizon & flanks
	gmb.add_box(Vector3(0.0, 0.5, -1250.0), Vector2(4400.0, 1100.0).x * Vector3(1, 0, 0) + Vector3(0, 2.5, 1100.0), sand_deep)
	var drng := RandomNumberGenerator.new()
	drng.seed = 40401
	for di in 38:
		var dx := drng.randf_range(-1650.0, 1650.0)
		var dz := drng.randf_range(-1380.0, -760.0)
		var r := drng.randf_range(120.0, 290.0)
		var h := drng.randf_range(34.0, 96.0)
		gmb.add_cone(Vector3(dx, 0.0, dz), r, h, 8, sand_warm if di % 2 == 0 else sand_crest)
	for side in [-1.0, 1.0]:
		for di in 14:
			var dx: float = float(side) * drng.randf_range(960.0, 1580.0)
			var dz := drng.randf_range(-780.0, 140.0)
			gmb.add_cone(Vector3(dx, 0.0, dz), drng.randf_range(110.0, 230.0), drng.randf_range(28.0, 72.0), 8, sand_warm)

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "DubaiTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Animated Moving Traffic Streams along Sheikh Zayed Road & Marina Boulevard ---
	var traffic_specs := [
		[Vector3(-760.0, 1.8, 134.0), Vector3(760.0, 1.8, 134.0), 14.0, 0.50],
		[Vector3(-760.0, 1.8, -12.0), Vector3(760.0, 1.8, -12.0), 14.0, 0.46],
		[Vector3(-760.0, 1.8, -225.0), Vector3(760.0, 1.8, -225.0), 13.0, 0.44],
		[Vector3(-95.0, 1.8, -680.0), Vector3(-95.0, 1.8, 136.0), 12.0, 0.46],
		[Vector3(95.0, 1.8, -680.0), Vector3(95.0, 1.8, 136.0), 12.0, 0.46],
		[Vector3(220.0, 6.0, 142.0), Vector3(220.0, 6.0, 212.0), 10.0, 0.34], # Burj Al Arab causeway
	]
	for ts in traffic_specs:
		root.add_child(WorldBuilder.make_traffic_strip(ts[0], ts[1], ts[2], ts[3]))

	# --- Glowing Golden Boulevard Streetlamps ---
	var lamps: Array = []
	for lx in range(-660, 680, 42):
		lamps.append(Vector3(float(lx), 1.6, 144.0))
		lamps.append(Vector3(float(lx), 1.6, -2.0))
	for lz in range(-580, 130, 48):
		lamps.append(Vector3(-84.0, 1.6, float(lz)))
		lamps.append(Vector3(84.0, 1.6, float(lz)))
	for cz in range(150, 215, 18):
		lamps.append(Vector3(212.0, 5.8, float(cz)))
		lamps.append(Vector3(228.0, 5.8, float(cz)))
	root.add_child(WorldBuilder.make_street_lamps_multimesh(lamps, theme))

	# --- Palm-Lined Boulevard & Oasis Parks ---
	var prng := RandomNumberGenerator.new()
	prng.seed = 4404
	var trees: Array = []
	var palm_cols := [
		Color(0.24, 0.46, 0.20, 1.0),
		Color(0.30, 0.52, 0.22, 1.0),
		Color(0.20, 0.40, 0.18, 1.0),
	]
	for px in range(-580, 600, 26):
		trees.append({ "pos": Vector3(float(px), 1.6, 150.0), "scale": prng.randf_range(0.95, 1.35), "color": palm_cols[prng.randi() % palm_cols.size()] })
	for i in 65:
		var ang := TAU * float(i) / 65.0
		var rad := prng.randf_range(68.0, 108.0)
		trees.append({ "pos": Vector3(cos(ang) * rad, 1.6, -100.0 + sin(ang) * rad), "scale": prng.randf_range(0.9, 1.3), "color": palm_cols[prng.randi() % palm_cols.size()] })
	root.add_child(WorldBuilder.make_trees_multimesh(trees, theme))

	# --- Luxury Yachts & Arabian Dhows cruising the Gulf Marina ---
	var boats := []
	var boat_defs := [
		{ "z": 210.0, "x": -220.0, "dir": 1.0,  "speed": 14.0, "col": Color(0.95, 0.95, 0.97, 1.0) },
		{ "z": 265.0, "x":  40.0,  "dir": -1.0, "speed": 12.0, "col": Color(0.90, 0.76, 0.42, 1.0) },
		{ "z": 315.0, "x": -380.0, "dir": 1.0,  "speed": 16.0, "col": Color(0.18, 0.36, 0.52, 1.0) },
		{ "z": 350.0, "x":  360.0, "dir": -1.0, "speed": 13.0, "col": Color(0.96, 0.94, 0.90, 1.0) },
	]
	for bd in boat_defs:
		var bn := WorldBuilder.make_boat(bd["col"], theme)
		bn.position = Vector3(bd["x"], 0.1, bd["z"])
		bn.rotation.y = PI * 0.5 if bd["dir"] > 0.0 else -PI * 0.5
		root.add_child(bn)
		boats.append({ "node": bn, "axis": "x", "dir": bd["dir"], "speed": bd["speed"], "min": -740.0, "max": 740.0 })

	# --- 5 Iconic Dubai Landmarks ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Burj Khalifa at (0, 2, -120) — Monumental Y-Plan Tiered Glass Spire (~345m!)
	var bk := Vector3(0.0, 2.0, -120.0)
	var bk_glass := Color(0.68, 0.78, 0.88, 1.0)
	var bk_steel := Color(0.84, 0.86, 0.90, 1.0)
	var bk_gold := Color(1.0, 0.84, 0.44, 0.12)
	# Central hexagonal core rising all the way up
	lmb.add_cylinder(bk, 18.0, 13.5, 165.0, 6, bk_glass)
	lmb.add_cylinder(bk + Vector3(0.0, 165.0, 0.0), 13.5, 7.2, 95.0, 6, bk_steel)
	lmb.add_cylinder(bk + Vector3(0.0, 260.0, 0.0), 7.2, 2.2, 46.0, 6, bk_glass)
	lmb.add_cylinder(bk + Vector3(0.0, 306.0, 0.0), 1.8, 0.25, 42.0, 6, bk_steel)
	lmb.add_sphere(bk + Vector3(0.0, 349.0, 0.0), 2.8, 4, 6, Color(1.0, 0.92, 0.62, 0.0))
	# Three radial Y-plan buttressed wings with spiraling setbacks
	var wing_heights := [
		[48.0, 98.0, 152.0, 205.0],
		[66.0, 118.0, 172.0, 226.0],
		[82.0, 136.0, 190.0, 246.0],
	]
	for wi in 3:
		var ang := float(wi) * (TAU / 3.0) + 0.35
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		for ti in 4:
			var h: float = wing_heights[wi][ti]
			var dist := 26.0 - float(ti) * 5.2
			var w := 13.5 - float(ti) * 2.0
			var d := 22.0 - float(ti) * 3.4
			var col := bk_glass if (ti % 2 == 0) else bk_steel
			lmb.add_box(bk + dir * dist + Vector3(0.0, h * 0.5, 0.0), Vector3(d, h, w), col, -ang)
			# Glowing golden setback crown band
			lmb.add_box(bk + dir * dist + Vector3(0.0, h + 0.8, 0.0), Vector3(d + 0.8, 1.8, w + 0.8), bk_gold, -ang)

	# 2. Burj Al Arab at (220, 2, 230) — Iconic Offshore Sail Tower (~192m)
	var ba := Vector3(220.0, 2.0, 230.0)
	var ba_white := Color(0.95, 0.94, 0.92, 1.0)
	var ba_gold := Color(0.94, 0.76, 0.34, 1.0)
	var ba_cyan := Color(0.36, 0.88, 0.98, 0.14)
	# Stacked billowing curved sail profile (wider in the middle, tapering to base & peak)
	for si in 14:
		var t := float(si) / 13.0
		var y := t * 158.0
		var sail_bulge := sin(t * PI) * 22.0
		var depth_z := 18.0 + sail_bulge
		var width_x := 22.0 * (1.0 - t * 0.42)
		lmb.add_box(ba + Vector3(0.0, y + 6.0, -sail_bulge * 0.28), Vector3(width_x, 12.2, depth_z), ba_white)
		if si % 2 == 0:
			lmb.add_box(ba + Vector3(0.0, y + 6.0, -sail_bulge * 0.28 + depth_z * 0.48), Vector3(width_x * 0.55, 8.0, 1.8), ba_cyan)
	# Diagonal exoskeleton ribs & tall rear mast spine
	lmb.add_cylinder(ba + Vector3(0.0, 0.0, 14.0), 4.2, 2.0, 192.0, 8, ba_white)
	lmb.add_beam(ba + Vector3(-16.0, 12.0, 8.0), ba + Vector3(0.0, 168.0, 14.0), 1.8, ba_gold)
	lmb.add_beam(ba + Vector3(16.0, 12.0, 8.0), ba + Vector3(0.0, 168.0, 14.0), 1.8, ba_gold)
	# Iconic cantilevered helipad disc near the top!
	lmb.add_cylinder(ba + Vector3(0.0, 134.0, -24.0), 13.5, 13.5, 2.8, 12, ba_gold)
	lmb.add_box(ba + Vector3(0.0, 132.5, -14.0), Vector3(10.0, 3.2, 18.0), ba_white)

	# 3. Dubai Frame at (-245, 2, -45) — Colossal Gleaming Gold Monument (~148m)
	var df := Vector3(-245.0, 2.0, -45.0)
	var gold_frame := Color(0.94, 0.74, 0.26, 1.0)
	var gold_glow := Color(1.0, 0.86, 0.42, 0.14)
	lmb.add_box(df + Vector3(0.0, 6.0, 0.0), Vector3(108.0, 12.0, 22.0), Color(0.42, 0.38, 0.34, 1.0))
	lmb.add_box(df + Vector3(-42.0, 76.0, 0.0), Vector3(15.0, 136.0, 16.0), gold_frame)
	lmb.add_box(df + Vector3( 42.0, 76.0, 0.0), Vector3(15.0, 136.0, 16.0), gold_frame)
	lmb.add_box(df + Vector3(0.0, 142.0, 0.0), Vector3(100.0, 14.0, 17.0), gold_frame)
	lmb.add_box(df + Vector3(0.0, 142.0, 0.0), Vector3(88.0, 6.0, 18.2), gold_glow)

	# 4. Museum of the Future at (175, 2, -35) — Silver-Gold Oval Torus Landmark
	var mf := Vector3(175.0, 2.0, -35.0)
	var mf_silver := Color(0.84, 0.88, 0.92, 1.0)
	lmb.add_cylinder(mf, 44.0, 32.0, 16.0, 12, Color(0.24, 0.44, 0.22, 1.0))
	# Sculpted torus ring built from angled segments around an upright oval
	for ti in 16:
		var a := TAU * float(ti) / 16.0
		var ox := cos(a) * 28.0
		var oy := 44.0 + sin(a) * 24.0
		lmb.add_sphere(mf + Vector3(ox, oy, 0.0), 10.5, 5, 8, mf_silver if ti % 2 == 0 else bk_gold, Vector3(1.1, 1.0, 1.4))

	# 5. Cayan Twisted Tower & Marina Crown at (-185, 2, 85)
	var ct := Vector3(-185.0, 2.0, 85.0)
	for ti in 12:
		var rot := float(ti) * (PI * 0.5 / 11.0)
		var col := Color(0.62, 0.78, 0.88, 1.0) if ti % 2 == 0 else Color(0.86, 0.78, 0.58, 1.0)
		lmb.add_box(ct + Vector3(0.0, 8.0 + float(ti) * 14.0, 0.0), Vector3(24.0, 14.2, 24.0), col, rot)
	lmb.add_box(ct + Vector3(0.0, 178.0, 0.0), Vector3(26.0, 4.0, 26.0), bk_gold, PI * 0.5)

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "DubaiLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Dense Shimmering Glass-and-Gold Dubai Skyscraper Corridor ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 202604
	var blocks: Array = []
	var palettes := [
		Color(0.54, 0.62, 0.70), Color(0.70, 0.64, 0.52),
		Color(0.46, 0.58, 0.66), Color(0.78, 0.68, 0.46), Color(0.60, 0.64, 0.68),
	]
	for i in 340:
		var bx := rng.randf_range(-680.0, 680.0)
		var bz := rng.randf_range(-590.0, 124.0)
		if Vector2(bx, bz - (-120.0)).length() < 86.0:
			continue
		if Vector2(bx - (-245.0), bz - (-45.0)).length() < 78.0:
			continue
		if Vector2(bx - 175.0, bz - (-35.0)).length() < 68.0:
			continue
		if Vector2(bx - (-185.0), bz - 85.0).length() < 54.0:
			continue
		if absf(bx - (-95.0)) < 17.0 or absf(bx - 95.0) < 17.0 or absf(bz - (-12.0)) < 17.0 or absf(bz - (-225.0)) < 16.0:
			continue
		var is_corridor := (absf(bx) < 320.0 and bz > -280.0 and bz < 110.0)
		var h := rng.randf_range(68.0, 195.0) if is_corridor else rng.randf_range(28.0, 108.0)
		var w := rng.randf_range(16.0, 32.0)
		var d := rng.randf_range(16.0, 32.0)
		blocks.append({
			"pos": Vector3(bx, 1.5, bz), "size": Vector3(w, h, d),
			"rot_y": 0.0, "color": palettes[rng.randi() % palettes.size()]
		})

	var city_mmi := WorldBuilder.make_city_multimesh(blocks, theme)
	root.add_child(city_mmi)

	# --- 5 Burnable Landmarks & Articulated Fleeing Pedestrians ---
	var landmarks := [
		{ "name": "Burj Khalifa", "pos": Vector3(0.0, 165.0, -120.0), "radius": 105.0, "height": 350.0, "mat": world_mat },
		{ "name": "Burj Al Arab", "pos": Vector3(220.0, 95.0, 230.0), "radius": 88.0, "height": 195.0, "mat": world_mat },
		{ "name": "Dubai Frame", "pos": Vector3(-245.0, 78.0, -45.0), "radius": 86.0, "height": 150.0, "mat": world_mat },
		{ "name": "Museum of the Future", "pos": Vector3(175.0, 48.0, -35.0), "radius": 78.0, "height": 85.0, "mat": world_mat },
		{ "name": "Cayan Marina Tower", "pos": Vector3(-185.0, 92.0, 85.0), "radius": 82.0, "height": 182.0, "mat": world_mat },
	]
	var people_zones := [
		{ "pos": Vector3(0.0, 1.0, -25.0), "spread": Vector2(130.0, 65.0) },
		{ "pos": Vector3(-210.0, 1.0, 140.0), "spread": Vector2(160.0, 40.0) },
		{ "pos": Vector3(180.0, 1.0, 138.0), "spread": Vector2(120.0, 36.0) },
		{ "pos": Vector3(-245.0, 1.0, 20.0), "spread": Vector2(95.0, 75.0) },
	]
	var burner := CityBurner.new()
	burner.name = "CityBurner"
	root.add_child(burner)
	burner.setup(city_mmi, blocks, landmarks, people_zones, 4404)

	var ground_mats: Array = []
	for ch in root.get_children():
		if ch is MeshInstance3D and ch.material_override is ShaderMaterial:
			var sm := ch.material_override as ShaderMaterial
			if sm.shader and sm.shader.resource_path.ends_with("urban_ground.gdshader"):
				ground_mats.append(sm)

	return {
		"id": "dubai",
		"name": "UAE - Dubai",
		"subtitle": "Seal of Gold and Sand",
		"root": root,
		"burner": burner,
		"sky_mat": sky_node.material_override,
		"water_mat": water_node.material_override,
		"ground_mats": ground_mats,
		"spawn_pos": Vector3(36.0, 108.0, 315.0),
		"spawn_yaw": 0.10,
		"spawn_pitch": -0.07,
		"boats": boats,
		"anim_nodes": [],
		"sun_dir": theme["sun_dir"],
	}
