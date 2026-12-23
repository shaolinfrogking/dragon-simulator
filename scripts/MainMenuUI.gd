class_name MainMenuUI
extends CanvasLayer

signal zone_selected(zone_id: String)
signal password_submitted(code: String)
signal scoreboard_requested()
signal landscape_requested()
signal flame_cycled()

var _root_ctrl: Control
var _scroll: ScrollContainer
var _vbox: VBoxContainer
var _title: Label
var _subtitle: Label
var _conqueror_lbl: Label
var _hero_panel: PanelContainer
var _route_lbl: Label
var _play_btn: Button
var _sub_play_lbl: Label
var _pw_panel: PanelContainer
var _pw_hdr: Label
var _pw_input: LineEdit
var _pw_go_btn: Button
var _pw_status_lbl: Label
var _footer_row: BoxContainer
var _best_btn: Button
var _flame_btn: Button
var _land_btn: Button
var _hint_lbl: Label
var _is_portrait: bool = false

func _ready() -> void:
	layer = 20
	_build_ui()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()

func set_open(open: bool) -> void:
	visible = open
	if open and _pw_status_lbl:
		_pw_status_lbl.text = ""
		_pw_status_lbl.visible = false

func is_password_focused() -> bool:
	return _pw_input != null and _pw_input.has_focus()

func show_password_error(msg: String) -> void:
	if _pw_status_lbl:
		_pw_status_lbl.text = msg
		_pw_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.28))
		_pw_status_lbl.visible = true

func clear_password_input() -> void:
	if _pw_input:
		_pw_input.text = ""
		_pw_input.release_focus()
	if _pw_status_lbl:
		_pw_status_lbl.text = ""
		_pw_status_lbl.visible = false

func _make_panel_style(bg: Color, border: Color, radius: int = 12, pad_x: int = 18, pad_y: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root_ctrl)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.035, 0.07, 0.62)
	_root_ctrl.add_child(dim)

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root_ctrl.add_child(_scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(center)

	_vbox = VBoxContainer.new()
	_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_vbox.add_theme_constant_override("separation", 16)
	center.add_child(_vbox)

	_title = Label.new()
	_title.text = "DRAGON SIMULATOR"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.72))
	_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	_title.add_theme_constant_override("shadow_offset_y", 4)
	_vbox.add_child(_title)

	_conqueror_lbl = Label.new()
	_conqueror_lbl.text = "GRAND CONQUEROR - ALL 5 ICONIC CITIES BURNED"
	_conqueror_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_conqueror_lbl.add_theme_font_size_override("font_size", 16)
	_conqueror_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	_conqueror_lbl.visible = false
	_vbox.add_child(_conqueror_lbl)

	_subtitle = Label.new()
	_subtitle.text = "FIVE ICONIC CITIES  |  CAMPAIGN WIPEOUT CHALLENGE"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 17)
	_subtitle.add_theme_color_override("font_color", Color(0.96, 0.78, 0.48))
	_vbox.add_child(_subtitle)

	# --- Hero Straight-Through Campaign Card ---
	_hero_panel = PanelContainer.new()
	_hero_panel.custom_minimum_size = Vector2(620, 175)
	_hero_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hero_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.12, 0.92), Color(0.96, 0.68, 0.24, 0.95), 16, 26, 20))
	_vbox.add_child(_hero_panel)

	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 12)
	_hero_panel.add_child(hv)

	_route_lbl = Label.new()
	_route_lbl.text = "1. LONDON  >  2. NEW YORK  >  3. TOKYO  >  4. DUBAI  >  5. REYKJAVIK"
	_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route_lbl.add_theme_font_size_override("font_size", 15)
	_route_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.76))
	hv.add_child(_route_lbl)

	_play_btn = Button.new()
	_play_btn.text = "PLAY"
	_play_btn.custom_minimum_size = Vector2(360, 62)
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_play_btn.add_theme_font_size_override("font_size", 28)
	_play_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	_play_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.82, 0.30, 0.06, 0.98), Color(1.0, 0.82, 0.36), 14, 24, 10))
	_play_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.96, 0.42, 0.10, 1.0), Color(1.0, 0.94, 0.64), 14, 24, 10))
	_play_btn.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.64, 0.22, 0.04, 1.0), Color(1.0, 0.78, 0.30), 14, 24, 10))
	_play_btn.pressed.connect(func():
		clear_password_input()
		zone_selected.emit("london")
	)
	hv.add_child(_play_btn)

	_sub_play_lbl = Label.new()
	_sub_play_lbl.text = "Start in City 1 (London) and burn all 5 cities back to back"
	_sub_play_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_play_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_play_lbl.add_theme_font_size_override("font_size", 13)
	_sub_play_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86))
	hv.add_child(_sub_play_lbl)

	# --- Compact Retro Password Panel ---
	_pw_panel = PanelContainer.new()
	_pw_panel.custom_minimum_size = Vector2(480, 84)
	_pw_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pw_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.11, 0.90), Color(0.76, 0.58, 0.24, 0.85), 14, 18, 12))
	_vbox.add_child(_pw_panel)

	var pw_v := VBoxContainer.new()
	pw_v.alignment = BoxContainer.ALIGNMENT_CENTER
	pw_v.add_theme_constant_override("separation", 6)
	_pw_panel.add_child(pw_v)

	var pw_row := HBoxContainer.new()
	pw_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pw_row.add_theme_constant_override("separation", 10)
	pw_v.add_child(pw_row)

	_pw_hdr = Label.new()
	_pw_hdr.text = "PASSWORD"
	_pw_hdr.add_theme_font_size_override("font_size", 15)
	_pw_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	pw_row.add_child(_pw_hdr)

	_pw_input = LineEdit.new()
	_pw_input.placeholder_text = "ENTER CODE"
	_pw_input.max_length = 14
	_pw_input.custom_minimum_size = Vector2(210, 42)
	_pw_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pw_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pw_input.add_theme_font_size_override("font_size", 17)
	_pw_input.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_pw_input.add_theme_color_override("font_placeholder_color", Color(0.54, 0.56, 0.62))
	_pw_input.add_theme_stylebox_override("normal", _make_panel_style(Color(0.03, 0.04, 0.07, 0.96), Color(0.56, 0.44, 0.22), 8, 10, 6))
	_pw_input.add_theme_stylebox_override("focus", _make_panel_style(Color(0.05, 0.06, 0.10, 1.0), Color(1.0, 0.82, 0.36), 8, 10, 6))
	_pw_input.text_changed.connect(func(new_txt: String):
		var up := new_txt.to_upper()
		if up != new_txt:
			var cp := _pw_input.caret_column
			_pw_input.text = up
			_pw_input.caret_column = cp
		if _pw_status_lbl and _pw_status_lbl.visible:
			_pw_status_lbl.visible = false
	)
	_pw_input.text_submitted.connect(func(txt: String):
		_submit_password(txt)
	)
	pw_row.add_child(_pw_input)

	_pw_go_btn = Button.new()
	_pw_go_btn.text = "GO"
	_pw_go_btn.custom_minimum_size = Vector2(76, 42)
	_pw_go_btn.add_theme_font_size_override("font_size", 16)
	_pw_go_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_pw_go_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.24, 0.17, 0.06, 0.96), Color(0.98, 0.76, 0.28), 8, 12, 6))
	_pw_go_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.38, 0.26, 0.09, 1.0), Color(1.0, 0.90, 0.48), 8, 12, 6))
	_pw_go_btn.pressed.connect(func():
		_submit_password(_pw_input.text)
	)
	pw_row.add_child(_pw_go_btn)

	_pw_status_lbl = Label.new()
	_pw_status_lbl.text = ""
	_pw_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pw_status_lbl.add_theme_font_size_override("font_size", 13)
	_pw_status_lbl.visible = false
	pw_v.add_child(_pw_status_lbl)

	# --- Footer Utility Row ---
	_footer_row = BoxContainer.new()
	_footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_row.add_theme_constant_override("separation", 12)
	_vbox.add_child(_footer_row)

	_best_btn = Button.new()
	_best_btn.text = "BEST TIMES"
	_best_btn.custom_minimum_size = Vector2(150, 44)
	_best_btn.add_theme_font_size_override("font_size", 15)
	_best_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_best_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.11, 0.06, 0.90), Color(0.96, 0.72, 0.24), 10, 14, 8))
	_best_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.22, 0.17, 0.08, 0.95), Color(1.0, 0.84, 0.40), 10, 14, 8))
	_best_btn.pressed.connect(func(): scoreboard_requested.emit())
	_footer_row.add_child(_best_btn)

	_flame_btn = Button.new()
	_flame_btn.text = "FLAME  DRAGON FIRE (0/4)"
	_flame_btn.custom_minimum_size = Vector2(235, 44)
	_flame_btn.add_theme_font_size_override("font_size", 14)
	_flame_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.72))
	_flame_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.20, 0.08, 0.04, 0.92), Color(1.0, 0.50, 0.16), 10, 14, 8))
	_flame_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.32, 0.13, 0.06, 0.96), Color(1.0, 0.74, 0.36), 10, 14, 8))
	_flame_btn.pressed.connect(func(): flame_cycled.emit())
	_footer_row.add_child(_flame_btn)

	_land_btn = Button.new()
	_land_btn.text = "FULLSCREEN / LANDSCAPE"
	_land_btn.custom_minimum_size = Vector2(205, 44)
	_land_btn.add_theme_font_size_override("font_size", 14)
	_land_btn.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	_land_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.14, 0.22, 0.90), Color(0.45, 0.76, 0.98), 10, 14, 8))
	_land_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.22, 0.34, 0.95), Color(0.65, 0.88, 1.0), 10, 14, 8))
	_land_btn.pressed.connect(func(): landscape_requested.emit())
	_footer_row.add_child(_land_btn)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Touch: Thumbstick + FIRE / FLAP / BOOST / ROAR  |  Desktop: Mouse/WASD + F Fire + R Roar"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.84))
	_vbox.add_child(_hint_lbl)

func _submit_password(raw: String) -> void:
	var code := raw.strip_edges().to_upper()
	if code == "":
		show_password_error("ENTER A STAGE PASSWORD")
		return
	password_submitted.emit(code)

func refresh_pbs(sb: ScoreboardManager) -> void:
	var parts := PackedStringArray()
	for i in ScoreboardManager.CITY_ORDER.size():
		var zid: String = ScoreboardManager.CITY_ORDER[i]
		var cname := ScoreboardManager.get_city_label(zid)
		var done := sb.get_best_time(zid) > 0.0
		parts.append("%d. %s%s" % [i + 1, cname, " [OK]" if done else ""])
	if _route_lbl:
		_route_lbl.text = "  >  ".join(parts)
	if _conqueror_lbl:
		_conqueror_lbl.visible = sb.is_grand_conqueror()
	if _flame_btn:
		var skin := sb.get_flame_skin_info()
		var tier := sb.get_effective_flame_tier()
		_flame_btn.text = "FLAME  %s (%d/4)" % [skin["name"], tier]

func _apply_responsive_layout() -> void:
	if not _root_ctrl:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	var portrait := vp.y > vp.x
	var narrow := portrait or vp.x < 860.0
	_is_portrait = portrait

	var p_scale := clampf(vp.y / 1200.0, 1.35, 2.2) if portrait else 1.0
	_vbox.add_theme_constant_override("separation", int(round(16.0 * p_scale)) if portrait else 16)
	_title.add_theme_font_size_override("font_size", int(round(44.0 * p_scale)) if portrait else (42 if vp.x < 960.0 else 56))
	_subtitle.add_theme_font_size_override("font_size", int(round(15.0 * p_scale)) if portrait else 17)
	_conqueror_lbl.add_theme_font_size_override("font_size", int(round(15.0 * p_scale)) if portrait else 16)

	var panel_w := clampf(vp.x - 56.0, 310.0, 980.0) if portrait else clampf(vp.x - 80.0, 320.0, 660.0)
	_hero_panel.custom_minimum_size = Vector2(panel_w, 0.0)
	_route_lbl.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)) if portrait else 14)
	_play_btn.custom_minimum_size = Vector2(clampf(panel_w - 64.0, 220.0, 560.0), int(round(58.0 * p_scale)))
	_play_btn.add_theme_font_size_override("font_size", int(round(26.0 * p_scale)))
	if _sub_play_lbl:
		_sub_play_lbl.add_theme_font_size_override("font_size", int(round(13.0 * p_scale)))

	var pw_w := clampf(vp.x - 56.0, 310.0, 920.0) if portrait else clampf(vp.x - 80.0, 320.0, 540.0)
	_pw_panel.custom_minimum_size = Vector2(pw_w, 0.0)
	_pw_hdr.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)))
	_pw_input.custom_minimum_size = Vector2(int(round(180.0 * p_scale)), int(round(44.0 * p_scale)))
	_pw_input.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	_pw_go_btn.custom_minimum_size = Vector2(int(round(78.0 * p_scale)), int(round(44.0 * p_scale)))
	_pw_go_btn.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	_pw_status_lbl.add_theme_font_size_override("font_size", int(round(13.0 * p_scale)))

	_footer_row.vertical = portrait
	var fb_h := int(round(46.0 * p_scale))
	var fb_fs := int(round(14.0 * p_scale))
	var fb_w := clampf(panel_w * 0.85, 240.0, 720.0) if portrait else 0.0
	_best_btn.custom_minimum_size = Vector2(fb_w if portrait else 150.0, fb_h)
	_flame_btn.custom_minimum_size = Vector2(fb_w if portrait else 245.0, fb_h)
	_land_btn.custom_minimum_size = Vector2(fb_w if portrait else 205.0, fb_h)
	for b in [_best_btn, _flame_btn, _land_btn]:
		(b as Button).add_theme_font_size_override("font_size", fb_fs)

	_hint_lbl.custom_minimum_size = Vector2(clampf(vp.x - 48.0, 260.0, 920.0 if portrait else 760.0), 0.0)
	_hint_lbl.add_theme_font_size_override("font_size", int(round(12.0 * p_scale)) if portrait else (11 if narrow else 13))
