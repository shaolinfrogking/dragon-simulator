extends Node3D

var _audio: AudioController
var _prewarmer: ShaderPrewarmer
var _dragon: DragonController
var _menu: MainMenuUI
var _hud: GameHUD
var _world_env: WorldEnvironment

var _current_zone: Dictionary = {}
var _current_zone_id := "london"
var _flashes: Array = []
var _milestone_mask := 0
var _zone_elapsed := 0.0
var _victory_shown := false
var _scoreboard: ScoreboardManager
var _shot_mode := ""
var _shot_frames := 0

func _ready() -> void:
	var vp := get_viewport()
	if vp:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.use_taa = false

	_world_env = WorldBuilder.make_world_environment()
	add_child(_world_env)

	_audio = AudioController.new()
	add_child(_audio)

	_dragon = DragonController.new()
	_dragon.audio = _audio
	_dragon.roar_triggered.connect(_on_dragon_roar)
	add_child(_dragon)

	_prewarmer = ShaderPrewarmer.new()
	add_child(_prewarmer)
	_prewarmer.start_prewarm(_dragon.camera)

	_hud = GameHUD.new()
	_hud.dragon = _dragon
	_hud.visible = false
	_hud.menu_pressed.connect(_open_menu)
	_hud.reset_pressed.connect(func(): _load_zone(_current_zone_id, true))
	_hud.next_city_pressed.connect(_on_next_city)
	_hud.scoreboard_pressed.connect(_on_scoreboard_requested)
	_hud.landscape_pressed.connect(_on_landscape_requested)
	_hud.music_toggled.connect(func(enabled: bool):
		_audio.toggle_music()
	)
	add_child(_hud)

	_scoreboard = ScoreboardManager.new()

	_menu = MainMenuUI.new()
	_menu.zone_selected.connect(_on_zone_selected)
	_menu.scoreboard_requested.connect(_on_scoreboard_requested)
	_menu.landscape_requested.connect(_on_landscape_requested)
	add_child(_menu)
	_menu.refresh_pbs(_scoreboard)

	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--shot="):
			_shot_mode = s.trim_prefix("--shot=").to_lower()

	if _shot_mode != "":
		_setup_screenshot_mode(_shot_mode)
	else:
		_load_zone("london", false)
		_menu.set_open(true)

func _setup_screenshot_mode(mode: String) -> void:
	_menu.visible = false
	_hud.visible = true
	_shot_frames = 14
	match mode:
		"london_v6", "london_v5":
			_load_zone("london", true)
			_zone_elapsed = 42.7
		"london_burning_v6", "london_burning_v5":
			_load_zone("london", true)
			_zone_elapsed = 58.3
			_dragon.set_demo_fire(true)
			var _b: CityBurner = _current_zone.get("burner")
			if _b:
				_b.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 145.0, 220.0)
			_shot_frames = 22
		"tokyo_v6":
			_load_zone("tokyo", true)
			_zone_elapsed = 68.4
			var _bt: CityBurner = _current_zone.get("burner")
			if _bt:
				_bt.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 145.0, 240.0)
			_dragon.trigger_roar()
			_shot_frames = 20
		"people_detail_v6":
			_load_zone("london", true)
			_zone_elapsed = 21.5
			_dragon.position = Vector3(-40.0, 13.0, -64.0)
			_dragon.yaw = -1.55
			_dragon.pitch = -0.22
			_dragon.speed = 22.0
			var _bp: CityBurner = _current_zone.get("burner")
			if _bp:
				_bp.ignite_demo_inferno(Vector3(65.0, 2.0, -90.0), 110.0)
				_bp._panic_people_near(Vector3(30.0, 2.0, -64.0), 180.0)
			_shot_frames = 18
		"mobile_portrait_v6":
			_load_zone("london", true)
			_zone_elapsed = 31.8
			_hud.set_touch_mode(true)
			_dragon.set_demo_fire(true)
			var _bm: CityBurner = _current_zone.get("burner")
			if _bm:
				_bm.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 145.0, 220.0)
			_shot_frames = 22
		"people_detail_v5":
			# Low dramatic swoop right over Westminster Bridge & Embankment so articulated fleeing pedestrians are crisp & clear!
			_load_zone("london", true)
			_zone_elapsed = 19.4
			_dragon.position = Vector3(-65.0, 13.0, -68.0)
			_dragon.yaw = 1.55
			_dragon.pitch = -0.24
			_dragon.speed = 22.0
			var _b: CityBurner = _current_zone.get("burner")
			if _b:
				_b.ignite_demo_inferno(Vector3(-155.0, 2.0, -82.0), 120.0)
				_b._panic_people_near(Vector3(-145.0, 2.0, -68.0), 180.0)
			_shot_frames = 18
		"mobile_portrait_v5":
			_load_zone("london", true)
			_zone_elapsed = 31.8
			_hud.set_touch_mode(true)
			_dragon.set_demo_fire(true)
			var _b: CityBurner = _current_zone.get("burner")
			if _b:
				_b.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 145.0, 220.0)
			_shot_frames = 22
		"mobile_landscape_v5":
			_load_zone("tokyo", true)
			_zone_elapsed = 74.2
			_hud.set_touch_mode(true)
			var _b: CityBurner = _current_zone.get("burner")
			if _b:
				_b.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 145.0, 240.0)
			_dragon.trigger_roar()
			_shot_frames = 20
		"scoreboard_v5":
			_load_zone("london", true)
			_zone_elapsed = 84.6
			_hud.show_scoreboard(_scoreboard)
			_shot_frames = 14
		_:
			_load_zone("london", true)

func _load_zone(zone_id: String, start_flying: bool) -> void:
	_current_zone_id = zone_id
	if _current_zone.has("root") and is_instance_valid(_current_zone["root"]):
		(_current_zone["root"] as Node).queue_free()
	_flashes.clear()
	_milestone_mask = 0
	_zone_elapsed = 0.0
	_victory_shown = false
	if _hud: _hud.hide_victory()

	match zone_id:
		"newyork":
			_current_zone = ZoneNewYork.build()
		"tokyo":
			_current_zone = ZoneTokyo.build()
		_:
			_current_zone = ZoneLondon.build()

	add_child(_current_zone["root"])
	_dragon.set_sun_dir(_current_zone.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	_dragon.reset_pose(_current_zone["spawn_pos"], _current_zone["spawn_yaw"], _current_zone["spawn_pitch"])
	_dragon.active = start_flying
	_hud.set_zone_stats(_current_zone["name"], 0, 0, 0.0)
	if start_flying:
		_hud.show_banner("%s — Burn the City!" % _current_zone["name"])

func _on_dragon_roar(origin: Vector3) -> void:
	if not _current_zone.has("burner"):
		return
	var burner: CityBurner = _current_zone["burner"]
	var hits := burner.apply_roar_blast(origin, 235.0)
	if hits > 0:
		_hud.show_banner("DRAGON ROAR! %d STRUCTURES IGNITED" % hits, 2.2)

func _spawn_explosion(pos: Vector3) -> void:
	if not _current_zone.has("root") or not is_instance_valid(_current_zone["root"]):
		return
	var fl := WorldBuilder.make_explosion_flash(pos)
	(_current_zone["root"] as Node3D).add_child(fl)
	_flashes.append({ "node": fl, "age": 0.0 })

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE or kc == KEY_M:
			if _menu.visible:
				_menu.visible = false
				_hud.visible = true
				_dragon.active = true
			else:
				_open_menu()
		elif kc == KEY_1 and not _menu.visible:
			_load_zone("london", true)
		elif kc == KEY_2 and not _menu.visible:
			_load_zone("newyork", true)
		elif kc == KEY_3 and not _menu.visible:
			_load_zone("tokyo", true)

func _process(delta: float) -> void:
	if _current_zone.is_empty():
		return

	# Rotate animated landmarks (e.g. London Eye)
	for anim in _current_zone.get("anim_nodes", []):
		var n: Node3D = anim["node"]
		if is_instance_valid(n):
			n.rotate_z(anim["speed"] * delta)

	# Move river cruisers & harbour ferries
	for bt in _current_zone.get("boats", []):
		var bn: Node3D = bt["node"]
		if is_instance_valid(bn):
			var spd: float = bt.get("speed", 6.0)
			if bt.has("axis") and bt["axis"] == "x":
				bn.position.x += spd * delta
				if bn.position.x > bt["max"]: bn.position.x = bt["min"]
				elif bn.position.x < bt["min"]: bn.position.x = bt["max"]
			elif bt.has("min") and bt.has("max"):
				bn.position.z += spd * delta
				if bn.position.z > bt["max"]: bn.position.z = bt["min"]
				elif bn.position.z < bt["min"]: bn.position.z = bt["max"]

	# Animate collapse explosion flashes
	var keep_fl: Array = []
	for fl in _flashes:
		fl["age"] += delta
		var nd: MeshInstance3D = fl["node"]
		if fl["age"] < 0.75 and is_instance_valid(nd):
			var p: float = fl["age"] / 0.75
			var s := lerpf(1.0, 5.2, p)
			nd.scale = Vector3(s, s, s)
			if nd.material_override is ShaderMaterial:
				(nd.material_override as ShaderMaterial).set_shader_parameter("alpha_strength", (1.0 - p) * 0.95)
			keep_fl.append(fl)
		elif is_instance_valid(nd):
			nd.queue_free()
	_flashes = keep_fl

	# Core City Burning & Reactive People Update
	if _current_zone.has("burner"):
		var burner: CityBurner = _current_zone["burner"]
		if _dragon.active and _dragon.is_firing:
			burner.apply_fire_cone(_dragon.get_fire_origin(), _dragon.get_forward(), delta)

		var st := burner.step(delta, _dragon.global_position, _dragon.position.y, _dragon.is_firing, _dragon.roar_cooldown > 1.2)
		var pct: int = st["destroyed_pct"]
		_hud.set_zone_stats(_current_zone["name"], st["burning"], pct, _zone_elapsed)

		var inf: float = st["inferno_level"]
		_audio.update_inferno(inf, delta)
		var panic_lvl := clampf(inf * 1.15 + (0.45 if _dragon.position.y < 95.0 else 0.0), 0.0, 1.0)
		_audio.update_crowd_panic(panic_lvl, delta)
		if _dragon.active and not _victory_shown:
			_zone_elapsed += delta

		# Feed dynamic fiery inferno glow into sky dome, water & wet asphalt!
		if _current_zone.has("sky_mat") and _current_zone["sky_mat"] is ShaderMaterial:
			(_current_zone["sky_mat"] as ShaderMaterial).set_shader_parameter("inferno_glow", inf)
		if _current_zone.has("water_mat") and _current_zone["water_mat"] is ShaderMaterial:
			(_current_zone["water_mat"] as ShaderMaterial).set_shader_parameter("city_fire_glow", inf)
		for gm in _current_zone.get("ground_mats", []):
			if gm is ShaderMaterial:
				(gm as ShaderMaterial).set_shader_parameter("city_fire_glow", inf)

		if st["newly_destroyed"] > 0:
			_audio.play_explosion()
			_dragon.add_rumble(0.45)
			for cpos in st["collapse_positions"]:
				_spawn_explosion(cpos)

		for callout in st["landmark_callouts"]:
			_hud.show_banner(callout, 3.0)

		# Destruction milestone toasts
		if pct >= 100 and not _victory_shown:
			_victory_shown = true
			_milestone_mask |= 8
			_audio.play_victory_fanfare()
			_audio.play_roar()
			var rec := _scoreboard.record_time(_current_zone_id, _zone_elapsed)
			var time_str := ScoreboardManager.format_time(_zone_elapsed)
			var pb_str := ScoreboardManager.format_time(rec["pb"])
			var vtitle := "LONDON WIPED OUT" if _current_zone_id == "london" else ("NEW YORK IN ASHES" if _current_zone_id == "newyork" else "TOKYO DESTROYED")
			_hud.show_victory(vtitle, time_str, "%s  •  PB %s  •  %d Structures Destroyed" % [rec["medal"], pb_str, st["total"]], rec["is_new_pb"])
		elif pct >= 75 and (_milestone_mask & 4) == 0:
			_milestone_mask |= 4
			_hud.show_banner("75% RUINS — THE CITY FALLS!", 3.5)
		elif pct >= 50 and (_milestone_mask & 2) == 0:
			_milestone_mask |= 2
			_hud.show_banner("50% IN FLAMES!", 3.2)
		elif pct >= 25 and (_milestone_mask & 1) == 0:
			_milestone_mask |= 1
			_hud.show_banner("25% BURNED!", 2.8)

	# Automated v4 screenshot capture
	if _shot_mode != "":
		_shot_frames -= 1
		if _shot_frames == 0:
			_save_screenshot(_shot_mode)

func _save_screenshot(mode: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		var path := "/workspace/dragon-simulator/screenshots/%s.png" % mode
		img.save_png(path)
		print("SAVED SCREENSHOT: ", path)
	get_tree().quit()

func _open_menu() -> void:
	_dragon.active = false
	_hud.visible = false
	_hud.hide_victory()
	_hud.hide_scoreboard()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_menu.refresh_pbs(_scoreboard)
	_menu.visible = true

func _on_zone_selected(zone_id: String) -> void:
	_menu.visible = false
	_hud.visible = true
	_load_zone(zone_id, true)
	if OS.has_feature("web") or DisplayServer.is_touchscreen_available():
		if DisplayServer.is_touchscreen_available():
			_hud.set_touch_mode(true)

func _on_next_city() -> void:
	var nxt := "newyork" if _current_zone_id == "london" else ("tokyo" if _current_zone_id == "newyork" else "london")
	_load_zone(nxt, true)

func _on_scoreboard_requested() -> void:
	_hud.show_scoreboard(_scoreboard)

func _on_landscape_requested() -> void:
	if OS.has_feature("web"):
		var res = JavaScriptBridge.eval("window.dragonToggleForcedLandscape ? window.dragonToggleForcedLandscape() : ''")
		if res is String and res == "forced":
			_hud.show_banner("Landscape Mode ON", 2.0)
		elif res is String and res == "normal":
			_hud.show_banner("Landscape Mode OFF", 1.8)
		else:
			_hud.show_banner("Landscape / Fullscreen toggled", 1.8)
	else:
		_hud.show_banner("Landscape / Fullscreen toggled", 1.8)
