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
		"water_deep": Color(0.03, 0.06, 0.11),
		"water_shallow": Color(0.08, 0.12, 0.20),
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
	root.add_child(WorldBuilder.make_clouds_multimesh(303, 26, 280.0, 480.0, 1600.0, theme))

	var world_mat := WorldBuilder.make_world_material(theme)

	# --- Tokyo Metropolis Ground & Tokyo Bay Shoreline ---
	var gmb := WorldBuilder.MeshBuilder.new()
	var asphalt := Color(0.13, 0.14, 0.17, 1.0)
	var bay_wall := Color(0.36, 0.38, 0.42, 1.0)
	# Mainland Tokyo (z: -1600..+160)
	gmb.add_box(Vector3(0.0, -1.5, -720.0), Vector3(3600.0, 6.0, 1760.0), asphalt)
	gmb.add_box(Vector3(0.0, 1.5, 160.0), Vector3(2400.0, 4.5, 12.0), bay_wall)
	# Odaiba / Bay island & Rainbow Bridge
	gmb.add_box(Vector3(110.0, -1.5, 360.0), Vector3(280.0, 5.0, 140.0), asphalt)
	gmb.add_box(Vector3(60.0, 15.0, 260.0), Vector3(14.0, 2.6, 210.0), Color(0.68, 0.70, 0.74, 1.0))
	# Temple grounds around Senso-ji
	gmb.add_box(Vector3(68.0, 1.7, -18.0), Vector3(120.0, 0.8, 110.0), Color(0.28, 0.27, 0.26, 1.0))

	var ground_mi := MeshInstance3D.new()
	ground_mi.name = "TokyoTerrain"
	ground_mi.mesh = gmb.commit()
	ground_mi.material_override = world_mat
	root.add_child(ground_mi)

	# --- Iconic Tokyo Landmarks (single merged mesh!) ---
	var lmb := WorldBuilder.MeshBuilder.new()

	# 1. Tokyo Tower at (-78, 1, 52) — Red & White Eiffel-style lattice tower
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
	# Main Deck & Top Deck Observation Galleries
	lmb.add_box(tt + Vector3(0.0, 78.0, 0.0), Vector3(24.0, 11.0, 24.0), tt_red)
	lmb.add_box(tt + Vector3(0.0, 78.0, 0.0), Vector3(25.2, 4.0, 25.2), tt_glow)
	lmb.add_box(tt + Vector3(0.0, 146.0, 0.0), Vector3(13.0, 8.0, 13.0), tt_white)
	lmb.add_box(tt + Vector3(0.0, 146.0, 0.0), Vector3(13.8, 3.2, 13.8), tt_glow)
	# Broadcast Antenna Spire
	lmb.add_cylinder(tt + Vector3(0.0, 186.0, 0.0), 1.6, 0.3, 34.0, 6, tt_white)
	lmb.add_sphere(tt + Vector3(0.0, 220.0, 0.0), 2.2, 4, 6, Color(1.0, 0.25, 0.16, 0.0))

	# 2. Tokyo Skytree at (180, 1, -135) — Sleek Ice-Blue/White Needle Spire
	var st := Vector3(180.0, 1.0, -135.0)
	var sky_ice := Color(0.76, 0.84, 0.92, 1.0)
	var sky_cyan := Color(0.45, 0.86, 1.0, 0.12)
	lmb.add_cylinder(st, 22.0, 11.0, 125.0, 8, sky_ice)
	lmb.add_cylinder(st + Vector3(0.0, 125.0, 0.0), 11.0, 7.2, 95.0, 10, sky_ice)
	# Tembo Deck (Lower Observation Ring)
	lmb.add_cylinder(st + Vector3(0.0, 152.0, 0.0), 18.0, 19.5, 16.0, 14, Color(0.62, 0.72, 0.84, 1.0))
	lmb.add_cylinder(st + Vector3(0.0, 156.0, 0.0), 20.0, 20.0, 5.0, 14, sky_cyan)
	# Tembo Galleria (Upper Ring)
	lmb.add_cylinder(st + Vector3(0.0, 206.0, 0.0), 12.5, 13.0, 10.0, 14, Color(0.62, 0.72, 0.84, 1.0))
	lmb.add_cylinder(st + Vector3(0.0, 208.0, 0.0), 13.5, 13.5, 3.6, 14, Color(0.72, 0.56, 1.0, 0.12))
	# Upper Needle Spire
	lmb.add_cylinder(st + Vector3(0.0, 220.0, 0.0), 5.0, 0.6, 78.0, 8, sky_ice)
	lmb.add_sphere(st + Vector3(0.0, 298.0, 0.0), 2.4, 4, 6, sky_cyan)

	# 3. Mount Fuji at (-680, -4, -760) — Majestic Snow-Capped Volcanic Cone!
	var fj := Vector3(-680.0, -4.0, -760.0)
	var fuji_base := Color(0.18, 0.19, 0.28, 1.0)
	var fuji_mid := Color(0.28, 0.28, 0.38, 1.0)
	var fuji_snow := Color(0.94, 0.90, 0.92, 1.0)
	lmb.add_cylinder(fj, 620.0, 390.0, 140.0, 18, fuji_base)
	lmb.add_cylinder(fj + Vector3(0.0, 140.0, 0.0), 390.0, 210.0, 150.0, 18, fuji_mid)
	lmb.add_cylinder(fj + Vector3(0.0, 290.0, 0.0), 210.0, 62.0, 165.0, 18, fuji_snow)
	# Snow tongue ridges cascading down the upper flank
	for si in 10:
		var a := TAU * float(si) / 10.0
		lmb.add_cone(fj + Vector3(cos(a) * 185.0, 235.0, sin(a) * 185.0), 42.0, 95.0, 6, fuji_snow)

	# 4. Senso-ji Five-Tiered Red Pagoda, Vermilion Torii Gate & Sakura Grove at (68, 2, -18)
	var pg := Vector3(68.0, 2.0, -18.0)
	var vermilion := Color(0.76, 0.18, 0.12, 1.0)
	var tile_dark := Color(0.16, 0.17, 0.20, 1.0)
	var bronze := Color(0.78, 0.64, 0.30, 1.0)
	lmb.add_box(pg + Vector3(0.0, 2.5, 0.0), Vector3(26.0, 5.0, 26.0), Color(0.46, 0.45, 0.42, 1.0))
	var py := 5.0
	for tier in 5:
		var body_w := 16.0 - float(tier) * 1.9
		var roof_w := body_w + 10.0
		lmb.add_box(pg + Vector3(0.0, py + 5.0, 0.0), Vector3(body_w, 10.0, body_w), vermilion)
		lmb.add_box(pg + Vector3(0.0, py + 10.2, 0.0), Vector3(roof_w, 2.2, roof_w), tile_dark)
		lmb.add_pyramid(pg + Vector3(0.0, py + 11.2, 0.0), roof_w, roof_w, 4.5, tile_dark)
		py += 11.5
	lmb.add_cylinder(pg + Vector3(0.0, py + 2.0, 0.0), 1.0, 0.35, 16.0, 6, bronze)
	# Grand Vermilion Torii Gate in front of Pagoda
	var tg := pg + Vector3(0.0, 0.0, 42.0)
	lmb.add_cylinder(tg + Vector3(-11.0, 0.0, 0.0), 1.8, 1.5, 22.0, 8, vermilion)
	lmb.add_cylinder(tg + Vector3(11.0, 0.0, 0.0), 1.8, 1.5, 22.0, 8, vermilion)
	lmb.add_box(tg + Vector3(0.0, 21.5, 0.0), Vector3(31.0, 2.8, 3.2), vermilion)
	lmb.add_box(tg + Vector3(0.0, 23.2, 0.0), Vector3(33.0, 1.2, 3.6), tile_dark)
	lmb.add_box(tg + Vector3(0.0, 16.5, 0.0), Vector3(25.0, 1.8, 2.2), vermilion)
	# Sakura Cherry Blossom Trees around the temple
	var srng := RandomNumberGenerator.new()
	srng.seed = 777
	var sakura_positions := [
		Vector3(-34, 0, -24), Vector3(-28, 0, 12), Vector3(-38, 0, 32),
		Vector3(32, 0, -28), Vector3(36, 0, 8), Vector3(28, 0, 34),
		Vector3(-18, 0, -34), Vector3(16, 0, -36), Vector3(-46, 0, -4), Vector3(44, 0, -10)
	]
	for sp in sakura_positions:
		var tp: Vector3 = pg + sp
		lmb.add_cylinder(tp, 1.2, 0.8, 8.0, 6, Color(0.24, 0.16, 0.12, 1.0))
		lmb.add_sphere(tp + Vector3(0.0, 10.5, 0.0), srng.randf_range(6.0, 8.5), 5, 7, Color(0.92, 0.66, 0.76, 0.92))

	var landmarks_mi := MeshInstance3D.new()
	landmarks_mi.name = "TokyoLandmarks"
	landmarks_mi.mesh = lmb.commit()
	landmarks_mi.material_override = world_mat
	root.add_child(landmarks_mi)

	# --- Shibuya / Shinjuku Neon Billboards (1 merged unshaded neon mesh!) ---
	var nmb := WorldBuilder.MeshBuilder.new()
	var neon_cols := [
		Color(1.0, 0.22, 0.56, 1.0),
		Color(0.22, 0.86, 1.0, 1.0),
		Color(1.0, 0.74, 0.22, 1.0),
		Color(0.98, 0.28, 0.24, 1.0),
		Color(0.68, 0.36, 1.0, 1.0),
	]

	# --- Dense Tokyo Skyline MultiMesh (1 draw call!) ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 202603
	var blocks: Array = []
	var palettes := [
		Color(0.22, 0.25, 0.32),
		Color(0.28, 0.31, 0.38),
		Color(0.34, 0.35, 0.40),
		Color(0.18, 0.22, 0.30),
		Color(0.30, 0.28, 0.34),
	]
	for i in 245:
		var bx := rng.randf_range(-520.0, 520.0)
		var bz := rng.randf_range(-460.0, 130.0)
		# Keep Tokyo Tower, Skytree, Senso-ji clear
		if Vector2(bx - (-78.0), bz - 52.0).length() < 62.0:
			continue
		if Vector2(bx - 180.0, bz - (-135.0)).length() < 65.0:
			continue
		if Vector2(bx - 68.0, bz - (-18.0)).length() < 78.0:
			continue
		var is_shinjuku := (bx < -80.0 and bz < -60.0)
		var h := rng.randf_range(62.0, 168.0) if is_shinjuku else rng.randf_range(24.0, 88.0)
		var w := rng.randf_range(16.0, 32.0)
		var d := rng.randf_range(16.0, 32.0)
		blocks.append({
			"pos": Vector3(bx, 1.5, bz),
			"size": Vector3(w, h, d),
			"rot_y": rng.randf_range(-0.05, 0.05),
			"color": palettes[rng.randi() % palettes.size()]
		})
		# Add sleek glowing neon billboard strips on ~35% of downtown towers
		if rng.randf() < 0.38 and h > 42.0:
			var nc: Color = neon_cols[rng.randi() % neon_cols.size()]
			if rng.randf() < 0.5:
				nmb.add_box(Vector3(bx + w * 0.34, h * 0.65, bz + d * 0.52), Vector3(2.8, h * 0.32, 0.8), nc)
			else:
				nmb.add_box(Vector3(bx, h * 0.86, bz + d * 0.52), Vector3(w * 0.78, 3.2, 0.8), nc)

	root.add_child(WorldBuilder.make_city_multimesh(blocks, theme))

	var neon_mat := ShaderMaterial.new()
	neon_mat.shader = load("res://assets/shaders/neon_sign.gdshader")
	neon_mat.set_shader_parameter("fog_color", theme["fog_color"])
	var neon_mi := MeshInstance3D.new()
	neon_mi.name = "TokyoNeonSigns"
	neon_mi.mesh = nmb.commit()
	neon_mi.material_override = neon_mat
	root.add_child(neon_mi)

	# --- Gameplay ---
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
		{ "pos": Vector3(68.0, 74.0, -18.0), "ry": 0.35 },    # Right above Senso-ji Pagoda!
		{ "pos": Vector3(135.0, 145.0, -95.0), "ry": 0.65 },  # Sweeping past Skytree!
		{ "pos": Vector3(-165.0, 130.0, -110.0), "ry": 1.1 }, # Through Shinjuku Neon!
		{ "pos": Vector3(-280.0, 175.0, -280.0), "ry": 0.78 },# Heading toward Mount Fuji!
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
		Vector3(-25.0, 76.0, 72.0),
		Vector3(68.0, 58.0, 28.0),
		Vector3(120.0, 110.0, -55.0),
		Vector3(-120.0, 95.0, -55.0),
		Vector3(-210.0, 128.0, -180.0),
	]
	var lanterns := []
	for lp in lantern_positions:
		var ln := WorldBuilder.make_lantern(lp)
		root.add_child(ln)
		lanterns.append({ "node": ln, "pos": lp, "ignited": false })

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
		"anim_nodes": [],
		"sun_dir": theme["sun_dir"],
	}
