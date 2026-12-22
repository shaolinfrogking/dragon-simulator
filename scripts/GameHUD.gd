class_name GameHUD
extends CanvasLayer

signal zones_button_pressed
signal music_toggle_pressed

class SpeedLinesOverlay:
	extends Control
	var intensity := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		if intensity > 0.02:
			_t += delta * 20.0
			queue_redraw()

	func _draw() -> void:
		if intensity <= 0.02:
			return
		var sz := size
		var c := sz * 0.5
		var max_r := sz.length() * 0.52
		for i in 24:
			var ang := TAU * float(i) / 24.0 + sin(_t * 0.3 + float(i)) * 0.04
			var pulse := 0.5 + 0.5 * sin(_t + float(i) * 1.9)
			var r0 := max_r * lerpf(0.60, 0.78, pulse)
			var r1 := max_r * 1.02
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(c + dir * r0, c + dir * r1, Color(1.0, 0.96, 0.90, intensity * 0.28 * pulse), 2.0)

var dragon: DragonController

var _zone_label: Label
var _stats_label: Label
var _alt_label: Label
var _spd_label: Label
var _fire_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_label: Label
var _banner_timer := 0.0
var _controls_bar: Label
var _controls_visible := true
var _speed_lines: SpeedLinesOverlay
var _music_btn: Button

# Huge, Thumb-Friendly Mobile / Touch Controls
var _touch_root: Control
var _touch_enabled := false
var _touch_toggle_btn: Button
var _stick_base: Panel
var _stick_knob: Panel
var _stick_home_pos := Vector2(40.0, -280.0)
var _stick_touch_id := -1
var _stick_center := Vector2.ZERO
var _stick_radius := 86.0

var _btn_flap: Button
var _btn_fire: Button
var _btn_boost: Button
var _btn_roar: Button

func _ready() -> void:
	layer = 10
	_touch_enabled = _detect_touch_device()
	_build_hud()
	_build_touch_controls()
	_update_touch_visibility()

func _detect_touch_device() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var has_touch = JavaScriptBridge.eval("('ontouchstart' in window) || (navigator.maxTouchPoints > 0)")
		if has_touch:
			return true
	return false

func _make_box(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_speed_lines = SpeedLinesOverlay.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_speed_lines)

	# Top-Left Zone & Progress Card
	var tl := PanelContainer.new()
	tl.position = Vector2(20, 18)
	tl.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.07, 0.11, 0.76), Color(0.86, 0.78, 0.62, 0.50), 12, 1))
	root.add_child(tl)

	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 3)
	tl.add_child(tlv)

	_zone_label = Label.new()
	_zone_label.text = "ENGLAND — LONDON"
	_zone_label.add_theme_font_size_override("font_size", 19)
	_zone_label.add_theme_color_override("font_color", Color(0.98, 0.90, 0.72))
	tlv.add_child(_zone_label)

	_stats_label = Label.new()
	_stats_label.text = "Orbs 0/24  •  Landmarks 0/5  •  Rings 0/6"
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	tlv.add_child(_stats_label)

	# Larger, Easy-to-Tap Top-Right MUSIC + TOUCH + ZONES Buttons
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -360
	tr.offset_right = -20
	tr.offset_top = 18
	tr.offset_bottom = 72
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 10)
	root.add_child(tr)

	_music_btn = Button.new()
	_music_btn.text = "♫"
	_music_btn.custom_minimum_size = Vector2(54, 52)
	_music_btn.focus_mode = Control.FOCUS_NONE
	_music_btn.add_theme_font_size_override("font_size", 22)
	_music_btn.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.14, 0.12, 0.82), Color(0.42, 0.88, 0.62, 0.70), 12, 2))
	_music_btn.pressed.connect(func(): music_toggle_pressed.emit())
	tr.add_child(_music_btn)

	_touch_toggle_btn = Button.new()
	_touch_toggle_btn.text = "TOUCH"
	_touch_toggle_btn.custom_minimum_size = Vector2(128, 52)
	_touch_toggle_btn.focus_mode = Control.FOCUS_NONE
	_touch_toggle_btn.add_theme_font_size_override("font_size", 17)
	_touch_toggle_btn.add_theme_stylebox_override("normal", _make_box(Color(0.08, 0.11, 0.18, 0.82), Color(0.55, 0.78, 0.96, 0.68), 12, 2))
	_touch_toggle_btn.pressed.connect(func():
		_touch_enabled = not _touch_enabled
		_update_touch_visibility()
	)
	tr.add_child(_touch_toggle_btn)

	var zbtn := Button.new()
	zbtn.text = "ZONES"
	zbtn.custom_minimum_size = Vector2(132, 52)
	zbtn.focus_mode = Control.FOCUS_NONE
	zbtn.add_theme_font_size_override("font_size", 17)
	zbtn.add_theme_stylebox_override("normal", _make_box(Color(0.16, 0.11, 0.08, 0.86), Color(0.95, 0.74, 0.36, 0.85), 12, 2))
	zbtn.pressed.connect(func(): zones_button_pressed.emit())
	tr.add_child(zbtn)

	# Smoothly Fading Floating Toast Banner
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -260
	_banner_panel.offset_right = 260
	_banner_panel.offset_top = 82
	_banner_panel.offset_bottom = 136
	_banner_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.09, 0.88), Color(0.98, 0.78, 0.34, 0.92), 14, 2))
	_banner_panel.visible = false
	root.add_child(_banner_panel)

	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override("font_size", 21)
	_banner_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70))
	_banner_panel.add_child(_banner_label)

	# Compact Bottom-Centre Flight Telemetry & Fire Stamina Bar (Zero overlap with big mobile controls!)
	var bc := PanelContainer.new()
	bc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc.offset_left = -180
	bc.offset_right = 180
	bc.offset_top = -94
	bc.offset_bottom = -30
	bc.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.07, 0.11, 0.74), Color(0.76, 0.82, 0.86, 0.38), 10, 1))
	root.add_child(bc)

	var bcv := VBoxContainer.new()
	bcv.add_theme_constant_override("separation", 6)
	bc.add_child(bcv)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	bcv.add_child(row)

	_alt_label = Label.new()
	_alt_label.text = "ALT 96 m"
	_alt_label.add_theme_font_size_override("font_size", 15)
	_alt_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	row.add_child(_alt_label)

	_spd_label = Label.new()
	_spd_label.text = "SPD 140 km/h"
	_spd_label.add_theme_font_size_override("font_size", 15)
	_spd_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	row.add_child(_spd_label)

	var fire_row := HBoxContainer.new()
	fire_row.add_theme_constant_override("separation", 8)
	bcv.add_child(fire_row)

	var flbl := Label.new()
	flbl.text = "FIRE"
	flbl.add_theme_font_size_override("font_size", 12)
	flbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.30))
	fire_row.add_child(flbl)

	_fire_bar = ProgressBar.new()
	_fire_bar.min_value = 0.0
	_fire_bar.max_value = 100.0
	_fire_bar.value = 100.0
	_fire_bar.show_percentage = false
	_fire_bar.custom_minimum_size = Vector2(260, 12)
	_fire_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.98, 0.46, 0.12, 0.95)
	fill_sb.set_corner_radius_all(5)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.14, 0.14, 0.18, 0.85)
	bg_sb.set_corner_radius_all(5)
	_fire_bar.add_theme_stylebox_override("fill", fill_sb)
	_fire_bar.add_theme_stylebox_override("background", bg_sb)
	fire_row.add_child(_fire_bar)

	_controls_bar = Label.new()
	_controls_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_controls_bar.offset_left = -460
	_controls_bar.offset_right = 460
	_controls_bar.offset_top = -24
	_controls_bar.offset_bottom = -2
	_controls_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_bar.text = "Mouse / WASD Steer  •  Space Flap  •  Shift Dive Boost  •  Click / F Fire  •  R Roar  •  1/2/3 Zones  •  H Hide Hints"
	_controls_bar.add_theme_font_size_override("font_size", 12)
	_controls_bar.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88, 0.85))
	root.add_child(_controls_bar)

func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)

	# HUGE 240x240 Left Virtual Thumbstick with Crisp Rim & Directional Arrows!
	_stick_base = Panel.new()
	_stick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_base.offset_left = 40
	_stick_base.offset_top = -280
	_stick_base.offset_right = 280
	_stick_base.offset_bottom = -40
	_stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sbase := StyleBoxFlat.new()
	sbase.bg_color = Color(0.06, 0.10, 0.12, 0.50)
	sbase.border_color = Color(0.96, 0.88, 0.68, 0.82)
	sbase.set_border_width_all(4)
	sbase.set_corner_radius_all(120)
	_stick_base.add_theme_stylebox_override("panel", sbase)
	_touch_root.add_child(_stick_base)

	# Subtle directional arrow guides inside the outer ring
	var arrows := [
		["▲", Vector2(106, 10)],
		["▼", Vector2(106, 200)],
		["◀", Vector2(12, 104)],
		["▶", Vector2(204, 104)],
	]
	for ar in arrows:
		var al := Label.new()
		al.text = ar[0]
		al.position = ar[1]
		al.mouse_filter = Control.MOUSE_FILTER_IGNORE
		al.add_theme_font_size_override("font_size", 22)
		al.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68, 0.55))
		_stick_base.add_child(al)

	# BIG 96x96 Inner Thumb Knob
	_stick_knob = Panel.new()
	_stick_knob.size = Vector2(96, 96)
	_stick_knob.position = Vector2(72, 72)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sknob := StyleBoxFlat.new()
	sknob.bg_color = Color(0.96, 0.82, 0.52, 0.88)
	sknob.border_color = Color(1.0, 0.98, 0.92, 0.95)
	sknob.set_border_width_all(3)
	sknob.set_corner_radius_all(48)
	_stick_knob.add_theme_stylebox_override("panel", sknob)
	_stick_base.add_child(_stick_knob)

	# HUGE Right-Hand Action Buttons (FIRE 136px, FLAP 120px, BOOST 104px, ROAR 96px)
	_btn_fire  = _make_round_touch_btn("FIRE",  Vector2(-168, -172), 136, 22, Color(0.88, 0.30, 0.08, 0.84), Color(1.0, 0.80, 0.36))
	_btn_flap  = _make_round_touch_btn("FLAP",  Vector2(-312, -148), 120, 20, Color(0.12, 0.44, 0.72, 0.82), Color(0.64, 0.92, 1.0))
	_btn_boost = _make_round_touch_btn("BOOST", Vector2(-152, -296), 104, 18, Color(0.14, 0.56, 0.38, 0.82), Color(0.56, 0.98, 0.76))
	_btn_roar  = _make_round_touch_btn("ROAR",  Vector2(-282, -268),  96, 17, Color(0.54, 0.20, 0.48, 0.82), Color(0.98, 0.68, 0.90))

	_btn_flap.button_down.connect(func():
		if dragon:
			dragon.touch_mode = true
			dragon.trigger_flap()
	)
	_btn_roar.button_down.connect(func():
		if dragon:
			dragon.touch_mode = true
			dragon.trigger_roar()
	)
	_btn_fire.button_down.connect(func():
		if dragon:
			dragon.touch_mode = true
			dragon.touch_fire = true
	)
	_btn_fire.button_up.connect(func():
		if dragon:
			dragon.touch_fire = false
	)
	_btn_boost.button_down.connect(func():
		if dragon:
			dragon.touch_mode = true
			dragon.touch_boost = true
	)
	_btn_boost.button_up.connect(func():
		if dragon:
			dragon.touch_boost = false
	)

func _make_round_touch_btn(lbl: String, offset: Vector2, diam: float, font_sz: int, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = lbl
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = offset.x
	b.offset_top = offset.y
	b.offset_right = offset.x + diam
	b.offset_bottom = offset.y + diam
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color.WHITE)
	var rad := int(diam * 0.5)
	b.add_theme_stylebox_override("normal", _make_box(bg, border, rad, 3))
	b.add_theme_stylebox_override("hover", _make_box(bg, Color.WHITE, rad, 3))
	b.add_theme_stylebox_override("pressed", _make_box(border, Color.WHITE, rad, 4))
	_touch_root.add_child(b)
	return b

func _update_touch_visibility() -> void:
	if _touch_root:
		_touch_root.visible = _touch_enabled
	if _controls_bar:
		_controls_bar.visible = _controls_visible and not _touch_enabled
	if _touch_toggle_btn:
		_touch_toggle_btn.text = "TOUCH ON" if _touch_enabled else "TOUCH"
	if dragon:
		dragon.touch_mode = _touch_enabled

func set_music_state(playing: bool) -> void:
	if _music_btn:
		_music_btn.text = "♫" if playing else "✕♫"

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if not _touch_enabled:
			_touch_enabled = true
			_update_touch_visibility()
		var st := event as InputEventScreenTouch
		var vp_size := get_viewport().get_visible_rect().size
		# Full bottom-left quadrant (45% width x 55% height) dynamic touch capture!
		if st.pressed and _stick_touch_id == -1 and st.position.x < vp_size.x * 0.45 and st.position.y > vp_size.y * 0.45:
			_stick_touch_id = st.index
			# Dynamically recenter the thumbstick smoothly where the player's thumb landed
			var cx := clampf(st.position.x, 130.0, vp_size.x * 0.36)
			var cy := clampf(st.position.y, vp_size.y * 0.52, vp_size.y - 130.0)
			_stick_center = Vector2(cx, cy)
			_stick_base.offset_left = cx - 120.0
			_stick_base.offset_right = cx + 120.0
			_stick_base.offset_top = (cy - vp_size.y) - 120.0
			_stick_base.offset_bottom = (cy - vp_size.y) + 120.0
			_update_stick(st.position)
		elif not st.pressed and st.index == _stick_touch_id:
			_stick_touch_id = -1
			_reset_stick()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_id:
			_update_stick(sd.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_H:
			_controls_visible = not _controls_visible
			_update_touch_visibility()

func _update_stick(pos: Vector2) -> void:
	var delta := pos - _stick_center
	if delta.length() > _stick_radius:
		delta = delta.normalized() * _stick_radius
	_stick_knob.position = (_stick_base.size * 0.5) - (_stick_knob.size * 0.5) + delta
	if dragon:
		dragon.touch_steer = delta / _stick_radius

func _reset_stick() -> void:
	# Snap cleanly back to bottom-left resting home position
	_stick_base.offset_left = _stick_home_pos.x
	_stick_base.offset_right = _stick_home_pos.x + 240.0
	_stick_base.offset_top = _stick_home_pos.y
	_stick_base.offset_bottom = _stick_home_pos.y + 240.0
	_stick_knob.position = (_stick_base.size * 0.5) - (_stick_knob.size * 0.5)
	if dragon:
		dragon.touch_steer = Vector2.ZERO

func set_zone_info(zone_name: String, orbs_done: int, orbs_total: int, lm_done: int, lm_total: int, rings_done: int, rings_total: int, score: int) -> void:
	_zone_label.text = zone_name.to_upper()
	_stats_label.text = "Orbs %d/%d  •  Landmarks %d/%d  •  Rings %d/%d  •  Score %d" % [orbs_done, orbs_total, lm_done, lm_total, rings_done, rings_total, score]

func show_banner(msg: String) -> void:
	_banner_label.text = msg
	_banner_panel.modulate.a = 1.0
	_banner_panel.visible = true
	_banner_timer = 3.0

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer < 0.65:
			_banner_panel.modulate.a = clampf(_banner_timer / 0.65, 0.0, 1.0)
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	if dragon and dragon.active:
		_alt_label.text = "ALT %d m" % int(round(dragon.global_position.y))
		_spd_label.text = "SPD %d km/h" % int(round(dragon.speed * 1.85))
		_fire_bar.value = dragon.fire_stamina * 100.0
		if _speed_lines:
			_speed_lines.intensity = clampf((dragon.speed_ratio - 0.52) * 2.3, 0.0, 1.0)
