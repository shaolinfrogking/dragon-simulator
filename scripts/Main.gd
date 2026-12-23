extends Node3D

var _audio: AudioController
var _prewarmer: ShaderPrewarmer
var _dragon: DragonController
var _menu: MainMenuUI
var _hud: GameHUD
var _world_env: WorldEnvironment
var _weather: WeatherSystem

var _current_zone: Dictionary = {}
var _current_zone_id := "london"
var _flashes: Array = []
var _milestone_mask := 0
var _zone_elapsed := 0.0
var _victory_shown := false
var _victory_delay := 0.0
var _victory_pending_st: Dictionary = {}
var _score := 0
var _combo := 0
var _max_combo := 0
var _combo_timer := 0.0
var _scoreboard: ScoreboardManager
var _shot_mode := ""
var _shot_frames := 0
var _qa_mode := false

func _ready() -> void:
	var vp := get_viewport()
	if vp:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.use_taa = false

	_world_env = WorldBuilder.make_world_environment()
	add_child(_world_env)

	_weather = WeatherSystem.new()
	add_child(_weather)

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
	_hud.music_toggled.connect(func(_enabled: bool):
		_audio.toggle_music()
	)
	add_child(_hud)

	_scoreboard = ScoreboardManager.new()

	_menu = MainMenuUI.new()
	_menu.zone_selected.connect(_on_zone_selected)
	_menu.password_submitted.connect(_on_password_submitted)
	_menu.scoreboard_requested.connect(_on_scoreboard_requested)
	_menu.landscape_requested.connect(_on_landscape_requested)
	_menu.flame_cycled.connect(_on_flame_cycled)
	add_child(_menu)
	_menu.refresh_pbs(_scoreboard)
	_apply_flame_skin()

	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--shot="):
			_shot_mode = s.trim_prefix("--shot=").to_lower()

	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search.indexOf('qa=1') !== -1")
		_qa_mode = bool(q)

	if _shot_mode != "":
		_setup_screenshot_mode(_shot_mode)
	else:
		_load_zone("london", false)
		_menu.set_open(true)

func _setup_screenshot_mode(mode: String) -> void:
	_menu.set_open(false)
	_hud.visible = true
	_shot_frames = 18
	match mode:
		"menu_v9":
			_load_zone("london", false)
			_hud.visible = false
			_menu.refresh_pbs(_scoreboard)
			_menu.set_open(true)
			_shot_frames = 14
		"dubai_burning_v9":
			_load_zone("dubai", true)
			_zone_elapsed = 54.2
			_score = 19400
			_combo = 7
			_max_combo = 7
			_combo_timer = 4.0
			_dragon.set_demo_fire(true)
			var _bd: CityBurner = _current_zone.get("burner")
			if _bd:
				_bd.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 170.0, 250.0)
			_shot_frames = 22
		"reykjavik_burning_v9":
			_load_zone("reykjavik", true)
			_zone_elapsed = 62.8
			_score = 24800
			_combo = 8
			_max_combo = 8
			_combo_timer = 4.0
			_dragon.set_demo_fire(true)
			var _br: CityBurner = _current_zone.get("burner")
			if _br:
				_br.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 165.0, 240.0)
			_shot_frames = 22
		"victory_dubai_v9":
			_load_zone("dubai", true)
			_zone_elapsed = 96.4
			_score = 38400
			_max_combo = 10
			_show_victory_now({ "total": 340, "landmarks_destroyed": 5, "landmarks_total": 5 }, true)
			_shot_frames = 14
		"victory_reykjavik_v9":
			_load_zone("reykjavik", true)
			_zone_elapsed = 94.2
			_score = 42600
			_max_combo = 12
			_show_victory_now({ "total": 310, "landmarks_destroyed": 5, "landmarks_total": 5 }, true)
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
	_victory_delay = 0.0
	_victory_pending_st = {}
	_score = 0
	_combo = 0
	_max_combo = 0
	_combo_timer = 0.0
	_audio.stop_victory_fanfare()
	_dragon.stop_actions()
	_apply_flame_skin()
	if _hud:
		_hud.hide_victory()
		_hud.set_combo_stats(0, 0)
		_hud.set_target_compass(false, "")

	match zone_id:
		"newyork":
			_current_zone = ZoneNewYork.build()
		"tokyo":
			_current_zone = ZoneTokyo.build()
		"dubai":
			_current_zone = ZoneDubai.build()
		"reykjavik":
			_current_zone = ZoneReykjavik.build()
		_:
			_current_zone_id = "london"
			_current_zone = ZoneLondon.build()

	add_child(_current_zone["root"])
	_dragon.set_sun_dir(_current_zone.get("sun_dir", Vector3(-0.6, 0.35, -0.7)))
	_dragon.reset_pose(_current_zone["spawn_pos"], _current_zone["spawn_yaw"], _current_zone["spawn_pitch"])
	if _weather:
		_weather.setup(String(_current_zone.get("weather", "none")))
	_dragon.active = start_flying
	_hud.set_zone_stats(_current_zone["name"], 0, 0, 0.0)
	if start_flying:
		_hud.show_banner("%s - Burn the City!" % _current_zone["name"])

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
		if _menu.visible:
			if _menu.is_password_focused():
				return
			if kc == KEY_ESCAPE:
				_menu.set_open(false)
				_hud.visible = true
				_dragon.active = true
			return
		if kc == KEY_ESCAPE or kc == KEY_M:
			_open_menu()
		elif kc == KEY_1:
			_load_zone("london", true)
		elif kc == KEY_2:
			_load_zone("newyork", true)
		elif kc == KEY_3:
			_load_zone("tokyo", true)
		elif kc == KEY_4:
			_load_zone("dubai", true)
		elif kc == KEY_5:
			_load_zone("reykjavik", true)
		elif _qa_mode and kc == KEY_F7:
			if _weather and _dragon and _dragon.camera:
				_weather.trigger_lightning_now(_dragon.camera.global_position, -_dragon.camera.global_transform.basis.z)
		elif _qa_mode and kc == KEY_F8:
			var _qb: CityBurner = _current_zone.get("burner")
			if _qb:
				_qb.ignite_demo_inferno(_dragon.position + _dragon.get_forward() * 155.0, 240.0)
			_dragon.set_demo_fire(true)
		elif _qa_mode and kc == KEY_F9:
			if not _victory_shown:
				_zone_elapsed = maxf(_zone_elapsed, 84.6)
				_score = maxi(_score, 26500)
				_max_combo = maxi(_max_combo, 9)
				_show_victory_now({ "total": 340, "landmarks_destroyed": 5, "landmarks_total": 5 }, false)

func _process(delta: float) -> void:
	if _current_zone.is_empty():
		return

	# Rotate animated landmarks (e.g. London Eye)
	for anim in _current_zone.get("anim_nodes", []):
		var n: Node3D = anim["node"]
		if is_instance_valid(n):
			n.rotate_z(anim["speed"] * delta)

	# Move river cruisers, yachts & harbour ferries
	for bt in _current_zone.get("boats", []):
		var bn: Node3D = bt["node"]
		if is_instance_valid(bn):
			var spd: float = bt.get("speed", 6.0)
			if bt.has("axis") and bt["axis"] == "x":
				bn.position.x += spd * delta * float(bt.get("dir", 1.0))
				if bn.position.x > bt["max"]: bn.position.x = bt["min"]
				elif bn.position.x < bt["min"]: bn.position.x = bt["max"]
			elif bt.has("min") and bt.has("max"):
				bn.position.z += spd * delta * float(bt.get("dir", 1.0))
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

	# Update Compatibility-safe camera-anchored weather particles & thunderstorm lightning
	if _weather and _dragon and _dragon.camera:
		var cam_pos := _dragon.camera.global_position
		var cam_fwd := -_dragon.camera.global_transform.basis.z
		_weather.step(delta, cam_pos, cam_fwd)
		if _weather.mode == "thunderstorm":
			var lflash := _weather.get_flash_intensity()
			var ldir := _weather.get_flash_dir()
			if _current_zone.has("sky_mat") and _current_zone["sky_mat"] is ShaderMaterial:
				var sm := _current_zone["sky_mat"] as ShaderMaterial
				sm.set_shader_parameter("lightning_flash", lflash)
				sm.set_shader_parameter("lightning_dir", ldir)
			for key in ["world_mat", "city_mat", "water_mat", "clouds_mat"]:
				if _current_zone.has(key) and _current_zone[key] is ShaderMaterial:
					(_current_zone[key] as ShaderMaterial).set_shader_parameter("lightning_flash", lflash)
			for gm in _current_zone.get("ground_mats", []):
				if gm is ShaderMaterial:
					(gm as ShaderMaterial).set_shader_parameter("lightning_flash", lflash)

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
		if _dragon.active and not _victory_shown and _victory_delay <= 0.0:
			_zone_elapsed += delta

		# Feed dynamic fiery inferno glow into sky dome, water & wet asphalt!
		if _current_zone.has("sky_mat") and _current_zone["sky_mat"] is ShaderMaterial:
			(_current_zone["sky_mat"] as ShaderMaterial).set_shader_parameter("inferno_glow", inf)
		if _current_zone.has("water_mat") and _current_zone["water_mat"] is ShaderMaterial:
			(_current_zone["water_mat"] as ShaderMaterial).set_shader_parameter("city_fire_glow", inf)
		for gm in _current_zone.get("ground_mats", []):
			if gm is ShaderMaterial:
				(gm as ShaderMaterial).set_shader_parameter("city_fire_glow", inf)

		if _combo_timer > 0.0:
			_combo_timer -= delta
			if _combo_timer <= 0.0:
				_combo = 0

		if st["newly_destroyed"] > 0:
			_combo = mini(12, _combo + int(st["newly_destroyed"]))
			_max_combo = maxi(_max_combo, _combo)
			_combo_timer = 4.5
			_score += int(st["newly_destroyed"]) * 200 * maxi(1, _combo)
			_audio.play_explosion()
			_dragon.add_rumble(0.45)
			for cpos in st["collapse_positions"]:
				_spawn_explosion(cpos)

		if not st["landmark_callouts"].is_empty():
			_combo = mini(12, _combo + 2)
			_max_combo = maxi(_max_combo, _combo)
			_combo_timer = 5.0
			_score += 1000 * st["landmark_callouts"].size() * maxi(1, _combo)

		_hud.set_combo_stats(_combo, _score)

		# Remaining Targets Compass once 75%+ destroyed or <= 12 structures left
		var rem: int = st.get("remaining", 0)
		if not _victory_shown and _dragon.active and rem > 0 and (pct >= 75 or rem <= 12):
			var near := burner.get_nearest_intact_info(_dragon.global_position)
			var to_t: Vector3 = near["pos"] - _dragon.global_position
			to_t.y = 0.0
			var fwd := _dragon.get_forward()
			fwd.y = 0.0
			var arrow := "AHEAD"
			if to_t.length_squared() > 1.0 and fwd.length_squared() > 0.01:
				var ang := fwd.normalized().signed_angle_to(to_t.normalized(), Vector3.UP)
				if ang > 0.35:
					arrow = "<< LEFT"
				elif ang < -0.35:
					arrow = "RIGHT >>"
			_hud.set_target_compass(true, "%s %d LEFT  |  %d m" % [arrow, rem, int(round(near["dist"]))])
		else:
			_hud.set_target_compass(false, "")

		for callout in st["landmark_callouts"]:
			_hud.show_banner(callout, 3.0)

		# Destruction milestone toasts
		if pct >= 100 and not _victory_shown and _victory_delay <= 0.0:
			_milestone_mask |= 8
			_victory_delay = 1.15
			_victory_pending_st = st
			_audio.play_victory_fanfare()
			_audio.play_roar()
			_dragon.add_rumble(0.65)
			_hud.show_banner("CITY CONQUERED - 100% DESTROYED!", 2.2)

		if _victory_delay > 0.0 and not _victory_shown:
			_victory_delay -= delta
			if _victory_delay <= 0.0:
				_show_victory_now(_victory_pending_st)
		elif pct >= 75 and (_milestone_mask & 4) == 0:
			_milestone_mask |= 4
			_hud.show_banner("75% RUINS - THE CITY FALLS!", 3.5)
		elif pct >= 50 and (_milestone_mask & 2) == 0:
			_milestone_mask |= 2
			_hud.show_banner("50% IN FLAMES!", 3.2)
		elif pct >= 25 and (_milestone_mask & 1) == 0:
			_milestone_mask |= 1
			_hud.show_banner("25% BURNED!", 2.8)

	# Automated screenshot capture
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
	_audio.stop_victory_fanfare()
	_dragon.active = false
	_dragon.stop_actions()
	_hud.visible = false
	_hud.hide_victory()
	_hud.hide_scoreboard()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_menu.refresh_pbs(_scoreboard)
	_menu.set_open(true)

func _on_zone_selected(zone_id: String) -> void:
	_menu.set_open(false)
	_hud.visible = true
	_load_zone(zone_id, true)
	if DisplayServer.is_touchscreen_available():
		_hud.set_touch_mode(true)

func _on_password_submitted(raw_code: String) -> void:
	var match_info := ScoreboardManager.resolve_password(raw_code)
	if match_info.is_empty():
		_menu.show_password_error("UNKNOWN CODE")
		return
	var target_zone := String(match_info["zone_id"])
	var stage_num := int(match_info["stage"])
	var flame_id := String(match_info["flame_id"])
	_scoreboard.unlock_stage_via_password(stage_num, flame_id)
	_apply_flame_skin()
	_menu.clear_password_input()
	_menu.set_open(false)
	_hud.visible = true
	_load_zone(target_zone, true)
	var skin := _scoreboard.get_flame_skin_info()
	_hud.show_banner("PASSWORD ACCEPTED - %s (%s)" % [String(match_info["city"]), String(skin["name"])], 3.2)
	if DisplayServer.is_touchscreen_available():
		_hud.set_touch_mode(true)

func _on_next_city() -> void:
	var nxt := ScoreboardManager.get_next_zone(_current_zone_id)
	_load_zone(nxt, true)

func _on_scoreboard_requested() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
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

func _get_victory_title(zone_id: String) -> String:
	match zone_id:
		"london": return "LONDON WIPED OUT"
		"newyork": return "NEW YORK IN ASHES"
		"tokyo": return "TOKYO DESTROYED"
		"dubai": return "DUBAI MELTED TO GLASS"
		"reykjavik": return "REYKJAVIK IN ASHES"
		_: return "CITY CONQUERED"

func _show_victory_now(st: Dictionary, is_demo: bool = false) -> void:
	_victory_shown = true
	_dragon.active = false
	_dragon.stop_actions()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_hud.set_target_compass(false, "")
	var speed_bonus := int(maxf(0.0, 240.0 - _zone_elapsed) * 65.0)
	var final_score := _score + speed_bonus
	var rec: Dictionary
	if is_demo:
		var pw_demo := ScoreboardManager.get_password_for_beating(_current_zone_id)
		rec = {
			"is_new_pb": true,
			"pb": _zone_elapsed,
			"stars": _scoreboard.get_stars_for_time(_current_zone_id, _zone_elapsed),
			"medal": _scoreboard.get_medal(_current_zone_id, _zone_elapsed),
			"conquered_count": 5 if _current_zone_id == "reykjavik" else 4,
			"all_conquered": _current_zone_id == "reykjavik",
			"unlocked_flame": "AURORA FLAME" if _current_zone_id == "dubai" else "",
			"unlocked_password": String(pw_demo.get("code", "")),
			"unlocked_next_city": String(pw_demo.get("next_city", "")),
		}
	else:
		rec = _scoreboard.record_run(_current_zone_id, _zone_elapsed, final_score, _max_combo)
	var time_str := ScoreboardManager.format_time(_zone_elapsed)
	var pb_str := ScoreboardManager.format_time(rec["pb"])
	var vtitle := _get_victory_title(_current_zone_id)
	var is_grand := bool(rec["all_conquered"])
	var banner := "GRAND CONQUEROR - ALL 5 ICONIC CITIES BURNED" if is_grand else ("NEW PERSONAL BEST" if rec["is_new_pb"] else "")
	var unlock_txt := ("UNLOCKED FLAME: " + String(rec["unlocked_flame"]) + "!") if String(rec["unlocked_flame"]) != "" else ""
	var pw_txt := ""
	if is_grand:
		pw_txt = "STAGE PASSWORDS\nIRONFALL (NY) | STEELBAY (TOKYO) | NEONASH (DUBAI) | SUNSPIRE (REYKJAVIK)"
	elif String(rec.get("unlocked_password", "")) != "":
		pw_txt = "PASSWORD UNLOCKED:  %s  (%s)" % [String(rec["unlocked_password"]), String(rec["unlocked_next_city"])]

	var lm_d := int(st.get("landmarks_destroyed", 5))
	var lm_t := int(st.get("landmarks_total", 5))
	var stats_txt := "%s\nScore %d  |  Max Combo x%d\n%d Structures  |  %d/%d Landmarks  |  PB %s" % [
		rec["medal"], final_score, maxi(1, _max_combo), int(st.get("total", 340)), lm_d, lm_t, pb_str
	]
	if is_grand:
		var tot_score := maxi(final_score, _scoreboard.get_total_campaign_score())
		var tot_time := _scoreboard.get_total_campaign_time()
		var conq_cnt := maxi(int(rec.get("conquered_count", 1)), 1)
		stats_txt += "\nCAMPAIGN TOTAL: %d/5 Cities  |  %d PTS  |  %s" % [conq_cnt, tot_score, ScoreboardManager.format_time(tot_time if tot_time > 0.0 else _zone_elapsed)]
	_hud.show_victory(_current_zone_id, vtitle, time_str, stats_txt, int(rec["stars"]), banner, unlock_txt, pw_txt)

func _on_flame_cycled() -> void:
	var skin := _scoreboard.cycle_flame_skin()
	_apply_flame_skin()
	_menu.refresh_pbs(_scoreboard)
	_hud.show_banner("FLAME: " + String(skin["name"]), 1.8)

func _apply_flame_skin() -> void:
	if not _scoreboard or not _dragon:
		return
	var skin := _scoreboard.get_flame_skin_info()
	_dragon.set_flame_skin(skin["core"], skin["mid"], skin["tip"])
