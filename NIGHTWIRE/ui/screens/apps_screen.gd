class_name AppsScreen
extends Control
## Apps tab matching Video 3 (00:38-00:49) with 4-column grid, dashed empty slots,
## and reusable Case Board / Evidence inspector for unlocked episode investigation apps.

signal settings_requested
signal coming_soon_requested(message: String)

var _grid: GridContainer
var _evidence_modal: Control
var _evidence_list: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.BG_DARK_HEADER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_col := VBoxContainer.new()
	root_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 0)
	add_child(root_col)

	var header_safe := SafeAreaContainer.new()
	header_safe.respect_bottom = false
	header_safe.extra_top_padding = 28
	root_col.add_child(header_safe)

	var header_pad := MarginContainer.new()
	header_pad.custom_minimum_size = Vector2(0, 86)
	header_pad.add_theme_constant_override("margin_left", 16)
	header_pad.add_theme_constant_override("margin_right", 16)
	header_pad.add_theme_constant_override("margin_bottom", 14)
	header_safe.add_child(header_pad)

	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_pad.add_child(header_row)

	var settings_btn := Button.new()
	settings_btn.custom_minimum_size = Vector2(44, 44)
	settings_btn.flat = true
	settings_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	settings_btn.pressed.connect(func() -> void: settings_requested.emit())
	header_row.add_child(settings_btn)

	var sliders_ico := NightwireIcon.new()
	sliders_ico.icon_kind = NightwireIcon.IconKind.SLIDERS
	sliders_ico.icon_color = NightwirePalette.TEXT_WHITE
	sliders_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sliders_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_btn.add_child(sliders_ico)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 2)
	header_row.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.text = "Apps"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Your apps & tools"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	sub_lbl.add_theme_font_size_override("font_size", 12)
	title_col.add_child(sub_lbl)

	var spacer_r := Control.new()
	spacer_r.custom_minimum_size = Vector2(44, 44)
	header_row.add_child(spacer_r)

	# Slanted White Sheet
	var sheet := SlantedPanel.new()
	sheet.fill_color = NightwirePalette.SURFACE_WHITE
	sheet.slant_height = 18.0
	sheet.slant_up_right = true
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(sheet)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 28
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 24)
	pad.add_theme_constant_override("margin_right", 24)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 32)
	scroll.add_child(pad)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 20)
	pad.add_child(col)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	col.add_child(_grid)

	var helper_lbl := Label.new()
	helper_lbl.text = "These apps are currently available to you. You will unlock more apps over the course of your adventure."
	helper_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	helper_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	helper_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	helper_lbl.add_theme_font_size_override("font_size", 13)
	col.add_child(helper_lbl)

	_build_evidence_modal()
	EventBus.episode_ready.connect(_on_refresh)
	EventBus.runtime_updated.connect(_on_refresh)
	EventBus.evidence_unlocked.connect(_on_ev_unlocked)
	refresh_apps()


func _on_refresh(_a = null, _b = null, _c = null) -> void:
	refresh_apps()


func _on_ev_unlocked(_id: String, _data: Dictionary) -> void:
	if _evidence_modal.visible:
		_refresh_evidence_list()


func refresh_apps() -> void:
	if not is_instance_valid(_grid):
		return
	for c in _grid.get_children():
		c.queue_free()

	var app_defs: Dictionary = EpisodeRuntime.get_apps_definitions()
	var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
	var unlocked: Array = snap.get("unlocked_apps", [])

	var shown_count := 0
	for aid in app_defs.keys():
		var def: Dictionary = app_defs[aid]
		if not bool(def.get("initially_unlocked", false)) and not unlocked.has(aid):
			continue
		shown_count += 1
		var title := str(def.get("title", aid))
		var app_type := str(def.get("app_type", "evidence"))
		_grid.add_child(_build_app_tile(title, app_type))

	# Fill remaining 8 slots with clean dashed/outline placeholder slots matching Video 3
	var total_slots := maxi(8, shown_count)
	for _i in range(shown_count, total_slots):
		_grid.add_child(_build_empty_slot())


func _build_app_tile(title: String, app_type: String) -> Control:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)

	var tile := Button.new()
	tile.custom_minimum_size = Vector2(68, 68)
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.ACCENT_CALL_ACCEPT if app_type == "phone" else NightwirePalette.BG_DARK_HEADER
	st.set_corner_radius_all(16)
	tile.add_theme_stylebox_override("normal", st)
	tile.add_theme_stylebox_override("hover", st)
	tile.add_theme_stylebox_override("pressed", st)
	tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tile.pressed.connect(func() -> void: _on_app_tapped(app_type))
	col.add_child(tile)

	var ico := NightwireIcon.new()
	ico.icon_kind = NightwireIcon.IconKind.PHONE if app_type == "phone" else NightwireIcon.IconKind.APPS_TAB
	ico.icon_color = NightwirePalette.TEXT_WHITE
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(ico)

	var lbl := Label.new()
	lbl.text = title
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	lbl.add_theme_font_size_override("font_size", 11)
	col.add_child(lbl)

	return col


func _build_empty_slot() -> Control:
	var wrap := VBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	var box := Panel.new()
	box.custom_minimum_size = Vector2(68, 68)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#FAFAFC")
	st.border_color = Color("#D6DAE4")
	st.set_border_width_all(2)
	st.set_corner_radius_all(16)
	box.add_theme_stylebox_override("panel", st)
	wrap.add_child(box)
	var spacer := Label.new()
	spacer.text = ""
	spacer.add_theme_font_size_override("font_size", 11)
	wrap.add_child(spacer)
	return wrap


func _on_app_tapped(app_type: String) -> void:
	if app_type == "evidence":
		_refresh_evidence_list()
		_evidence_modal.visible = true
	else:
		coming_soon_requested.emit("Coming soon")


func _build_evidence_modal() -> void:
	_evidence_modal = ColorRect.new()
	_evidence_modal.visible = false
	_evidence_modal.color = NightwirePalette.BG_DARK_CANVAS
	_evidence_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_evidence_modal)

	var root_col := VBoxContainer.new()
	root_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 0)
	_evidence_modal.add_child(root_col)

	var h_safe := SafeAreaContainer.new()
	h_safe.respect_bottom = false
	h_safe.extra_top_padding = 24
	root_col.add_child(h_safe)

	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 12)
	h_pad.add_theme_constant_override("margin_right", 16)
	h_pad.add_theme_constant_override("margin_bottom", 12)
	h_safe.add_child(h_pad)

	var h_row := HBoxContainer.new()
	h_pad.add_child(h_row)

	var back := Button.new()
	back.custom_minimum_size = Vector2(44, 44)
	back.flat = true
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(func() -> void: _evidence_modal.visible = false)
	h_row.add_child(back)

	var back_ico := NightwireIcon.new()
	back_ico.icon_kind = NightwireIcon.IconKind.BACK
	back_ico.icon_color = NightwirePalette.TEXT_WHITE
	back_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(back_ico)

	var title := Label.new()
	title.text = "Case Board"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	title.add_theme_font_size_override("font_size", 20)
	h_row.add_child(title)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(44, 44)
	h_row.add_child(sp)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(scroll)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(pad)

	_evidence_list = VBoxContainer.new()
	_evidence_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_evidence_list.add_theme_constant_override("separation", 12)
	pad.add_child(_evidence_list)


func _refresh_evidence_list() -> void:
	for c in _evidence_list.get_children():
		c.queue_free()

	var defs: Dictionary = EpisodeRuntime.get_evidence_definitions()
	var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
	var collected: Array = snap.get("evidence", [])
	var manifest: Dictionary = EpisodeRuntime.get_manifest()
	var ep_id := str(manifest.get("episode_id", ""))
	var ver := str(manifest.get("version", ""))

	if collected.is_empty():
		var empty := Label.new()
		empty.text = "No clues collected yet. Continue your investigation in Messenger."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		empty.add_theme_font_size_override("font_size", 14)
		_evidence_list.add_child(empty)
		return

	for eid in collected:
		var def: Dictionary = defs.get(eid, {})
		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = NightwirePalette.SURFACE_INCOMING_BUBBLE
		st.set_corner_radius_all(14)
		st.content_margin_left = 14
		st.content_margin_right = 14
		st.content_margin_top = 12
		st.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", st)
		_evidence_list.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)

		var t := Label.new()
		t.text = str(def.get("title", eid))
		t.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
		t.add_theme_font_size_override("font_size", 16)
		v.add_child(t)

		var s := Label.new()
		s.text = str(def.get("summary", ""))
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		s.add_theme_font_size_override("font_size", 13)
		v.add_child(s)

		var mid := str(def.get("media_id", ""))
		if not mid.is_empty():
			var mpath := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, mid)
			if not mpath.is_empty() and FileAccess.file_exists(mpath):
				var img := Image.load_from_file(mpath)
				if img != null and not img.is_empty():
					var tex := TextureRect.new()
					tex.texture = ImageTexture.create_from_image(img)
					tex.custom_minimum_size = Vector2(0, 140)
					tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					v.add_child(tex)
