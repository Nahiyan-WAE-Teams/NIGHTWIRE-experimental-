class_name CustomizeProfileScreen
extends Control
## Profile Customize screen matching Video 3 (00:21-00:36).

signal closed

var _banner: ColorRect
var _avatar: AvatarView
var _name_label: Label
var _tab_buttons: Array[Button] = []
var _content_box: VBoxContainer
var _active_tab: int = 0

var _edit_overlay: ColorRect
var _edit_title: Label
var _edit_input: LineEdit
var _editing_key: String = ""

const TAB_NAMES: Array[String] = ["Bio", "Avatar", "Frame", "Background"]
const BIO_FIELDS: Array[Array] = [
	["display_name", "Display Name"],
	["status_quote", "Enter your status here..."],
	["relationship", "Relationship"],
	["meet_me", "Meet me here"],
	["social_media", "Social media"],
	["zodiac", "Zodiac sign"],
	["own_panel", "Own panel"],
]
const AVATAR_PRESETS: Array[Array] = [
	["default", "Silhouette"],
	["amber", "Signal"],
	["cobalt", "Relay"],
	["crimson", "Night"],
	["emerald", "Pine"],
	["violet", "Echo"],
]
const FRAME_PRESETS: Array[Array] = [
	["default", "Classic White", Color("#FFFFFF")],
	["silver", "Steel Ring", Color("#C7CEDE")],
	["gold", "Signal Gold", Color("#F5B82E")],
	["cyan", "Cyber Cyan", Color("#00A8E8")],
	["crimson", "Alert Pink", Color("#FF6B7A")],
	["violet", "Pulse Violet", Color("#7B5CE6")],
]
const BG_PRESETS: Array[Array] = [
	["default", "Slate Haze", Color("#2C354D")],
	["pine", "Timberline", Color("#223832")],
	["dusk", "Twilight", Color("#3B2D4E")],
	["amber_sky", "Sodium Dusk", Color("#4E352B")],
	["midnight", "Midnight", Color("#161B2E")],
]


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.SURFACE_WHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_col := VBoxContainer.new()
	root_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 0)
	add_child(root_col)

	# Banner + Back + Done Header
	_banner = ColorRect.new()
	_banner.color = Color("#2C354D")
	_banner.custom_minimum_size = Vector2(0, 210)
	root_col.add_child(_banner)

	var safe := SafeAreaContainer.new()
	safe.respect_bottom = false
	safe.extra_top_padding = 12
	safe.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.add_child(safe)

	var top_pad := MarginContainer.new()
	top_pad.add_theme_constant_override("margin_left", 12)
	top_pad.add_theme_constant_override("margin_right", 14)
	safe.add_child(top_pad)

	var top_row := HBoxContainer.new()
	top_pad.add_child(top_row)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(48, 48)
	back_btn.flat = true
	back_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back_btn.pressed.connect(_close)
	top_row.add_child(back_btn)

	var back_ico := NightwireIcon.new()
	back_ico.icon_kind = NightwireIcon.IconKind.BACK
	back_ico.icon_color = NightwirePalette.TEXT_WHITE
	back_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.add_child(back_ico)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(sp)

	var done_btn := Button.new()
	done_btn.text = "Done"
	done_btn.custom_minimum_size = Vector2(88, 48)
	var dst := StyleBoxFlat.new()
	dst.bg_color = NightwirePalette.SURFACE_WHITE
	dst.set_corner_radius_all(17)
	done_btn.add_theme_stylebox_override("normal", dst)
	done_btn.add_theme_stylebox_override("hover", dst)
	done_btn.add_theme_stylebox_override("pressed", dst)
	done_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	done_btn.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	done_btn.add_theme_font_size_override("font_size", 14)
	done_btn.pressed.connect(_close)
	top_row.add_child(done_btn)

	# Slanted Sheet Header with straddling avatar + name
	var sheet_hdr := Control.new()
	sheet_hdr.custom_minimum_size = Vector2(0, 74)
	root_col.add_child(sheet_hdr)

	var slant := SlantedPanel.new()
	slant.fill_color = NightwirePalette.SURFACE_WHITE
	slant.slant_height = 20.0
	slant.slant_up_right = true
	slant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slant.offset_top = -20
	sheet_hdr.add_child(slant)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 104.0
	_avatar.ring_width = 5.0
	_avatar.position = Vector2(20, -58)
	sheet_hdr.add_child(_avatar)

	_name_label = Label.new()
	_name_label.position = Vector2(140, 12)
	_name_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_name_label.add_theme_font_size_override("font_size", 17)
	sheet_hdr.add_child(_name_label)

	# 4 Tab Pills
	var tab_pad := MarginContainer.new()
	tab_pad.add_theme_constant_override("margin_left", 14)
	tab_pad.add_theme_constant_override("margin_right", 14)
	tab_pad.add_theme_constant_override("margin_top", 8)
	tab_pad.add_theme_constant_override("margin_bottom", 8)
	root_col.add_child(tab_pad)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 6)
	tab_pad.add_child(tab_row)

	for i in TAB_NAMES.size():
		var tb := Button.new()
		tb.text = TAB_NAMES[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 48)
		tb.add_theme_font_size_override("font_size", 13)
		tb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var idx: int = i
		tb.pressed.connect(func() -> void: _select_tab(idx))
		tab_row.add_child(tb)
		_tab_buttons.append(tb)

	# Scrollable Tab Content
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(scroll)

	var c_pad := MarginContainer.new()
	c_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_pad.add_theme_constant_override("margin_left", 18)
	c_pad.add_theme_constant_override("margin_right", 18)
	c_pad.add_theme_constant_override("margin_top", 6)
	c_pad.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(c_pad)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 10)
	c_pad.add_child(_content_box)

	_build_edit_modal()


func open_customize() -> void:
	_active_tab = 0
	visible = true
	_refresh_preview()
	_render_tabs()
	_render_tab_content()


func _close() -> void:
	visible = false
	closed.emit()


func _select_tab(idx: int) -> void:
	_active_tab = idx
	_render_tabs()
	_render_tab_content()


func _refresh_preview() -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var dname := str(prof.get("display_name", "Investigator"))
	var pid := str(prof.get("player_id", "local"))
	_name_label.text = dname
	_avatar.ring_color = PlayerProfileScreen._frame_color_for(str(prof.get("frame_id", "default")))
	_banner.color = PlayerProfileScreen._bg_color_for(str(prof.get("background_id", "default")))
	_avatar.configure(dname, "", PlayerProfileScreen._avatar_seed_for(prof, pid))


func _render_tabs() -> void:
	for i in _tab_buttons.size():
		var active := i == _active_tab
		var st := StyleBoxFlat.new()
		st.bg_color = NightwirePalette.SURFACE_WHITE if active else Color("#F3F4F8")
		st.border_color = NightwirePalette.DIVIDER_LIGHT if active else Color.TRANSPARENT
		st.set_border_width_all(1)
		st.set_corner_radius_all(12)
		_tab_buttons[i].add_theme_stylebox_override("normal", st)
		_tab_buttons[i].add_theme_stylebox_override("hover", st)
		_tab_buttons[i].add_theme_stylebox_override("pressed", st)
		_tab_buttons[i].add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY if active else NightwirePalette.TEXT_DARK_SECONDARY)


func _render_tab_content() -> void:
	for c in _content_box.get_children():
		c.queue_free()

	var prof: Dictionary = SaveManager.get_player_profile()
	match _active_tab:
		0:
			var bio: Dictionary = prof.get("bio", {})
			for item in BIO_FIELDS:
				var key_name: String = str(item[0])
				var lbl_txt: String = str(item[1])
				var cur_val := str(prof.get("display_name", "Investigator")) if key_name == "display_name" else str(bio.get(key_name, ""))

				var btn := Button.new()
				btn.flat = true
				btn.custom_minimum_size = Vector2(0, 48)
				btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
				btn.pressed.connect(func() -> void: _open_edit_field(key_name, lbl_txt, cur_val))
				_content_box.add_child(btn)

				var row := HBoxContainer.new()
				row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(row)

				var text_col := VBoxContainer.new()
				text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(text_col)

				var kl := Label.new()
				kl.text = lbl_txt
				kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				kl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
				kl.add_theme_font_size_override("font_size", 14)
				text_col.add_child(kl)

				var vl := Label.new()
				vl.text = cur_val if not cur_val.is_empty() else "..."
				vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				vl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
				vl.add_theme_font_size_override("font_size", 13)
				text_col.add_child(vl)

				var ico := NightwireIcon.new()
				ico.icon_kind = NightwireIcon.IconKind.EDIT
				ico.icon_color = NightwirePalette.TEXT_DARK_SECONDARY
				ico.custom_minimum_size = Vector2(18, 18)
				ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(ico)

				var div := ColorRect.new()
				div.color = NightwirePalette.DIVIDER_LIGHT
				div.custom_minimum_size = Vector2(0, 1)
				_content_box.add_child(div)
		1:
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_content_box.add_child(grid)
			var cur_av := str(prof.get("avatar_id", "default"))
			for p in AVATAR_PRESETS:
				var aid: String = str(p[0])
				var title: String = str(p[1])
				var tile := _make_choice_tile(cur_av == aid, title, func() -> void:
					SaveManager.update_player_profile({"avatar_id": aid})
					_refresh_preview()
					_render_tab_content()
				)
				var av := AvatarView.new()
				av.avatar_diameter = 56.0
				av.mouse_filter = Control.MOUSE_FILTER_IGNORE
				av.configure(str(prof.get("display_name", "Investigator")), "", aid)
				var slot_a: CenterContainer = tile.get_meta("slot_box") as CenterContainer
				slot_a.add_child(av)
				grid.add_child(tile)
		2:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_content_box.add_child(grid)
			var cur_fr := str(prof.get("frame_id", "default"))
			for p in FRAME_PRESETS:
				var fid: String = str(p[0])
				var title: String = str(p[1])
				var col: Color = p[2]
				var tile := _make_choice_tile(cur_fr == fid, title, func() -> void:
					SaveManager.update_player_profile({"frame_id": fid})
					_refresh_preview()
					_render_tab_content()
				)
				var ring := AvatarView.new()
				ring.avatar_diameter = 56.0
				ring.ring_width = 5.0
				ring.ring_color = col
				ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ring.configure("NW", "", "frame_" + fid)
				var slot_f: CenterContainer = tile.get_meta("slot_box") as CenterContainer
				slot_f.add_child(ring)
				grid.add_child(tile)
		3:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 12)
			_content_box.add_child(grid)
			var cur_bg := str(prof.get("background_id", "default"))
			for p in BG_PRESETS:
				var bid: String = str(p[0])
				var title: String = str(p[1])
				var col: Color = p[2]
				var tile := _make_choice_tile(cur_bg == bid, title, func() -> void:
					SaveManager.update_player_profile({"background_id": bid})
					_refresh_preview()
					_render_tab_content()
				)
				var sw := ColorRect.new()
				sw.color = col
				sw.custom_minimum_size = Vector2(120, 56)
				sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var slot_b: CenterContainer = tile.get_meta("slot_box") as CenterContainer
				slot_b.add_child(sw)
				grid.add_child(tile)


func _make_choice_tile(selected: bool, caption: String, cb: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1E2231") if _active_tab == 2 else Color("#F5F6F8")
	st.border_color = NightwirePalette.ACCENT_CYAN_TOGGLE if selected else NightwirePalette.DIVIDER_LIGHT
	st.set_border_width_all(2 if selected else 1)
	st.set_corner_radius_all(12)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)

	var btn := Button.new()
	btn.flat = true
	btn.custom_minimum_size = Vector2(0, 96)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.pressed.connect(cb)
	panel.add_child(btn)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	btn.add_child(col)

	var slot := CenterContainer.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(slot)
	panel.set_meta("slot_box", slot)

	var lbl := Label.new()
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE if _active_tab == 2 else NightwirePalette.TEXT_DARK_PRIMARY)
	lbl.add_theme_font_size_override("font_size", 12)
	col.add_child(lbl)

	return panel


func _build_edit_modal() -> void:
	_edit_overlay = ColorRect.new()
	_edit_overlay.visible = false
	_edit_overlay.color = Color(0.0, 0.0, 0.0, 0.65)
	_edit_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_edit_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(310, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.SURFACE_WHITE
	st.set_corner_radius_all(16)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	_edit_title = Label.new()
	_edit_title.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_edit_title.add_theme_font_size_override("font_size", 16)
	col.add_child(_edit_title)

	_edit_input = LineEdit.new()
	_edit_input.custom_minimum_size = Vector2(0, 48)
	col.add_child(_edit_input)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 10)
	col.add_child(btns)

	var cancel_b := Button.new()
	cancel_b.text = "Cancel"
	cancel_b.custom_minimum_size = Vector2(88, 48)
	cancel_b.pressed.connect(func() -> void: _edit_overlay.visible = false)
	btns.add_child(cancel_b)

	var save_b := Button.new()
	save_b.text = "Save"
	save_b.custom_minimum_size = Vector2(88, 48)
	save_b.pressed.connect(_commit_edit_field)
	btns.add_child(save_b)


func _open_edit_field(key_name: String, title: String, cur_val: String) -> void:
	_editing_key = key_name
	_edit_title.text = title
	_edit_input.text = cur_val
	_edit_overlay.visible = true
	_edit_input.grab_focus()


func _commit_edit_field() -> void:
	var val := _edit_input.text.strip_edges()
	_edit_overlay.visible = false
	if _editing_key == "display_name":
		if not val.is_empty():
			SaveManager.update_player_profile({"display_name": val})
	else:
		var prof: Dictionary = SaveManager.get_player_profile()
		var bio: Dictionary = prof.get("bio", {}).duplicate(true)
		bio[_editing_key] = val
		SaveManager.update_player_profile({"bio": bio})
	_refresh_preview()
	_render_tab_content()
