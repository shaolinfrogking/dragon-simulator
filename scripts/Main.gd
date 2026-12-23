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
	_hud.zones_button_pressed.connect(_open_menu)
	_hud.reset_button_pressed.connect(func(): _load_zone(_current_zone_id, true))
	_hud.next_city_pressed.connect(_on_next_city)
	_hud.music_toggle_pressed.connect(func():
		var on := _audio.toggle_music()
		_hud.set_music_state(on)
	)
	add_child(_hud)

	_menu = MainMenuUI.new()
	_menu.zone_selected.connect(_on_zone_selected)
	add_child(_menu)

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
	if mode == "menu":
		_load_zone("london", false)
		_menu.set_open(true)
		_hud.visible = false
	elif mode == "london_v4":
		_load_zone("london", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "london_burning_v4":
		_load_zone("london", true)
		_dragon.reset_pose(Vector3(-210.0, 96.0, -25.0), -1.48, -0.14)
		_dragon.set_demo_fire(true)
		var burner: CityBurner = _current_zone["burner"]
		burner.ignite_demo_inferno(Vector3(-40.0, 40.0, -25.0), 340.0)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "newyork_v4":
		_load_zone("newyork", true)
		var burner: CityBurner = _current_zone["burner"]
		burner.ignite_demo_inferno(Vector3(10.0, 50.0, -60.0), 300.0)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "tokyo_v4":
		_load_zone("tokyo", true)
		var burner: CityBurner = _current_zone["burner"]
		burner.ignite_demo_inferno(Vector3(-20.0, 45.0, -30.0), 300.0)
		_dragon.trigger_roar()
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "mobile_v4":
		_load_zone("london", true)
		_dragon.reset_pose(Vector3(-215.0, 94.0, -22.0), -1.46, -0.12)
		_dragon.set_demo_fire(true)
		var burner: CityBurner = _current_zone["burner"]
		burner.ignite_demo_inferno(Vector3(-35.0, 40.0, -25.0), 320.0)
		_menu.set_open(false)
		_hud.visible = true
		_hud._touch_enabled = true
		_hud._update_touch_visibility()
	else:
		_load_zone("london", true)
		_menu.set_open(false)
		_hud.visible = true
	_shot_frames = 12

func _on_zone_selected(zone_id: String) -> void:
	_audio.ensure_audio_started()
	_load_zone(zone_id, true)
	_menu.set_open(false)
	_hud.visible = true
	if not _dragon.touch_mode and not _hud._touch_enabled:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _open_menu() -> void:
	_dragon.active = false
	_hud.visible = false
	_menu.set_open(true)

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
	_hud.set_zone_stats(_current_zone["name"], 0, 0)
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
				_menu.set_open(false)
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
		_hud.set_zone_stats(_current_zone["name"], st["burning"], pct)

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
			var mins := int(_zone_elapsed) / 60
			var secs := int(_zone_elapsed) % 60
			var vtitle := "LONDON WIPED OUT" if _current_zone_id == "london" else ("NEW YORK IN ASHES" if _current_zone_id == "newyork" else "TOKYO DESTROYED")
			_hud.show_victory(vtitle, "Time %02d:%02d  •  %d Structures Destroyed" % [mins, secs, st["total"]])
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

func _on_next_city() -> void:
	var nxt := "newyork" if _current_zone_id == "london" else ("tokyo" if _current_zone_id == "newyork" else "london")
	_load_zone(nxt, true)
