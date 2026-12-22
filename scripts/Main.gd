extends Node3D

var _audio: AudioController
var _prewarmer: ShaderPrewarmer
var _dragon: DragonController
var _menu: MainMenuUI
var _hud: GameHUD

var _current_zone: Dictionary = {}
var _bursts: Array = []
var _score := 0
var _shot_mode := ""
var _shot_frames := 0

func _ready() -> void:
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
	elif mode in ["london", "london_v2", "london_v3"]:
		_load_zone("london", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "london_low_v2":
		_load_zone("london", true)
		_dragon.reset_pose(Vector3(-235.0, 28.0, -32.0), -1.46, -0.05)
		_menu.set_open(false)
		_hud.visible = true
	elif mode in ["newyork", "newyork_v2", "newyork_v3"]:
		_load_zone("newyork", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode in ["tokyo", "tokyo_v2", "tokyo_v3"]:
		_load_zone("tokyo", true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode == "fire":
		_load_zone("london", true)
		_dragon.set_demo_fire(true)
		_menu.set_open(false)
		_hud.visible = true
	elif mode in ["mobile", "mobile_v2", "mobile_v3"]:
		_load_zone("london", true)
		_menu.set_open(false)
		_hud.visible = true
		_hud._touch_enabled = true
		_hud._update_touch_visibility()
	_shot_frames = 10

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
	if _current_zone.has("root") and is_instance_valid(_current_zone["root"]):
		(_current_zone["root"] as Node).queue_free()
	_bursts.clear()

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

func _spawn_burst(pos: Vector3, col: Color) -> void:
	if not _current_zone.has("root") or not is_instance_valid(_current_zone["root"]):
		return
	var b := WorldBuilder.make_collect_burst(pos, col)
	(_current_zone["root"] as Node).add_child(b)
	_bursts.append({ "node": b, "t": 0.0 })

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
	if _current_zone.has("anim_nodes"):
		for an in _current_zone["anim_nodes"]:
			var n: Node3D = an["node"]
			if is_instance_valid(n):
				n.rotate(an["axis"], an["speed"] * delta)

	if _current_zone.has("boats"):
		for b in _current_zone["boats"]:
			var bn: Node3D = b["node"]
			if not is_instance_valid(bn):
				continue
			var step: float = float(b["dir"]) * float(b["speed"]) * delta
			if b["axis"] == "x":
				bn.position.x += step
				if bn.position.x > float(b["max"]):
					bn.position.x = float(b["min"])
				elif bn.position.x < float(b["min"]):
					bn.position.x = float(b["max"])
			else:
				bn.position.z += step
				if bn.position.z > float(b["max"]):
					bn.position.z = float(b["min"])
				elif bn.position.z < float(b["min"]):
					bn.position.z = float(b["max"])

	# Animate 3D orb/ring collection bursts
	for bi in range(_bursts.size() - 1, -1, -1):
		var bd: Dictionary = _bursts[bi]
		var bnode: MeshInstance3D = bd["node"]
		bd["t"] = float(bd["t"]) + delta * 2.4
		var t: float = bd["t"]
		if t >= 1.0 or not is_instance_valid(bnode):
			if is_instance_valid(bnode):
				bnode.queue_free()
			_bursts.remove_at(bi)
		else:
			var sc := 1.0 + t * 5.5
			bnode.scale = Vector3(sc, sc, sc)
			bnode.rotation.x += delta * 4.0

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

	if _current_zone.has("orbs"):
		for orb in _current_zone["orbs"]:
			if not orb["collected"] and dpos.distance_to(orb["pos"]) < 17.5:
				orb["collected"] = true
				_score += 150
				var onode: Node3D = orb["node"]
				if is_instance_valid(onode):
					onode.visible = false
				_spawn_burst(orb["pos"], Color(1.0, 0.88, 0.36))
				_audio.play_ring_chime(1.22)
				_hud.show_banner("+150  Dragon Orb!")
				hud_dirty = true

	for lm in _current_zone["landmarks"]:
		if not lm["discovered"] and dpos.distance_to(lm["pos"]) < lm["radius"]:
			lm["discovered"] = true
			_score += 500
			_audio.play_landmark_chime()
			_hud.show_banner("%s Discovered!  +500" % lm["name"])
			hud_dirty = true

	for rg in _current_zone["rings"]:
		if not rg["cleared"] and dpos.distance_to(rg["pos"]) < rg["radius"]:
			rg["cleared"] = true
			_score += 250
			var mi: MeshInstance3D = rg["node"]
			if is_instance_valid(mi) and mi.material_override is ShaderMaterial:
				(mi.material_override as ShaderMaterial).set_shader_parameter("cleared", 1.0)
			_spawn_burst(rg["pos"], Color(0.36, 1.0, 0.68))
			_dragon.speed = minf(_dragon.speed + 26.0, _dragon.max_speed + 20.0)
			_audio.play_ring_chime(1.08)
			_hud.show_banner("Sky Ring Cleared!  +250")
			hud_dirty = true

	for th in _current_zone["thermals"]:
		var tp: Vector3 = th["pos"]
		var horiz := Vector2(dpos.x - tp.x, dpos.z - tp.z).length()
		if horiz < th["radius"] and dpos.y < th["height"]:
			_dragon.vertical_vel = maxf(_dragon.vertical_vel, 34.0)

	if _dragon.is_breathing_fire:
		var origin := _dragon.get_fire_ray_origin()
		var dir := _dragon.get_fire_ray_dir()
		for lt in _current_zone["lanterns"]:
			if lt["ignited"]:
				continue
			var to_lt: Vector3 = lt["pos"] - origin
			var dist := to_lt.length()
			if dist < 72.0 and to_lt.normalized().dot(dir) > 0.85:
				lt["ignited"] = true
				_score += 300
				var mi: MeshInstance3D = lt["node"]
				if is_instance_valid(mi):
					mi.scale = Vector3(1.65, 1.65, 1.65)
				_spawn_burst(lt["pos"], Color(1.0, 0.52, 0.14))
				_audio.play_ring_chime(1.32)
				_hud.show_banner("Lantern Ignited!  +300")
				hud_dirty = true

	if hud_dirty:
		_refresh_hud()

func _refresh_hud() -> void:
	if _current_zone.is_empty():
		return
	var orbs_done := 0
	var orbs_total := 0
	if _current_zone.has("orbs"):
		orbs_total = _current_zone["orbs"].size()
		for o in _current_zone["orbs"]:
			if o["collected"]:
				orbs_done += 1
	var lm_done := 0
	for lm in _current_zone["landmarks"]:
		if lm["discovered"]:
			lm_done += 1
	var r_done := 0
	for rg in _current_zone["rings"]:
		if rg["cleared"]:
			r_done += 1
	_hud.set_zone_info(_current_zone["name"], orbs_done, orbs_total, lm_done, _current_zone["landmarks"].size(), r_done, _current_zone["rings"].size(), _score)
