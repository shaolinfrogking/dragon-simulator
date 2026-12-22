extends Node3D

var _audio: AudioController
var _prewarmer: ShaderPrewarmer
var _dragon: DragonController
var _menu: MainMenuUI
var _hud: GameHUD

var _current_zone: Dictionary = {}
var _score := 0
var _shot_mode := ""
var _shot_frames := 0

func _ready() -> void:
	# Apply Shadow of the Fen viewport optimisations (no MSAA/TAA, crisp Compatibility rendering)
	var vp := get_viewport()
	if vp:
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.use_taa = false

	_audio = AudioController.new()
	add_child(_audio)

	_dragon = DragonController.new()
	_dragon.audio = _audio
	add_child(_dragon)

	_prewarmer = ShaderPrewarmer.new()
	add_child(_prewarmer)
	_prewarmer.start_prewarm(_dragon.camera)

	_hud = GameHUD.new()
	_hud.dragon = _dragon
	_hud.visible = false
	_hud.zones_button_pressed.connect(_open_menu)
	add_child(_hud)

	_menu = MainMenuUI.new()
	_menu.zone_selected.connect(_on_zone_selected)
	add_child(_menu)

	# Check CLI args for automated screenshot verification
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--shot="):
			_shot_mode = s.trim_prefix("--shot=").to_lower()

	if _shot_mode != "":
		_setup_screenshot_mode(_shot_mode)
	else:
		# Load London as live scenic backdrop behind Main Menu
		_load_zone("london", false)
		_menu.set_open(true)

func _setup_screenshot_mode(mode: String) -> void:
	if mode == "menu":
		_load_zone("london", false)
		_menu.set_open(true)
		_hud.visible = false
	elif mode == "london":
		_load_zone("london", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "newyork":
		_load_zone("newyork", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "tokyo":
		_load_zone("tokyo", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "fire":
		_load_zone("london", true)
		_dragon.set_demo_fire(true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "mobile":
		_load_zone("newyork", true)
		_menu.set_open(false)
		_hud.visible = true
		_hud._touch_enabled = true
		_hud._update_touch_visibility()
	_shot_frames = 8

func _on_zone_selected(zone_id: String) -> void:
	_load_zone(zone_id, true)
	_menu.set_open(false)
	_hud.visible = true
	if not _dragon.touch_mode and not DisplayServer.is_touchscreen_available():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _open_menu() -> void:
	_dragon.active = false
	_hud.visible = false
	_menu.set_open(true)

func _load_zone(zone_id: String, start_flying: bool) -> void:
	if _current_zone.has("root") and is_instance_valid(_current_zone["root"]):
		(_current_zone["root"] as Node).queue_free()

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
	_refresh_hud()
	if start_flying:
		_hud.show_banner("%s — %s" % [_current_zone["name"], _current_zone["subtitle"]])

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE or kc == KEY_M or kc == KEY_TAB:
			if _menu.visible and not _current_zone.is_empty():
				_menu.set_open(false)
				_hud.visible = true
				_dragon.active = true
			else:
				_open_menu()
		elif kc == KEY_1:
			_on_zone_selected("london")
		elif kc == KEY_2:
			_on_zone_selected("newyork")
		elif kc == KEY_3:
			_on_zone_selected("tokyo")

func _process(delta: float) -> void:
	# Animate zone props (e.g. rotating London Eye wheel)
	if _current_zone.has("anim_nodes"):
		for an in _current_zone["anim_nodes"]:
			var n: Node3D = an["node"]
			if is_instance_valid(n):
				n.rotate(an["axis"], an["speed"] * delta)

	# Handle screenshot capture mode
	if _shot_mode != "":
		_shot_frames -= 1
		if _shot_frames <= 0:
			var img := get_viewport().get_texture().get_image()
			var out_path := "res://screenshots/%s.png" % _shot_mode
			var abs_path := ProjectSettings.globalize_path(out_path)
			img.save_png(abs_path)
			print("SAVED SCREENSHOT: ", abs_path)
			get_tree().quit()
		return

	if not _dragon.active or _current_zone.is_empty():
		return

	var dpos := _dragon.global_position
	var hud_dirty := false

	# 1. Landmark Discovery
	for lm in _current_zone["landmarks"]:
		if not lm["discovered"] and dpos.distance_to(lm["pos"]) < lm["radius"]:
			lm["discovered"] = true
			_score += 500
			_audio.play_landmark_chime()
			_hud.show_banner("DISCOVERED  %s  +500" % lm["name"])
			hud_dirty = true

	# 2. Sky Rings
	for rg in _current_zone["rings"]:
		if not rg["cleared"] and dpos.distance_to(rg["pos"]) < rg["radius"]:
			rg["cleared"] = true
			_score += 250
			var mi: MeshInstance3D = rg["node"]
			if is_instance_valid(mi) and mi.material_override is ShaderMaterial:
				(mi.material_override as ShaderMaterial).set_shader_parameter("cleared", 1.0)
			_dragon.speed = minf(_dragon.speed + 24.0, _dragon.max_speed + 18.0)
			_audio.play_ring_chime(1.08)
			_hud.show_banner("SKY RING CLEARED  +250")
			hud_dirty = true

	# 3. Thermal Updrafts
	for th in _current_zone["thermals"]:
		var tp: Vector3 = th["pos"]
		var horiz := Vector2(dpos.x - tp.x, dpos.z - tp.z).length()
		if horiz < th["radius"] and dpos.y < th["height"]:
			_dragon.vertical_vel = maxf(_dragon.vertical_vel, 32.0)

	# 4. Fire Breath Targets (Sky Lanterns / Storm Braziers)
	if _dragon.is_breathing_fire:
		var origin := _dragon.get_fire_ray_origin()
		var dir := _dragon.get_fire_ray_dir()
		for lt in _current_zone["lanterns"]:
			if lt["ignited"]:
				continue
			var to_lt: Vector3 = lt["pos"] - origin
			var dist := to_lt.length()
			if dist < 68.0 and to_lt.normalized().dot(dir) > 0.86:
				lt["ignited"] = true
				_score += 300
				var mi: MeshInstance3D = lt["node"]
				if is_instance_valid(mi):
					mi.scale = Vector3(1.65, 1.65, 1.65)
				_audio.play_ring_chime(1.32)
				_hud.show_banner("LANTERN IGNITED  +300")
				hud_dirty = true

	if hud_dirty:
		_refresh_hud()

func _refresh_hud() -> void:
	if _current_zone.is_empty():
		return
	var lm_done := 0
	for lm in _current_zone["landmarks"]:
		if lm["discovered"]:
			lm_done += 1
	var r_done := 0
	for rg in _current_zone["rings"]:
		if rg["cleared"]:
			r_done += 1
	_hud.set_zone_info(_current_zone["name"], lm_done, _current_zone["landmarks"].size(), r_done, _current_zone["rings"].size(), _score)
