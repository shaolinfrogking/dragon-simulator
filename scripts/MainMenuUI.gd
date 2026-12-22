class_name MainMenuUI
extends CanvasLayer

signal zone_selected(zone_id: String)

var _root_ctrl: Control

func _ready() -> void:
	layer = 20
	_build_ui()

func _make_panel_style(bg: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb

func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root_ctrl)

	# Subtle cinematic dark vignette backdrop so the live 3D skyline shines through
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.56)
	_root_ctrl.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 22)
	center.add_child(vbox)

	# Title Header
	var title := Label.new()
	title.text = "DRAGON SIMULATOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.74))
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "FIRST-PERSON DRAGON FLIGHT  •  CHOOSE YOUR CITY"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	vbox.add_child(subtitle)

	# 3 Zone Cards Row
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vbox.add_child(row)

	var zones := [
		{
			"id": "london",
			"country": "ENGLAND",
			"city": "LONDON",
			"desc": "Golden sunset over the River Thames.
Big Ben, London Eye, Tower Bridge,
The Shard & Canary Wharf.",
			"accent": Color(0.94, 0.68, 0.34),
		},
		{
			"id": "newyork",
			"country": "AMERICA",
			"city": "NEW YORK",
			"desc": "Golden-hour twilight over Manhattan.
Statue of Liberty, One WTC, Brooklyn
Bridge, Empire State & Chrysler.",
			"accent": Color(0.46, 0.78, 0.98),
		},
		{
			"id": "tokyo",
			"country": "JAPAN",
			"city": "TOKYO",
			"desc": "Electric neon dusk beneath Mount Fuji.
Tokyo Tower, Skytree, Senso-ji Pagoda,
Sakura Grove & Shinjuku.",
			"accent": Color(0.96, 0.42, 0.66),
		},
	]

	for z in zones:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(310, 225)
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.13, 0.88), z["accent"], 14))
		row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 10)
		card.add_child(cv)

		var c_lbl := Label.new()
		c_lbl.text = z["country"]
		c_lbl.add_theme_font_size_override("font_size", 14)
		c_lbl.add_theme_color_override("font_color", z["accent"])
		cv.add_child(c_lbl)

		var city_lbl := Label.new()
		city_lbl.text = z["city"]
		city_lbl.add_theme_font_size_override("font_size", 32)
		city_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
		cv.add_child(city_lbl)

		var d_lbl := Label.new()
		d_lbl.text = z["desc"]
		d_lbl.add_theme_font_size_override("font_size", 14)
		d_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
		d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(d_lbl)

		var btn := Button.new()
		btn.text = "TAKE FLIGHT"
		btn.custom_minimum_size = Vector2(0, 44)
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_stylebox_override("normal", _make_panel_style(z["accent"] * Color(0.75, 0.75, 0.75, 0.92), z["accent"], 8))
		btn.add_theme_stylebox_override("hover", _make_panel_style(z["accent"], Color.WHITE, 8))
		btn.add_theme_stylebox_override("pressed", _make_panel_style(z["accent"] * Color(0.6, 0.6, 0.6, 1.0), Color.WHITE, 8))
		btn.add_theme_color_override("font_color", Color(0.05, 0.06, 0.09))
		var zid: String = z["id"]
		btn.pressed.connect(func(): zone_selected.emit(zid))
		cv.add_child(btn)

	# Controls summary footer (Desktop + Mobile)
	var foot := Label.new()
	foot.text = "Desktop  Mouse / WASD Steer  •  Space Flap  •  Shift Dive Boost  •  Click / F Fire Breath  •  R Roar  •  1 / 2 / 3 Switch Zone
Mobile & Touch  Left Thumbstick Steer  •  Right Buttons Flap, Fire, Boost & Roar"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 14)
	foot.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90, 0.92))
	vbox.add_child(foot)

func set_open(open: bool) -> void:
	visible = open
	if open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
