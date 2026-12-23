class_name GameHUD
extends CanvasLayer
## City Burner HUD: Destruction meter (BURNING / DESTROYED %), milestone & landmark callouts,
## big thumb-friendly v3 mobile controls (240px left thumbstick + bottom-left dynamic capture + huge action buttons).

signal zones_button_pressed
signal reset_button_pressed
signal music_toggle_pressed
signal next_city_pressed

var dragon: DragonController
var _root: Control
var _zone_lbl: Label
var _stats_lbl: Label
var _dest_fill: ColorRect
var _alt_spd_lbl: Label
var _fire_bar_fill: ColorRect
var _banner_panel: PanelContainer
var _banner_lbl: Label
var _banner_timer := 0.0
var _hints_lbl: Label
var _speed_lines: Control
var _touch_container: Control
var _touch_btn: Button
var _music_btn: Button
var _victory_overlay: Control
var _victory_title: Label
var _victory_stats: Label

var _stick_outer: Control
var _stick_knob: Control
var _stick_touch_idx := -1
var _stick_origin := Vector2.ZERO
var _stick_default_origin := Vector2.ZERO
var _stick_radius := 102.0
var _touch_enabled := false
var _music_on := true

func _ready() -> void:
	layer = 10
	_touch_enabled = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()
	if not _touch_enabled and OS.has_feature("web"):
		var has_touch = JavaScriptBridge.eval("('ontouchstart' in window) || (navigator.maxTouchPoints > 0)", true)
		if has_touch == true:
			_touch_enabled = true
	_build_hud()
	_update_touch_visibility()

func _make_style(bg: Color, border: Color, radius: int = 12, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_hud() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Radial dive speed-lines overlay
	_speed_lines = Control.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_lines.draw.connect(_draw_speed_lines)
	_root.add_child(_speed_lines)

	# --- TOP-LEFT: Dramatic Destruction HUD ---
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(18, 16)
	tl_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.05, 0.08, 0.80), Color(0.95, 0.44, 0.14, 0.65), 12))
	_root.add_child(tl_panel)

	var tl_v := VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 4)
	tl_panel.add_child(tl_v)

	_zone_lbl = Label.new()
	_zone_lbl.text = "ENGLAND — LONDON"
	_zone_lbl.add_theme_font_size_override("font_size", 18)
	_zone_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	tl_v.add_child(_zone_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.text = "BURNING 0  •  DESTROYED 0%"
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.36))
	tl_v.add_child(_stats_lbl)

	var dest_bg := ColorRect.new()
	dest_bg.custom_minimum_size = Vector2(246, 10)
	dest_bg.color = Color(0.14, 0.10, 0.10, 0.95)
	tl_v.add_child(dest_bg)

	_dest_fill = ColorRect.new()
	_dest_fill.position = Vector2.ZERO
	_dest_fill.size = Vector2(0, 10)
	_dest_fill.color = Color(1.0, 0.38, 0.08)
	dest_bg.add_child(_dest_fill)

	# --- TOP-RIGHT: Large Thumb-Friendly Action Buttons (♫, RESET, TOUCH, ZONES) ---
	var tr_h := HBoxContainer.new()
	tr_h.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_h.offset_left = -465
	tr_h.offset_top = 16
	tr_h.offset_right = -18
	tr_h.offset_bottom = 68
	tr_h.alignment = BoxContainer.ALIGNMENT_END
	tr_h.add_theme_constant_override("separation", 10)
	_root.add_child(tr_h)

	_music_btn = Button.new()
	_music_btn.text = "♫"
	_music_btn.custom_minimum_size = Vector2(54, 52)
	_music_btn.add_theme_font_size_override("font_size", 22)
	_music_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.18, 0.14, 0.86), Color(0.36, 0.88, 0.56, 0.85), 12))
	_music_btn.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.28, 0.20, 0.94), Color(0.55, 1.0, 0.72), 12))
	_music_btn.pressed.connect(func(): music_toggle_pressed.emit())
	tr_h.add_child(_music_btn)

	var reset_btn := Button.new()
	reset_btn.text = "RESET"
	reset_btn.custom_minimum_size = Vector2(102, 52)
	reset_btn.add_theme_font_size_override("font_size", 16)
	reset_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.08, 0.08, 0.86), Color(0.95, 0.36, 0.22, 0.80), 12))
	reset_btn.add_theme_stylebox_override("hover", _make_style(Color(0.32, 0.12, 0.10, 0.94), Color(1.0, 0.55, 0.35), 12))
	reset_btn.pressed.connect(func(): reset_button_pressed.emit())
	tr_h.add_child(reset_btn)

	_touch_btn = Button.new()
	_touch_btn.text = "TOUCH"
	_touch_btn.custom_minimum_size = Vector2(118, 52)
	_touch_btn.add_theme_font_size_override("font_size", 16)
	_touch_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.12, 0.20, 0.86), Color(0.45, 0.72, 1.0, 0.80), 12))
	_touch_btn.add_theme_stylebox_override("hover", _make_style(Color(0.14, 0.22, 0.36, 0.94), Color(0.65, 0.88, 1.0), 12))
	_touch_btn.pressed.connect(func():
		_touch_enabled = not _touch_enabled
		_update_touch_visibility()
	)
	tr_h.add_child(_touch_btn)

	var zones_btn := Button.new()
	zones_btn.text = "ZONES"
	zones_btn.custom_minimum_size = Vector2(124, 52)
	zones_btn.add_theme_font_size_override("font_size", 16)
	zones_btn.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.13, 0.08, 0.88), Color(1.0, 0.78, 0.38, 0.88), 12))
	zones_btn.add_theme_stylebox_override("hover", _make_style(Color(0.30, 0.21, 0.11, 0.95), Color(1.0, 0.90, 0.56), 12))
	zones_btn.pressed.connect(func(): zones_button_pressed.emit())
	tr_h.add_child(zones_btn)

	# --- TOP-CENTER: Dramatic Callout Banner ---
	var bc := CenterContainer.new()
	bc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bc.offset_top = 74
	bc.offset_bottom = 132
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bc)

	_banner_panel = PanelContainer.new()
	_banner_panel.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.05, 0.04, 0.88), Color(1.0, 0.52, 0.14, 0.95), 14))
	_banner_panel.visible = false
	bc.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.add_theme_font_size_override("font_size", 22)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.65))
	_banner_panel.add_child(_banner_lbl)

	# --- BOTTOM-CENTER: Compact Altitude / Speed / Fire Energy Bar ---
	var btm := CenterContainer.new()
	btm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	btm.offset_top = -98
	btm.offset_bottom = -28
	btm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(btm)

	var btm_panel := PanelContainer.new()
	btm_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.06, 0.10, 0.78), Color(0.76, 0.82, 0.94, 0.25), 12))
	btm.add_child(btm_panel)

	var btm_v := VBoxContainer.new()
	btm_v.add_theme_constant_override("separation", 5)
	btm_panel.add_child(btm_v)

	_alt_spd_lbl = Label.new()
	_alt_spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alt_spd_lbl.text = "ALT 85 m    SPD 180 km/h"
	_alt_spd_lbl.add_theme_font_size_override("font_size", 15)
	_alt_spd_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	btm_v.add_child(_alt_spd_lbl)

	var fire_row := HBoxContainer.new()
	fire_row.alignment = BoxContainer.ALIGNMENT_CENTER
	fire_row.add_theme_constant_override("separation", 8)
	btm_v.add_child(fire_row)

	var fl := Label.new()
	fl.text = "FIRE"
	fl.add_theme_font_size_override("font_size", 12)
	fl.add_theme_color_override("font_color", Color(1.0, 0.64, 0.22))
	fire_row.add_child(fl)

	var bar_bg := ColorRect.new()
	bar_bg.custom_minimum_size = Vector2(280, 12)
	bar_bg.color = Color(0.14, 0.12, 0.16, 0.92)
	fire_row.add_child(bar_bg)

	_fire_bar_fill = ColorRect.new()
	_fire_bar_fill.position = Vector2.ZERO
	_fire_bar_fill.size = Vector2(280, 12)
	_fire_bar_fill.color = Color(1.0, 0.44, 0.08)
	bar_bg.add_child(_fire_bar_fill)

	# Desktop Controls Hint
	_hints_lbl = Label.new()
	_hints_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hints_lbl.offset_top = -24
	_hints_lbl.offset_bottom = -4
	_hints_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints_lbl.text = "Mouse / WASD Steer  •  Space Flap  •  Shift Dive Boost  •  Click / F Dragon Fire  •  R Roar Blast  •  1/2/3 Cities  •  H Hide Hints"
	_hints_lbl.add_theme_font_size_override("font_size", 12)
	_hints_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.72))
	_root.add_child(_hints_lbl)

	_build_touch_controls()
	_build_victory_overlay()

func _build_touch_controls() -> void:
	_touch_container = Control.new()
	_touch_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_touch_container)

	# HUGE 240x240 Left Virtual Thumbstick
	_stick_outer = Control.new()
	_stick_outer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stick_outer.offset_left = 36
	_stick_outer.offset_top = -276
	_stick_outer.offset_right = 276
	_stick_outer.offset_bottom = -36
	_stick_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_outer.draw.connect(func():
		var c := Vector2(120, 120)
		_stick_outer.draw_circle(c, 114, Color(0.04, 0.06, 0.12, 0.56))
		_stick_outer.draw_arc(c, 114, 0.0, TAU, 56, Color(1.0, 0.88, 0.62, 0.86), 3.5)
		_stick_outer.draw_arc(c, 68, 0.0, TAU, 40, Color(1.0, 0.88, 0.62, 0.22), 1.5)
		var ar := Color(1.0, 0.90, 0.66, 0.52)
		_stick_outer.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -98), c + Vector2(-9, -84), c + Vector2(9, -84)]), ar)
		_stick_outer.draw_colored_polygon(PackedVector2Array([c + Vector2(0,  98), c + Vector2(-9,  84), c + Vector2(9,  84)]), ar)
		_stick_outer.draw_colored_polygon(PackedVector2Array([c + Vector2(-98, 0), c + Vector2(-84, -9), c + Vector2(-84, 9)]), ar)
		_stick_outer.draw_colored_polygon(PackedVector2Array([c + Vector2( 98, 0), c + Vector2( 84, -9), c + Vector2( 84, 9)]), ar)
	)
	_touch_container.add_child(_stick_outer)

	_stick_knob = Control.new()
	_stick_knob.position = Vector2(72, 72)
	_stick_knob.size = Vector2(96, 96)
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_knob.draw.connect(func():
		_stick_knob.draw_circle(Vector2(48, 48), 46, Color(1.0, 0.82, 0.44, 0.78))
		_stick_knob.draw_arc(Vector2(48, 48), 46, 0.0, TAU, 36, Color(1.0, 0.96, 0.82, 0.95), 3.0)
	)
	_stick_outer.add_child(_stick_knob)

	# HUGE Ergonomic Right-Hand Action Buttons
	var fire_btn := _make_round_btn("FIRE", 136, Color(0.92, 0.30, 0.06, 0.88), Color(1.0, 0.78, 0.42), 24)
	fire_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fire_btn.offset_left = -168; fire_btn.offset_top = -170; fire_btn.offset_right = -32; fire_btn.offset_bottom = -34
	fire_btn.button_down.connect(func():
		if dragon: dragon.touch_fire = true
	)
	fire_btn.button_up.connect(func():
		if dragon: dragon.touch_fire = false
	)
	_touch_container.add_child(fire_btn)

	var flap_btn := _make_round_btn("FLAP", 120, Color(0.10, 0.46, 0.78, 0.86), Color(0.68, 0.90, 1.0), 21)
	flap_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flap_btn.offset_left = -312; flap_btn.offset_top = -148; flap_btn.offset_right = -192; flap_btn.offset_bottom = -28
	flap_btn.pressed.connect(func():
		if dragon: dragon.trigger_flap()
	)
	_touch_container.add_child(flap_btn)

	var boost_btn := _make_round_btn("BOOST", 104, Color(0.10, 0.58, 0.38, 0.86), Color(0.60, 1.0, 0.76), 18)
	boost_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	boost_btn.offset_left = -152; boost_btn.offset_top = -298; boost_btn.offset_right = -48; boost_btn.offset_bottom = -194
	boost_btn.button_down.connect(func():
		if dragon: dragon.touch_boost = true
	)
	boost_btn.button_up.connect(func():
		if dragon: dragon.touch_boost = false
	)
	_touch_container.add_child(boost_btn)

	var roar_btn := _make_round_btn("ROAR", 96, Color(0.60, 0.16, 0.48, 0.86), Color(1.0, 0.68, 0.92), 18)
	roar_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	roar_btn.offset_left = -282; roar_btn.offset_top = -270; roar_btn.offset_right = -186; roar_btn.offset_bottom = -174
	roar_btn.pressed.connect(func():
		if dragon: dragon.trigger_roar()
	)
	_touch_container.add_child(roar_btn)

func _make_round_btn(label: String, diameter: int, bg: Color, border: Color, font_sz: int = 18) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(diameter, diameter)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
	var r := diameter / 2
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, r, 3))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.14), Color.WHITE, r, 3))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.lightened(0.28), Color.WHITE, r, 4))
	btn.focus_mode = Control.FOCUS_NONE
	return btn

func _update_touch_visibility() -> void:
	if _touch_container:
		_touch_container.visible = _touch_enabled
	if _hints_lbl:
		_hints_lbl.visible = not _touch_enabled
	if _touch_btn:
		_touch_btn.text = "TOUCH ON" if _touch_enabled else "TOUCH"
	if dragon:
		dragon.touch_mode = _touch_enabled
		if _touch_enabled:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func set_music_state(on: bool) -> void:
	_music_on = on
	if _music_btn:
		_music_btn.text = "♫" if on else "✕"

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_H:
		if _hints_lbl:
			_hints_lbl.visible = not _hints_lbl.visible
	if not _touch_enabled or dragon == null:
		return

	var vp_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _stick_touch_idx == -1 and st.position.x < vp_size.x * 0.45 and st.position.y > vp_size.y * 0.42:
				_stick_touch_idx = st.index
				_stick_default_origin = _stick_outer.global_position + Vector2(120, 120)
				_stick_origin = st.position
				_update_stick(st.position)
		elif st.index == _stick_touch_idx:
			_stick_touch_idx = -1
			dragon.touch_steer = Vector2.ZERO
			_stick_knob.position = Vector2(72, 72)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_idx:
			_update_stick(sd.position)
func _build_victory_overlay() -> void:
	_victory_overlay = Control.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.visible = false
	_root.add_child(_victory_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.02, 0.02, 0.72)
	_victory_overlay.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.05, 0.04, 0.94), Color(1.0, 0.56, 0.16, 0.95), 18, 3))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	card.add_child(vb)

	_victory_title = Label.new()
	_victory_title.text = "CITY REDUCED TO ASHES"
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 42)
	_victory_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44))
	vb.add_child(_victory_title)

	_victory_stats = Label.new()
	_victory_stats.text = "Time 00:00  •  0 Structures Destroyed"
	_victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats.add_theme_font_size_override("font_size", 20)
	_victory_stats.add_theme_color_override("font_color", Color(0.96, 0.90, 0.82))
	vb.add_child(_victory_stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)

	var next_btn := Button.new()
	next_btn.text = "NEXT CITY"
	next_btn.custom_minimum_size = Vector2(210, 62)
	next_btn.add_theme_font_size_override("font_size", 20)
	next_btn.add_theme_stylebox_override("normal", _make_style(Color(0.76, 0.28, 0.06, 0.95), Color(1.0, 0.82, 0.42), 14, 3))
	next_btn.add_theme_stylebox_override("hover", _make_style(Color(0.92, 0.36, 0.08, 1.0), Color.WHITE, 14, 3))
	next_btn.pressed.connect(func(): next_city_pressed.emit())
	row.add_child(next_btn)

	var again_btn := Button.new()
	again_btn.text = "PLAY AGAIN"
	again_btn.custom_minimum_size = Vector2(210, 62)
	again_btn.add_theme_font_size_override("font_size", 20)
	again_btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.16, 0.24, 0.95), Color(0.68, 0.80, 1.0), 14, 3))
	again_btn.add_theme_stylebox_override("hover", _make_style(Color(0.22, 0.26, 0.38, 1.0), Color.WHITE, 14, 3))
	again_btn.pressed.connect(func(): reset_button_pressed.emit())
	row.add_child(again_btn)

func show_victory(title: String, stats_text: String) -> void:
	if _victory_title: _victory_title.text = title
	if _victory_stats: _victory_stats.text = stats_text
	if _victory_overlay: _victory_overlay.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func hide_victory() -> void:
	if _victory_overlay: _victory_overlay.visible = false

func _update_stick(pos: Vector2) -> void:
	var delta := pos - _stick_origin
	if delta.length() > _stick_radius:
		delta = delta.normalized() * _stick_radius
	var norm := delta / _stick_radius
	dragon.touch_steer = Vector2(norm.x, -norm.y)
	_stick_knob.position = Vector2(72, 72) + delta * 0.68

func set_zone_stats(zone_name: String, burning: int, destroyed_pct: int) -> void:
	if _zone_lbl:
		_zone_lbl.text = zone_name.to_upper()
	if _stats_lbl:
		_stats_lbl.text = "BURNING %d  •  DESTROYED %d%%" % [burning, destroyed_pct]
	if _dest_fill:
		_dest_fill.size.x = 246.0 * clampf(float(destroyed_pct) / 100.0, 0.0, 1.0)
		_dest_fill.color = Color(1.0, 0.56, 0.12).lerp(Color(0.95, 0.14, 0.08), clampf(float(destroyed_pct) / 100.0, 0.0, 1.0))

func show_banner(text: String, duration: float = 3.2) -> void:
	if _banner_lbl and _banner_panel:
		_banner_lbl.text = text
		_banner_panel.visible = true
		_banner_panel.modulate.a = 1.0
		_banner_timer = duration

func _draw_speed_lines() -> void:
	if dragon == null or not dragon.active:
		return
	var ratio := clampf((dragon.speed - 76.0) / 56.0, 0.0, 1.0)
	if ratio <= 0.02:
		return
	var sz := _speed_lines.size
	var c := sz * 0.5
	var rad := sz.length() * 0.52
	var col := Color(1.0, 0.88, 0.68, ratio * 0.24)
	for i in 22:
		var a := float(i) * (TAU / 22.0) + sin(Time.get_ticks_msec() * 0.004 + float(i)) * 0.04
		var p1 := c + Vector2(cos(a), sin(a)) * (rad * (0.64 - ratio * 0.14))
		var p2 := c + Vector2(cos(a), sin(a)) * (rad * 1.05)
		_speed_lines.draw_line(p1, p2, col, 2.0)

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_panel:
			_banner_panel.modulate.a = clampf(_banner_timer * 1.5, 0.0, 1.0)
		if _banner_timer <= 0.0 and _banner_panel:
			_banner_panel.visible = false
	if dragon == null:
		return
	var alt := int(round(dragon.position.y))
	var kmh := int(round(dragon.speed * 3.1))
	_alt_spd_lbl.text = "ALT %d m    SPD %d km/h" % [alt, kmh]
	_fire_bar_fill.size.x = 280.0 * clampf(dragon.fire_energy, 0.0, 1.0)
	_fire_bar_fill.color = Color(1.0, 0.72, 0.18) if dragon.is_firing else Color(1.0, 0.42, 0.08)
	_speed_lines.queue_redraw()
