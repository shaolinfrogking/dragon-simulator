class_name GameHUD
extends CanvasLayer

signal menu_pressed()
signal reset_pressed()
signal next_city_pressed()
signal music_toggled(enabled: bool)
signal touch_toggled(enabled: bool)
signal scoreboard_pressed()
signal landscape_pressed()

var dragon: DragonController
var touch_enabled: bool = false
var music_enabled: bool = true

var _root: Control
var _zone_panel: PanelContainer
var _zone_lbl: Label
var _timer_lbl: Label
var _stats_lbl: Label
var _destroy_bar_bg: ColorRect
var _destroy_bar_fill: ColorRect
var _top_right_grid: GridContainer
var _top_btns: Array = []
var _music_btn: Button
var _land_btn: Button
var _best_btn: Button
var _reset_btn: Button
var _touch_btn: Button
var _menu_btn: Button

var _bottom_panel: PanelContainer
var _telem_lbl: Label
var _fire_bar_bg: ColorRect
var _fire_bar_fill: ColorRect
var _hints_lbl: Label

var _banner_panel: PanelContainer
var _banner_lbl: Label
var _banner_timer: float = 0.0
var _combo_panel: PanelContainer
var _combo_lbl: Label
var _compass_panel: PanelContainer
var _compass_lbl: Label

var _speed_lines: Control

# Touch controls
var _touch_layer: Control
var _stick_base: Control
var _stick_knob: Control
var _stick_radius: float = 112.0
var _stick_center: Vector2 = Vector2(150.0, 740.0)
var _stick_touch_id: int = -1
var _touch_fire_id: int = -1
var _touch_boost_id: int = -1
var _fire_btn: Control
var _flap_btn: Control
var _boost_btn: Control
var _roar_btn: Control

# Victory overlay
var _victory_overlay: Control
var _victory_panel: PanelContainer
var _victory_record_lbl: Label
var _victory_next_btn: Button
var _victory_again_btn: Button
var _victory_menu_btn: Button
var _victory_title: Label
var _victory_time_lbl: Label
var _victory_stats: Label
var _victory_btn_row: HBoxContainer
var _victory_art: TextureRect
var _victory_stars_lbl: Label
var _victory_unlock_lbl: Label
var _victory_pw_panel: PanelContainer
var _victory_pw_lbl: Label
var _victory_body_box: BoxContainer
var _victory_textures: Dictionary = {}

# Scoreboard overlay
var _score_overlay: Control
var _score_panel: PanelContainer
var _score_cols: BoxContainer
var _score_city_bodies: Dictionary = {}

func _ready() -> void:
	layer = 10
	_build_hud()
	_build_touch_controls()
	_build_victory_overlay()
	_build_scoreboard_overlay()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()

func _style_box(bg: Color, border: Color, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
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

func _build_hud() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_speed_lines = Control.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_lines.draw.connect(_draw_speed_lines)
	_root.add_child(_speed_lines)

	# Top-Left Zone + Speedrun Timer + Destruction Progress Panel
	_zone_panel = PanelContainer.new()
	_zone_panel.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.06, 0.10, 0.84), Color(0.95, 0.48, 0.16, 0.88), 11, 12, 8))
	_zone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_zone_panel)

	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 4)
	_zone_panel.add_child(zv)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	zv.add_child(top_row)

	_zone_lbl = Label.new()
	_zone_lbl.text = "LONDON"
	_zone_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zone_lbl.add_theme_font_size_override("font_size", 16)
	_zone_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.76))
	top_row.add_child(_zone_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00.0"
	_timer_lbl.add_theme_font_size_override("font_size", 18)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	top_row.add_child(_timer_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.text = "BURNING 0  |  DESTROYED 0%"
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	_stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.36))
	zv.add_child(_stats_lbl)

	_destroy_bar_bg = ColorRect.new()
	_destroy_bar_bg.custom_minimum_size = Vector2(210, 10)
	_destroy_bar_bg.color = Color(0.18, 0.14, 0.12, 0.92)
	zv.add_child(_destroy_bar_bg)

	_destroy_bar_fill = ColorRect.new()
	_destroy_bar_fill.color = Color(1.0, 0.42, 0.08, 1.0)
	_destroy_bar_fill.size = Vector2(0, 10)
	_destroy_bar_bg.add_child(_destroy_bar_fill)

	# Top-Right Action Bar (GridContainer so it becomes 6x1 in landscape or 3x2 in narrow portrait!)
	_top_right_grid = GridContainer.new()
	_top_right_grid.columns = 6
	_top_right_grid.add_theme_constant_override("h_separation", 6)
	_top_right_grid.add_theme_constant_override("v_separation", 6)
	_root.add_child(_top_right_grid)

	_music_btn = _make_top_btn("BGM", Color(0.28, 0.88, 0.56), Color(0.06, 0.14, 0.10, 0.86))
	_music_btn.pressed.connect(func():
		music_enabled = not music_enabled
		_update_music_btn()
		music_toggled.emit(music_enabled)
	)
	_top_right_grid.add_child(_music_btn)

	_land_btn = _make_top_btn("ROT", Color(0.54, 0.82, 1.0), Color(0.06, 0.11, 0.18, 0.86))
	_land_btn.pressed.connect(func(): landscape_pressed.emit())
	_top_right_grid.add_child(_land_btn)

	_best_btn = _make_top_btn("BEST", Color(0.98, 0.78, 0.28), Color(0.16, 0.12, 0.05, 0.88))
	_best_btn.pressed.connect(func(): scoreboard_pressed.emit())
	_top_right_grid.add_child(_best_btn)

	_reset_btn = _make_top_btn("RESET", Color(0.96, 0.44, 0.24), Color(0.18, 0.07, 0.05, 0.88))
	_reset_btn.pressed.connect(func(): reset_pressed.emit())
	_top_right_grid.add_child(_reset_btn)

	_touch_btn = _make_top_btn("TOUCH", Color(0.46, 0.76, 0.98), Color(0.06, 0.10, 0.16, 0.86))
	_touch_btn.pressed.connect(func():
		touch_enabled = not touch_enabled
		set_touch_mode(touch_enabled)
		touch_toggled.emit(touch_enabled)
	)
	_top_right_grid.add_child(_touch_btn)

	_menu_btn = _make_top_btn("ZONES", Color(0.94, 0.72, 0.36), Color(0.14, 0.10, 0.05, 0.88))
	_menu_btn.pressed.connect(func(): menu_pressed.emit())
	_top_right_grid.add_child(_menu_btn)

	_top_btns = [_music_btn, _land_btn, _best_btn, _reset_btn, _touch_btn, _menu_btn]

	# Bottom-Center Telemetry & Fire Energy Bar
	_bottom_panel = PanelContainer.new()
	_bottom_panel.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.05, 0.09, 0.82), Color(0.32, 0.40, 0.54, 0.65), 11, 14, 8))
	_bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bottom_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	_bottom_panel.add_child(bv)

	_telem_lbl = Label.new()
	_telem_lbl.text = "ALT 92 m   SPD 175 km/h"
	_telem_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telem_lbl.add_theme_font_size_override("font_size", 14)
	_telem_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	bv.add_child(_telem_lbl)

	var fire_row := HBoxContainer.new()
	fire_row.add_theme_constant_override("separation", 8)
	bv.add_child(fire_row)

	var fl := Label.new()
	fl.text = "FIRE"
	fl.add_theme_font_size_override("font_size", 12)
	fl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.22))
	fire_row.add_child(fl)

	_fire_bar_bg = ColorRect.new()
	_fire_bar_bg.custom_minimum_size = Vector2(200, 10)
	_fire_bar_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fire_bar_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fire_bar_bg.color = Color(0.16, 0.14, 0.14, 0.9)
	fire_row.add_child(_fire_bar_bg)

	_fire_bar_fill = ColorRect.new()
	_fire_bar_fill.color = Color(1.0, 0.44, 0.08, 1.0)
	_fire_bar_fill.size = Vector2(200, 10)
	_fire_bar_bg.add_child(_fire_bar_fill)

	# Desktop controls hint line
	_hints_lbl = Label.new()
	_hints_lbl.text = "Mouse / WASD Steer  |  Space Flap  |  Shift Boost  |  Click / F Fire  |  R Roar  |  1-5 Cities"
	_hints_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints_lbl.add_theme_font_size_override("font_size", 12)
	_hints_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 0.78))
	_hints_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hints_lbl)

	# Top-Center Toast / Landmark Callout Banner
	_banner_panel = PanelContainer.new()
	_banner_panel.add_theme_stylebox_override("panel", _style_box(Color(0.10, 0.05, 0.03, 0.90), Color(1.0, 0.52, 0.14, 0.95), 14, 18, 9))
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 20)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.74))
	_banner_panel.add_child(_banner_lbl)

	# Combo & Score Pill (beneath top-left card)
	_combo_panel = PanelContainer.new()
	_combo_panel.add_theme_stylebox_override("panel", _style_box(Color(0.16, 0.06, 0.02, 0.88), Color(1.0, 0.64, 0.16, 0.94), 10, 12, 5))
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.visible = false
	_root.add_child(_combo_panel)

	_combo_lbl = Label.new()
	_combo_lbl.text = "x2 COMBO  |  1,250 PTS"
	_combo_lbl.add_theme_font_size_override("font_size", 14)
	_combo_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_combo_panel.add_child(_combo_lbl)

	# Remaining Targets Directional Compass (appears once 75%+ destroyed or <= 12 structures left!)
	_compass_panel = PanelContainer.new()
	_compass_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.06, 0.12, 0.86), Color(1.0, 0.44, 0.18, 0.92), 12, 14, 6))
	_compass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_panel.visible = false
	_root.add_child(_compass_panel)

	_compass_lbl = Label.new()
	_compass_lbl.text = "AHEAD  4 LEFT  |  180 m"
	_compass_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_lbl.add_theme_font_size_override("font_size", 15)
	_compass_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.50))
	_compass_panel.add_child(_compass_lbl)

func _make_top_btn(txt: String, border_col: Color, bg_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(56, 40)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98))
	b.add_theme_stylebox_override("normal", _style_box(bg_col, border_col, 9, 10, 6))
	b.add_theme_stylebox_override("hover", _style_box(bg_col.lightened(0.18), Color(1, 1, 1, 0.9), 9, 10, 6))
	return b

func _update_music_btn() -> void:
	_music_btn.text = "BGM" if music_enabled else "OFF"
	var col := Color(0.28, 0.88, 0.56) if music_enabled else Color(0.55, 0.55, 0.60)
	_music_btn.add_theme_stylebox_override("normal", _style_box(Color(0.06, 0.12, 0.09, 0.86), col, 9, 10, 6))

func set_touch_mode(enabled: bool) -> void:
	touch_enabled = enabled
	_touch_layer.visible = enabled
	_hints_lbl.visible = not enabled
	_touch_btn.text = "TOUCH ON" if enabled else "TOUCH"
	if dragon:
		dragon.touch_mode = enabled

class CircleBtn extends Control:
	var fill_col: Color = Color(0.1, 0.1, 0.1, 0.5)
	var border_col: Color = Color(1, 1, 1, 0.8)
	var border_w: float = 3.0
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		draw_circle(c, maxf(1.0, r - border_w * 0.5), fill_col)
		draw_arc(c, maxf(1.0, r - border_w * 0.5), 0.0, TAU, 48, border_col, border_w, true)

func _make_circle_btn(label_txt: String, diameter: float, bg: Color, border: Color, font_sz: int) -> Control:
	var p := CircleBtn.new()
	p.fill_col = bg
	p.border_col = border
	p.border_w = 3.0
	p.custom_minimum_size = Vector2(diameter, diameter)
	p.size = Vector2(diameter, diameter)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var l := Label.new()
	l.name = "Lbl"
	l.text = label_txt
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.96))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

func _resize_circle_btn(btn: Control, diameter: float, font_sz: int) -> void:
	btn.custom_minimum_size = Vector2(diameter, diameter)
	btn.size = Vector2(diameter, diameter)
	btn.queue_redraw()
	var l := btn.get_node_or_null("Lbl") as Label
	if l:
		l.add_theme_font_size_override("font_size", font_sz)

func _build_touch_controls() -> void:
	_touch_layer = Control.new()
	_touch_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_layer.visible = false
	_touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_layer)

	_stick_base = _make_circle_btn("", 220.0, Color(0.08, 0.10, 0.14, 0.44), Color(0.95, 0.85, 0.65, 0.72), 14)
	_touch_layer.add_child(_stick_base)

	_stick_knob = _make_circle_btn("", 84.0, Color(0.96, 0.82, 0.56, 0.76), Color(1.0, 1.0, 1.0, 0.92), 12)
	_touch_layer.add_child(_stick_knob)

	_fire_btn = _make_circle_btn("FIRE", 136.0, Color(0.90, 0.28, 0.08, 0.82), Color(1.0, 0.76, 0.36, 0.95), 24)
	_touch_layer.add_child(_fire_btn)

	_flap_btn = _make_circle_btn("FLAP", 104.0, Color(0.14, 0.46, 0.82, 0.78), Color(0.68, 0.88, 1.0, 0.92), 18)
	_touch_layer.add_child(_flap_btn)

	_boost_btn = _make_circle_btn("BOOST", 100.0, Color(0.12, 0.64, 0.38, 0.78), Color(0.64, 1.0, 0.78, 0.92), 16)
	_touch_layer.add_child(_boost_btn)

	_roar_btn = _make_circle_btn("ROAR", 98.0, Color(0.64, 0.20, 0.68, 0.80), Color(0.98, 0.72, 1.0, 0.92), 17)
	_touch_layer.add_child(_roar_btn)

func _build_victory_overlay() -> void:
	_victory_textures = {
		"london": load("res://assets/art/victory_london.jpg"),
		"newyork": load("res://assets/art/victory_newyork.jpg"),
		"tokyo": load("res://assets/art/victory_tokyo.jpg"),
		"dubai": load("res://assets/art/victory_dubai.jpg"),
		"reykjavik": load("res://assets/art/victory_reykjavik.jpg"),
	}

	_victory_overlay = Control.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.03, 0.82)
	_victory_overlay.add_child(dim)

	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_victory_overlay.add_child(sc)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(center)

	_victory_panel = PanelContainer.new()
	_victory_panel.custom_minimum_size = Vector2(820, 420)
	_victory_panel.add_theme_stylebox_override("panel", _style_box(Color(0.07, 0.04, 0.04, 0.96), Color(1.0, 0.68, 0.20, 0.98), 18, 22, 18))
	center.add_child(_victory_panel)

	var outer_v := VBoxContainer.new()
	outer_v.alignment = BoxContainer.ALIGNMENT_CENTER
	outer_v.add_theme_constant_override("separation", 12)
	_victory_panel.add_child(outer_v)

	_victory_record_lbl = Label.new()
	_victory_record_lbl.text = "NEW PERSONAL BEST"
	_victory_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_record_lbl.add_theme_font_size_override("font_size", 18)
	_victory_record_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	_victory_record_lbl.visible = false
	outer_v.add_child(_victory_record_lbl)

	_victory_title = Label.new()
	_victory_title.text = "LONDON WIPED OUT"
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_title.add_theme_font_size_override("font_size", 36)
	_victory_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	outer_v.add_child(_victory_title)

	# Side-by-side artwork + stats in landscape, stacked vertically in portrait!
	_victory_body_box = BoxContainer.new()
	_victory_body_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_victory_body_box.add_theme_constant_override("separation", 18)
	outer_v.add_child(_victory_body_box)

	var art_frame := PanelContainer.new()
	art_frame.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.02, 0.03, 1.0), Color(0.96, 0.68, 0.26, 0.92), 12, 4, 4))
	_victory_body_box.add_child(art_frame)

	_victory_art = TextureRect.new()
	_victory_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_victory_art.custom_minimum_size = Vector2(400, 225)
	_victory_art.texture = _victory_textures.get("london")
	art_frame.add_child(_victory_art)

	var stats_v := VBoxContainer.new()
	stats_v.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_v.add_theme_constant_override("separation", 8)
	_victory_body_box.add_child(stats_v)

	_victory_stars_lbl = Label.new()
	_victory_stars_lbl.text = "3 / 3 STARS"
	_victory_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stars_lbl.add_theme_font_size_override("font_size", 36)
	_victory_stars_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.22))
	stats_v.add_child(_victory_stars_lbl)

	_victory_time_lbl = Label.new()
	_victory_time_lbl.text = "01:24.6"
	_victory_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_time_lbl.add_theme_font_size_override("font_size", 34)
	_victory_time_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	stats_v.add_child(_victory_time_lbl)

	_victory_stats = Label.new()
	_victory_stats.text = "GOLD MEDAL
Score 24,500  |  Max Combo x8
Personal Best 01:24.6"
	_victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_stats.add_theme_font_size_override("font_size", 15)
	_victory_stats.add_theme_color_override("font_color", Color(0.92, 0.88, 0.82))
	stats_v.add_child(_victory_stats)

	_victory_unlock_lbl = Label.new()
	_victory_unlock_lbl.text = "UNLOCKED FLAME  BLUE HELLFIRE!"
	_victory_unlock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_unlock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_unlock_lbl.add_theme_font_size_override("font_size", 15)
	_victory_unlock_lbl.add_theme_color_override("font_color", Color(0.54, 0.88, 1.0))
	_victory_unlock_lbl.visible = false
	stats_v.add_child(_victory_unlock_lbl)

	_victory_pw_panel = PanelContainer.new()
	_victory_pw_panel.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.10, 0.04, 0.96), Color(1.0, 0.80, 0.28, 0.95), 10, 14, 8))
	_victory_pw_panel.visible = false
	stats_v.add_child(_victory_pw_panel)

	_victory_pw_lbl = Label.new()
	_victory_pw_lbl.text = "STAGE PASSWORD: IRONFALL"
	_victory_pw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_pw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_pw_lbl.add_theme_font_size_override("font_size", 16)
	_victory_pw_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_victory_pw_panel.add_child(_victory_pw_lbl)

	_victory_btn_row = HBoxContainer.new()
	_victory_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_victory_btn_row.add_theme_constant_override("separation", 12)
	outer_v.add_child(_victory_btn_row)

	_victory_next_btn = Button.new()
	_victory_next_btn.text = "NEXT  NEW YORK"
	_victory_next_btn.custom_minimum_size = Vector2(174, 48)
	_victory_next_btn.add_theme_font_size_override("font_size", 16)
	_victory_next_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	_victory_next_btn.add_theme_stylebox_override("normal", _style_box(Color(0.84, 0.34, 0.08, 0.96), Color(1.0, 0.78, 0.38), 12, 14, 8))
	_victory_next_btn.pressed.connect(func():
		hide_victory()
		next_city_pressed.emit()
	)
	_victory_btn_row.add_child(_victory_next_btn)

	_victory_again_btn = Button.new()
	_victory_again_btn.text = "REPLAY"
	_victory_again_btn.custom_minimum_size = Vector2(138, 48)
	_victory_again_btn.add_theme_font_size_override("font_size", 16)
	_victory_again_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	_victory_again_btn.add_theme_stylebox_override("normal", _style_box(Color(0.16, 0.24, 0.34, 0.95), Color(0.55, 0.82, 1.0), 12, 14, 8))
	_victory_again_btn.pressed.connect(func():
		hide_victory()
		reset_pressed.emit()
	)
	_victory_btn_row.add_child(_victory_again_btn)

	_victory_menu_btn = Button.new()
	_victory_menu_btn.text = "MAIN MENU"
	_victory_menu_btn.custom_minimum_size = Vector2(146, 48)
	_victory_menu_btn.add_theme_font_size_override("font_size", 16)
	_victory_menu_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_victory_menu_btn.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.14, 0.06, 0.95), Color(0.98, 0.78, 0.28), 12, 12, 8))
	_victory_menu_btn.pressed.connect(func():
		hide_victory()
		menu_pressed.emit()
	)
	_victory_btn_row.add_child(_victory_menu_btn)

func _build_scoreboard_overlay() -> void:
	_score_overlay = Control.new()
	_score_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_score_overlay.visible = false
	add_child(_score_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.78)
	_score_overlay.add_child(dim)

	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_score_overlay.add_child(sc)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(center)

	_score_panel = PanelContainer.new()
	_score_panel.custom_minimum_size = Vector2(780, 420)
	_score_panel.add_theme_stylebox_override("panel", _style_box(Color(0.06, 0.08, 0.13, 0.96), Color(0.98, 0.74, 0.28, 0.95), 16, 22, 18))
	center.add_child(_score_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 14)
	_score_panel.add_child(sv)

	var hdr := Label.new()
	hdr.text = "FASTEST CITY WIPEOUTS - BEST TIMES"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_theme_font_size_override("font_size", 26)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	sv.add_child(hdr)

	_score_cols = BoxContainer.new()
	_score_cols.alignment = BoxContainer.ALIGNMENT_CENTER
	_score_cols.add_theme_constant_override("separation", 14)
	sv.add_child(_score_cols)

	var cities := [
		{ "id": "london", "name": "LONDON", "col": Color(0.94, 0.68, 0.34) },
		{ "id": "newyork", "name": "NEW YORK", "col": Color(0.46, 0.78, 0.98) },
		{ "id": "tokyo", "name": "TOKYO", "col": Color(0.96, 0.42, 0.66) },
		{ "id": "dubai", "name": "DUBAI", "col": Color(1.0, 0.78, 0.32) },
		{ "id": "reykjavik", "name": "REYKJAVIK", "col": Color(0.32, 0.94, 0.74) },
	]
	for c in cities:
		var cp := PanelContainer.new()
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.add_theme_stylebox_override("panel", _style_box(Color(0.09, 0.11, 0.17, 0.92), c["col"], 12, 14, 12))
		_score_cols.add_child(cp)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		cp.add_child(cv)

		var cl := Label.new()
		cl.text = c["name"]
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 20)
		cl.add_theme_color_override("font_color", c["col"])
		cv.add_child(cl)

		var body := Label.new()
		body.text = "No wipeouts yet"
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_font_size_override("font_size", 14)
		body.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
		cv.add_child(body)
		_score_city_bodies[c["id"]] = body

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(180, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override("font_size", 17)
	close_btn.add_theme_color_override("font_color", Color(1, 1, 1))
	close_btn.add_theme_stylebox_override("normal", _style_box(Color(0.84, 0.34, 0.08, 0.96), Color(1.0, 0.78, 0.38), 11, 16, 8))
	close_btn.pressed.connect(func(): hide_scoreboard())
	sv.add_child(close_btn)

func show_scoreboard(sb: ScoreboardManager) -> void:
	for zid in ScoreboardManager.CITY_ORDER:
		var times: Array = sb.get_times(zid)
		var par: Dictionary = sb.get_par(zid)
		var lines := PackedStringArray()
		if times.is_empty():
			lines.append("PB:  --:--.-")
			lines.append("No 100% wipeout yet!")
		else:
			lines.append("PB:  " + ScoreboardManager.format_time(float(times[0])))
			for idx in times.size():
				lines.append("#%d   %s" % [idx + 1, ScoreboardManager.format_time(float(times[idx]))])
		lines.append("")
		lines.append("TARGET PAR TIMES")
		lines.append("Gold    " + ScoreboardManager.format_time(par["gold"]))
		lines.append("Silver  " + ScoreboardManager.format_time(par["silver"]))
		lines.append("Bronze  " + ScoreboardManager.format_time(par["bronze"]))
		(_score_city_bodies[zid] as Label).text = "
".join(lines)
	_score_overlay.visible = true
	_apply_responsive_layout()

func hide_scoreboard() -> void:
	_score_overlay.visible = false

func show_victory(zone_id: String, title_text: String, time_text: String, stats_text: String, stars: int, record_banner: String, unlock_text: String, password_text: String = "") -> void:
	if _victory_textures.has(zone_id) and _victory_textures[zone_id]:
		_victory_art.texture = _victory_textures[zone_id]
	_victory_title.text = title_text
	_victory_time_lbl.text = time_text
	_victory_stats.text = stats_text
	_victory_stars_lbl.text = "%d / 3 STARS" % clampi(stars, 1, 3)
	_victory_record_lbl.text = record_banner
	_victory_record_lbl.visible = record_banner != ""
	_victory_unlock_lbl.text = unlock_text
	_victory_unlock_lbl.visible = unlock_text != ""
	if _victory_pw_panel and _victory_pw_lbl:
		_victory_pw_lbl.text = password_text
		_victory_pw_panel.visible = password_text != ""
	if _victory_next_btn:
		match zone_id:
			"london":
				_victory_next_btn.text = "NEXT CITY: NEW YORK"
			"newyork":
				_victory_next_btn.text = "NEXT CITY: TOKYO"
			"tokyo":
				_victory_next_btn.text = "NEXT CITY: DUBAI"
			"dubai":
				_victory_next_btn.text = "NEXT CITY: REYKJAVIK"
			_:
				_victory_next_btn.text = "REPLAY FROM LONDON"
	_victory_overlay.visible = true
	_apply_responsive_layout()

func set_combo_stats(combo: int, score: int) -> void:
	if combo >= 2 or score > 0:
		_combo_panel.visible = true
		if combo >= 2:
			_combo_lbl.text = "x%d COMBO  |  %d PTS" % [combo, score]
			_combo_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
		else:
			_combo_lbl.text = "%d PTS" % score
			_combo_lbl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.72))
	else:
		_combo_panel.visible = false

func set_target_compass(visible_flag: bool, text_val: String) -> void:
	_compass_panel.visible = visible_flag
	if visible_flag:
		_compass_lbl.text = text_val

func hide_victory() -> void:
	_victory_overlay.visible = false

func _apply_responsive_layout() -> void:
	if not _root:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	var is_portrait := vp.y > vp.x
	var is_narrow := is_portrait or vp.x < 900.0
	# In portrait with canvas_items+expand, logical vp is ~1600x3200 - scale UI up by p_scale so it's big & thumb-friendly on phones!
	var p_scale := clampf(vp.y / 1200.0, 1.35, 2.35) if is_portrait else 1.0
	var pad := 24.0 * p_scale if is_portrait else 18.0
	var top_safe := 28.0 * p_scale if is_portrait else 14.0

	# 1. Top-Left Destruction & Speedrun Card
	var zp_w := clampf(vp.x * 0.48, 320.0, 740.0) if is_portrait else 296.0
	_zone_panel.position = Vector2(pad, top_safe)
	_zone_panel.custom_minimum_size = Vector2(zp_w, 0.0)
	_zone_panel.size = Vector2(zp_w, 0.0)
	_zone_lbl.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)))
	_timer_lbl.add_theme_font_size_override("font_size", int(round(19.0 * p_scale)))
	_stats_lbl.add_theme_font_size_override("font_size", int(round(13.0 * p_scale)))
	_destroy_bar_bg.custom_minimum_size = Vector2(zp_w - 32.0, int(round(11.0 * p_scale)))

	# 2. Top-Right Buttons (3x2 grid in portrait, 6x1 row in landscape/desktop!)
	_top_right_grid.columns = 3 if is_narrow else 6
	var btn_w := (vp.x * 0.145) if is_portrait else 68.0
	var btn_h := (42.0 * p_scale) if is_portrait else 40.0
	for b in _top_btns:
		var bt := b as Button
		bt.custom_minimum_size = Vector2(btn_w if (is_portrait or bt.text.length() > 3) else 50.0, btn_h)
		bt.add_theme_font_size_override("font_size", int(round(13.5 * p_scale)))
	var grid_w := (btn_w * 3.0 + 18.0) if is_narrow else (btn_w * 4.0 + 108.0 + 36.0)
	_top_right_grid.position = Vector2(vp.x - grid_w - pad, top_safe)

	# 3. Top-Center Banner (well below top cards so zero overlap!)
	var banner_y := (top_safe + btn_h * 2.0 + 36.0) if is_portrait else (top_safe + 62.0)
	var bw := clampf(vp.x - pad * 2.0, 260.0, 960.0 if is_portrait else 460.0)
	_banner_panel.custom_minimum_size = Vector2(bw, 0.0)
	_banner_panel.position = Vector2((vp.x - bw) * 0.5, banner_y)
	_banner_lbl.add_theme_font_size_override("font_size", int(round(19.0 * p_scale)))

	# 4. Bottom-Center Telemetry Pill
	var bp_w := clampf(vp.x * 0.56, 320.0, 820.0) if is_portrait else 330.0
	var bp_h := 72.0 * p_scale if is_portrait else 64.0
	var bp_y := vp.y - bp_h - (28.0 * p_scale if is_portrait else (28.0 if not touch_enabled else 14.0))
	_bottom_panel.custom_minimum_size = Vector2(bp_w, 0.0)
	_bottom_panel.size = Vector2(bp_w, 0.0)
	_bottom_panel.position = Vector2((vp.x - bp_w) * 0.5, bp_y)
	_fire_bar_bg.custom_minimum_size = Vector2(bp_w - 96.0 * p_scale, int(round(10.0 * p_scale)))
	_telem_lbl.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)))

	_hints_lbl.position = Vector2(16.0, vp.y - 26.0)
	_hints_lbl.size = Vector2(vp.x - 32.0, 22.0)

	# 5. Responsive Touch Controls (Huge & thumb-friendly in BOTH Portrait AND Landscape!)
	if is_portrait:
		var stick_d := vp.x * 0.36
		_stick_radius = stick_d * 0.5
		_resize_circle_btn(_stick_base, stick_d, 18)
		_resize_circle_btn(_stick_knob, stick_d * 0.40, 16)
		var ctrl_bottom := bp_y - 28.0 * p_scale
		_stick_center = Vector2(pad + _stick_radius + 10.0, ctrl_bottom - _stick_radius)
		_stick_base.position = _stick_center - Vector2(_stick_radius, _stick_radius)
		_stick_knob.position = _stick_center - _stick_knob.size * 0.5

		var fd := vp.x * 0.25
		var sd := fd * 0.78
		_resize_circle_btn(_fire_btn, fd, int(round(24.0 * p_scale)))
		_resize_circle_btn(_flap_btn, sd, int(round(18.0 * p_scale)))
		_resize_circle_btn(_boost_btn, sd, int(round(16.0 * p_scale)))
		_resize_circle_btn(_roar_btn, sd, int(round(17.0 * p_scale)))

		var rx := vp.x - pad - fd
		var fy := ctrl_bottom - fd
		_fire_btn.position = Vector2(rx, fy)
		_flap_btn.position = Vector2(rx - sd - 20.0, fy + (fd - sd))
		_boost_btn.position = Vector2(rx + (fd - sd) * 0.5, fy - sd - 22.0)
		_roar_btn.position = Vector2(rx - sd - 20.0, fy - sd - 14.0)
	else:
		var scale_f := clampf(vp.y / 840.0, 0.58, 1.05)
		var stick_d := 224.0 * scale_f
		_stick_radius = stick_d * 0.5
		_resize_circle_btn(_stick_base, stick_d, 14)
		_resize_circle_btn(_stick_knob, 84.0 * scale_f, 12)
		_stick_center = Vector2(pad + _stick_radius + 14.0, vp.y - pad - _stick_radius - 10.0)
		_stick_base.position = _stick_center - Vector2(_stick_radius, _stick_radius)
		_stick_knob.position = _stick_center - _stick_knob.size * 0.5

		var fd := 136.0 * scale_f
		var fl_d := 104.0 * scale_f
		var bo_d := 100.0 * scale_f
		var ro_d := 98.0 * scale_f
		_resize_circle_btn(_fire_btn, fd, int(round(23.0 * scale_f)))
		_resize_circle_btn(_flap_btn, fl_d, int(round(18.0 * scale_f)))
		_resize_circle_btn(_boost_btn, bo_d, int(round(16.0 * scale_f)))
		_resize_circle_btn(_roar_btn, ro_d, int(round(16.0 * scale_f)))

		var rx := vp.x - pad - fd - 10.0
		var fy := vp.y - pad - fd - 10.0
		_fire_btn.position = Vector2(rx, fy)
		_flap_btn.position = Vector2(rx - fl_d - 16.0 * scale_f, fy + (fd - fl_d))
		_boost_btn.position = Vector2(rx + (fd - bo_d) * 0.5, fy - bo_d - 14.0 * scale_f)
		_roar_btn.position = Vector2(rx - ro_d - 16.0 * scale_f, fy - ro_d - 8.0 * scale_f)

	# Combo pill beneath top-left card & Target Compass top-centre
	_combo_panel.position = Vector2(pad, top_safe + (82.0 * p_scale if is_portrait else 76.0))
	_combo_lbl.add_theme_font_size_override("font_size", int(round(13.0 * p_scale)))
	var cw := 260.0 * p_scale if is_portrait else 220.0
	_compass_panel.custom_minimum_size = Vector2(cw, 0.0)
	_compass_panel.position = Vector2((vp.x - cw) * 0.5, top_safe + (4.0 if not is_portrait else 0.0))
	_compass_lbl.add_theme_font_size_override("font_size", int(round(14.0 * p_scale)))

	# 6. Responsive Overlays (Cinematic Victory Artwork Card & Scoreboard)
	var is_short_land := (not is_portrait) and vp.y < 520.0
	var vp_w := clampf(vp.x - pad * 2.0, 320.0, 1180.0 if is_portrait else (760.0 if is_short_land else 860.0))
	_victory_panel.custom_minimum_size = Vector2(vp_w, 0.0)
	_victory_body_box.vertical = is_portrait
	var art_w := clampf(vp_w - 64.0, 260.0, 820.0) if is_portrait else (310.0 if is_short_land else 420.0)
	_victory_art.custom_minimum_size = Vector2(art_w, art_w * 0.5625)
	_victory_title.add_theme_font_size_override("font_size", int(round((24.0 if is_short_land else 34.0) * p_scale)))
	_victory_time_lbl.add_theme_font_size_override("font_size", int(round((24.0 if is_short_land else 32.0) * p_scale)))
	_victory_stars_lbl.add_theme_font_size_override("font_size", int(round((26.0 if is_short_land else 34.0) * p_scale)))
	_victory_stats.add_theme_font_size_override("font_size", int(round((13.0 if is_short_land else 15.0) * p_scale)))
	_victory_record_lbl.add_theme_font_size_override("font_size", int(round((13.0 if is_short_land else 15.0) * p_scale)))
	_victory_unlock_lbl.add_theme_font_size_override("font_size", int(round((13.0 if is_short_land else 15.0) * p_scale)))
	if _victory_pw_lbl:
		_victory_pw_lbl.add_theme_font_size_override("font_size", int(round((13.0 if is_short_land else 15.0) * p_scale)))
	var vb_h := int(round((40.0 if is_short_land else 48.0) * p_scale))
	var vb_fs := int(round((14.0 if is_short_land else 16.0) * p_scale))
	if _victory_next_btn:
		_victory_next_btn.custom_minimum_size = Vector2(int(round(224.0 * p_scale)), vb_h)
		_victory_next_btn.add_theme_font_size_override("font_size", vb_fs)
	if _victory_again_btn:
		_victory_again_btn.custom_minimum_size = Vector2(int(round(134.0 * p_scale)), vb_h)
		_victory_again_btn.add_theme_font_size_override("font_size", vb_fs)
	if _victory_menu_btn:
		_victory_menu_btn.custom_minimum_size = Vector2(int(round(148.0 * p_scale)), vb_h)
		_victory_menu_btn.add_theme_font_size_override("font_size", vb_fs)

	_score_panel.custom_minimum_size = Vector2(clampf(vp.x - pad * 2.0, 320.0, 1200.0 if is_portrait else 820.0), 0.0)
	_score_cols.vertical = is_portrait or vp.x < 720.0

func _point_in_ctrl(pt: Vector2, ctrl: Control) -> bool:
	return Rect2(ctrl.global_position, ctrl.size).grow(12.0).has_point(pt)

func _input(event: InputEvent) -> void:
	if not touch_enabled or not dragon or not dragon.active:
		return
	if _victory_overlay.visible or _score_overlay.visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var p := st.position
		var vp := get_viewport().get_visible_rect().size
		if st.pressed:
			if _point_in_ctrl(p, _fire_btn):
				_touch_fire_id = st.index
				dragon.touch_fire = true
			elif _point_in_ctrl(p, _boost_btn):
				_touch_boost_id = st.index
				dragon.touch_boost = true
			elif _point_in_ctrl(p, _flap_btn):
				dragon.trigger_flap()
			elif _point_in_ctrl(p, _roar_btn):
				dragon.trigger_roar()
			elif p.x < vp.x * 0.50 and p.y > vp.y * 0.36 and _stick_touch_id == -1:
				_stick_touch_id = st.index
				_update_stick(p)
		else:
			if st.index == _stick_touch_id:
				_stick_touch_id = -1
				dragon.touch_steer = Vector2.ZERO
				_stick_knob.position = _stick_center - _stick_knob.size * 0.5
			elif st.index == _touch_fire_id:
				_touch_fire_id = -1
				dragon.touch_fire = false
			elif st.index == _touch_boost_id:
				_touch_boost_id = -1
				dragon.touch_boost = false
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_id:
			_update_stick(sd.position)

func _update_stick(p: Vector2) -> void:
	var delta := p - _stick_center
	var max_r := _stick_radius * 0.78
	if delta.length() > max_r:
		delta = delta.normalized() * max_r
	_stick_knob.position = _stick_center + delta - _stick_knob.size * 0.5
	dragon.touch_steer = Vector2(delta.x / max_r, -delta.y / max_r)

func set_zone_stats(zone_name: String, burning: int, destroyed_pct: int, elapsed: float) -> void:
	_zone_lbl.text = zone_name.to_upper()
	_timer_lbl.text = ScoreboardManager.format_time(elapsed)
	_stats_lbl.text = "BURNING %d  |  DESTROYED %d%%" % [burning, destroyed_pct]
	var max_w := _destroy_bar_bg.size.x if _destroy_bar_bg.size.x > 10.0 else _destroy_bar_bg.custom_minimum_size.x
	_destroy_bar_fill.size = Vector2(max_w * clampf(float(destroyed_pct) / 100.0, 0.0, 1.0), _destroy_bar_bg.custom_minimum_size.y)

func show_banner(msg: String, duration: float = 3.0) -> void:
	_banner_lbl.text = msg
	_banner_panel.visible = true
	_banner_timer = duration

func _draw_speed_lines() -> void:
	if not dragon or not dragon.active:
		return
	var frac := clampf((dragon.speed - 75.0) / 55.0, 0.0, 1.0)
	if frac <= 0.05:
		return
	var vp := get_viewport().get_visible_rect().size
	var c := vp * 0.5
	var col := Color(1.0, 0.90, 0.72, frac * 0.24)
	for i in 16:
		var ang := float(i) / 16.0 * TAU
		var dir := Vector2(cos(ang), sin(ang))
		var r0 := minf(vp.x, vp.y) * 0.36
		var r1 := maxf(vp.x, vp.y) * 0.65
		_speed_lines.draw_line(c + dir * r0, c + dir * r1, col, 2.0)

func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
	if dragon:
		var alt := int(round(dragon.position.y))
		var spd := int(round(dragon.speed * 3.1))
		_telem_lbl.text = "ALT %d m   SPD %d km/h" % [alt, spd]
		var fw := _fire_bar_bg.size.x if _fire_bar_bg.size.x > 10.0 else _fire_bar_bg.custom_minimum_size.x
		_fire_bar_fill.size = Vector2(fw * clampf(dragon.fire_energy, 0.0, 1.0), 10.0)
		_speed_lines.queue_redraw()
