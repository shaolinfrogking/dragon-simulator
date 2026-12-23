class_name MainMenuUI
extends CanvasLayer

signal zone_selected(zone_id: String)
signal scoreboard_requested()
signal landscape_requested()
signal flame_cycled()

var _root_ctrl: Control
var _scroll: ScrollContainer
var _vbox: VBoxContainer
var _title: Label
var _subtitle: Label
var _cards_container: BoxContainer
var _cards: Array = []
var _pb_labels: Dictionary = {}
var _star_labels: Dictionary = {}
var _flame_btn: Button
var _conqueror_lbl: Label
var _footer_row: HBoxContainer
var _hint_lbl: Label
var _is_portrait: bool = false

const ZONES := [
	{
		"id": "london",
		"country": "ENGLAND",
		"city": "LONDON",
		"desc": "Misty sunset over the River Thames.
Big Ben, London Eye, Tower Bridge & The Shard.",
		"accent": Color(0.94, 0.68, 0.34),
	},
	{
		"id": "newyork",
		"country": "AMERICA",
		"city": "NEW YORK",
		"desc": "Moody twilight over Manhattan.
Statue of Liberty, One WTC, Empire State & Brooklyn Bridge.",
		"accent": Color(0.46, 0.78, 0.98),
	},
	{
		"id": "tokyo",
		"country": "JAPAN",
		"city": "TOKYO",
		"desc": "Electric neon dusk beneath Mount Fuji.
Tokyo Tower, Skytree, Senso-ji & Rainbow Bridge.",
		"accent": Color(0.96, 0.42, 0.66),
	},
]

func _ready() -> void:
	layer = 20
	_build_ui()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()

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
	dim.color = Color(0.03, 0.04, 0.08, 0.60)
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
	_title.add_theme_font_size_override("font_size", 52)
	_title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.74))
	_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_title.add_theme_constant_override("shadow_offset_y", 4)
	_vbox.add_child(_title)

	_subtitle = Label.new()
	_subtitle.text = "CITY BURNER  •  FASTEST WIPEOUT CHALLENGE"

	_conqueror_lbl = Label.new()
	_conqueror_lbl.text = "GRAND CONQUEROR — ALL 3 CITIES BURNED"
	_conqueror_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_conqueror_lbl.add_theme_font_size_override("font_size", 16)
	_conqueror_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	_conqueror_lbl.visible = false
	_vbox.add_child(_conqueror_lbl)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 17)
	_subtitle.add_theme_color_override("font_color", Color(0.96, 0.78, 0.50))
	_vbox.add_child(_subtitle)

	_cards_container = BoxContainer.new()
	_cards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_container.add_theme_constant_override("separation", 18)
	_vbox.add_child(_cards_container)

	for z in ZONES:
		var card := _build_city_card(z)
		_cards.append(card)
		_cards_container.add_child(card)

	_footer_row = HBoxContainer.new()
	_footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_row.add_theme_constant_override("separation", 14)
	_vbox.add_child(_footer_row)

	var best_btn := Button.new()
	best_btn.text = "BEST TIMES"
	best_btn.custom_minimum_size = Vector2(160, 44)
	best_btn.add_theme_font_size_override("font_size", 15)
	best_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	best_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.11, 0.06, 0.90), Color(0.96, 0.72, 0.24), 10, 14, 8))
	best_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.22, 0.17, 0.08, 0.95), Color(1.0, 0.84, 0.40), 10, 14, 8))
	best_btn.pressed.connect(func(): scoreboard_requested.emit())
	_footer_row.add_child(best_btn)

	_flame_btn = Button.new()
	_flame_btn.text = "FLAME: DRAGON FIRE"
	_flame_btn.custom_minimum_size = Vector2(200, 44)
	_flame_btn.add_theme_font_size_override("font_size", 14)
	_flame_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.72))
	_flame_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.20, 0.08, 0.04, 0.92), Color(1.0, 0.50, 0.16), 10, 14, 8))
	_flame_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.32, 0.13, 0.06, 0.96), Color(1.0, 0.74, 0.36), 10, 14, 8))
	_flame_btn.pressed.connect(func(): flame_cycled.emit())
	_footer_row.add_child(_flame_btn)

	var land_btn := Button.new()
	land_btn.text = "FULLSCREEN / LANDSCAPE"
	land_btn.custom_minimum_size = Vector2(210, 44)
	land_btn.add_theme_font_size_override("font_size", 14)
	land_btn.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0))
	land_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.08, 0.14, 0.22, 0.90), Color(0.45, 0.76, 0.98), 10, 14, 8))
	land_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.12, 0.22, 0.34, 0.95), Color(0.65, 0.88, 1.0), 10, 14, 8))
	land_btn.pressed.connect(func(): landscape_requested.emit())
	_footer_row.add_child(land_btn)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Touch: Thumbstick + FIRE / FLAP / BOOST / ROAR  •  Desktop: Mouse/WASD + F Fire + R Roar"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.84))
	_vbox.add_child(_hint_lbl)

func _build_city_card(z: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 224)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.13, 0.90), z["accent"], 14))

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)

	var top_row := HBoxContainer.new()
	cv.add_child(top_row)

	var c_lbl := Label.new()
	c_lbl.text = z["country"]
	c_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_lbl.add_theme_font_size_override("font_size", 13)
	c_lbl.add_theme_color_override("font_color", z["accent"])
	top_row.add_child(c_lbl)

	var pb_lbl := Label.new()
	pb_lbl.text = "PB --:--.-"
	pb_lbl.add_theme_font_size_override("font_size", 13)
	pb_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	top_row.add_child(pb_lbl)
	_pb_labels[z["id"]] = pb_lbl

	var star_lbl := Label.new()
	star_lbl.text = "UNCONQUERED"
	star_lbl.add_theme_font_size_override("font_size", 16)
	star_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	cv.add_child(star_lbl)
	_star_labels[z["id"]] = star_lbl

	var city_lbl := Label.new()
	city_lbl.text = z["city"]
	city_lbl.add_theme_font_size_override("font_size", 30)
	city_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	cv.add_child(city_lbl)

	var d_lbl := Label.new()
	d_lbl.text = z["desc"]
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 13)
	d_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(d_lbl)

	var btn := Button.new()
	btn.text = "BURN THIS CITY"
	btn.custom_minimum_size = Vector2(0, 44)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_stylebox_override("normal", _make_panel_style(Color(z["accent"].r * 0.34, z["accent"].g * 0.34, z["accent"].b * 0.34, 0.95), z["accent"], 10, 12, 8))
	btn.add_theme_stylebox_override("hover", _make_panel_style(Color(z["accent"].r * 0.56, z["accent"].g * 0.56, z["accent"].b * 0.56, 1.0), Color(1, 1, 1, 0.95), 10, 12, 8))
	var zid: String = z["id"]
	btn.pressed.connect(func(): zone_selected.emit(zid))
	cv.add_child(btn)
	return card

func refresh_pbs(sb: ScoreboardManager) -> void:
	for zid in _pb_labels.keys():
		var best := sb.get_best_time(zid)
		var bscore := sb.get_best_score(zid)
		var stars := sb.get_best_stars(zid)
		var lbl: Label = _pb_labels[zid]
		if best > 0.0:
			lbl.text = "PB %s  •  %d PTS" % [ScoreboardManager.format_time(best), bscore]
		else:
			lbl.text = "NO PB YET"
		if _star_labels.has(zid):
			var sl: Label = _star_labels[zid]
			sl.text = ("%d / 3 STARS" % stars) if stars > 0 else "UNCONQUERED"
			sl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if stars > 0 else Color(0.45, 0.48, 0.56))
	if _conqueror_lbl:
		_conqueror_lbl.visible = sb.get_conquered_count() >= 3
	if _flame_btn:
		var skin := sb.get_flame_skin_info()
		var conq := sb.get_conquered_count()
		_flame_btn.text = "FLAME  %s (%d/3)" % [skin["name"], mini(conq, 3)]

func _apply_responsive_layout() -> void:
	if not _root_ctrl:
		return
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x or vp.x < 920.0
	_is_portrait = portrait

	_title.add_theme_font_size_override("font_size", 32 if vp.x < 560.0 else (42 if vp.x < 960.0 else 54))
	_subtitle.add_theme_font_size_override("font_size", 13 if vp.x < 560.0 else 17)
	_vbox.add_theme_constant_override("separation", 12 if portrait else 18)

	# Switch cards between vertical stack (portrait) and 3-column row (landscape)
	_cards_container.vertical = portrait
	_cards_container.add_theme_constant_override("separation", 12 if portrait else 18)

	var p_scale := clampf(vp.y / 1200.0, 1.35, 2.2) if (vp.y > vp.x) else 1.0
	_title.add_theme_font_size_override("font_size", int(round(46.0 * p_scale)) if (vp.y > vp.x) else (42 if vp.x < 960.0 else 54))
	_subtitle.add_theme_font_size_override("font_size", int(round(16.0 * p_scale)) if (vp.y > vp.x) else 17)
	var card_w := clampf(vp.x - 64.0, 300.0, 960.0) if (vp.y > vp.x) else (clampf(vp.x - 40.0, 260.0, 420.0) if portrait else clampf((vp.x - 96.0) / 3.0, 230.0, 320.0))
	var card_h := clampf(vp.y * 0.19, 175.0, 420.0) if (vp.y > vp.x) else (162.0 if portrait else clampf(vp.y * 0.34, 185.0, 232.0))
	for c in _cards:
		(c as PanelContainer).custom_minimum_size = Vector2(card_w, card_h)

	_hint_lbl.custom_minimum_size = Vector2(clampf(vp.x - 44.0, 260.0, 760.0), 0.0)
	_hint_lbl.add_theme_font_size_override("font_size", 11 if vp.x < 560.0 else 13)
