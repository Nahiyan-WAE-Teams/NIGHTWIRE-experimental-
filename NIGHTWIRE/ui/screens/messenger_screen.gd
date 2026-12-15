class_name MessengerScreen
extends Control
## Messenger Home ("Chat" tab) matching Videos 2, 3, 4, and 5.

signal chat_selected(chat_id: String)
signal settings_requested
signal coming_soon_requested

var _list_box: VBoxContainer
var _empty_label: Label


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

	# Dark Navy Header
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
	settings_btn.custom_minimum_size = Vector2(48, 48)
	settings_btn.flat = true
	settings_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	settings_btn.pressed.connect(func() -> void: settings_requested.emit())
	header_row.add_child(settings_btn)

	var sliders_icon := NightwireIcon.new()
	sliders_icon.icon_kind = NightwireIcon.IconKind.SLIDERS
	sliders_icon.icon_color = NightwirePalette.TEXT_WHITE
	sliders_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sliders_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_btn.add_child(sliders_icon)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 2)
	header_row.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.text = "Messenger"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Your Chats & Stories"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	sub_lbl.add_theme_font_size_override("font_size", 12)
	title_col.add_child(sub_lbl)

	var orbit_btn := Button.new()
	orbit_btn.custom_minimum_size = Vector2(48, 48)
	orbit_btn.flat = true
	orbit_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	orbit_btn.pressed.connect(func() -> void: coming_soon_requested.emit())
	header_row.add_child(orbit_btn)

	var orbit_icon := NightwireIcon.new()
	orbit_icon.icon_kind = NightwireIcon.IconKind.ORBIT
	orbit_icon.icon_color = NightwirePalette.TEXT_WHITE
	orbit_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orbit_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orbit_btn.add_child(orbit_icon)

	# Straight White Chat List Sheet
	var sheet := Panel.new()
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sheet_style := StyleBoxFlat.new()
	sheet_style.bg_color = NightwirePalette.SURFACE_WHITE
	sheet_style.shadow_color = Color(0.0, 0.0, 0.0, 0.10)
	sheet_style.shadow_size = 6
	sheet_style.shadow_offset = Vector2(0, -3)
	sheet.add_theme_stylebox_override("panel", sheet_style)
	root_col.add_child(sheet)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 24
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(scroll)

	var list_pad := MarginContainer.new()
	list_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pad.add_theme_constant_override("margin_left", 16)
	list_pad.add_theme_constant_override("margin_right", 16)
	list_pad.add_theme_constant_override("margin_top", 6)
	list_pad.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(list_pad)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	list_pad.add_child(_list_box)

	_empty_label = Label.new()
	_empty_label.text = "No active conversations yet."
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_empty_label.add_theme_font_size_override("font_size", 14)
	_empty_label.visible = false
	_list_box.add_child(_empty_label)

	EventBus.episode_ready.connect(_on_refresh_signal)
	EventBus.runtime_updated.connect(_on_refresh_signal)
	EventBus.message_delivered.connect(_on_message_delivered)
	refresh_chats()


func _on_refresh_signal(_a = null, _b = null, _c = null) -> void:
	refresh_chats()


func _on_message_delivered(_chat_id: String, _msg: Dictionary) -> void:
	refresh_chats()


func refresh_chats() -> void:
	if not is_instance_valid(_list_box):
		return
	for child in _list_box.get_children():
		if child != _empty_label:
			child.queue_free()

	var chats: Array[Dictionary] = EpisodeRuntime.get_visible_chats()
	_empty_label.visible = chats.is_empty()
	if chats.is_empty():
		return

	var manifest: Dictionary = EpisodeRuntime.get_manifest()
	var ep_id := str(manifest.get("episode_id", ""))
	var ver := str(manifest.get("version", ""))

	for chat in chats:
		var cid := str(chat.get("id", ""))
		var title := str(chat.get("title", cid))
		var parts: Array = chat.get("participant_ids", [])
		if str(chat.get("type", "direct")) == "direct" and not parts.is_empty():
			title = EpisodeRuntime.resolve_character_display_name(str(parts[0]))

		var msgs: Array = chat.get("messages", [])
		var unread := int(chat.get("unread_count", 0))
		var preview := str(chat.get("initial_subtitle", "New chat request"))
		var ts := ""
		if not msgs.is_empty():
			var last_msg: Dictionary = msgs[msgs.size() - 1]
			ts = str(last_msg.get("timestamp", ""))
			if unread > 0 and msgs.size() == 1:
				preview = str(chat.get("initial_subtitle", str(last_msg.get("text", ""))))
				ts = ""
			else:
				preview = str(last_msg.get("text", ""))

		var av_media := str(chat.get("avatar_media_id", ""))
		var av_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, av_media)

		var row_btn := Button.new()
		row_btn.flat = true
		row_btn.custom_minimum_size = Vector2(0, 74)
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hover_st := StyleBoxFlat.new()
		hover_st.bg_color = Color("#F5F6FA")
		hover_st.set_corner_radius_all(12)
		row_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		row_btn.add_theme_stylebox_override("hover", hover_st)
		row_btn.add_theme_stylebox_override("pressed", hover_st)
		row_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		row_btn.pressed.connect(func() -> void: chat_selected.emit(cid))
		_list_box.add_child(row_btn)

		var row_hbox := HBoxContainer.new()
		row_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_theme_constant_override("separation", 14)
		row_btn.add_child(row_hbox)

		var avatar := AvatarView.new()
		avatar.avatar_diameter = 52.0
		avatar.show_online_dot = bool(chat.get("is_online", false))
		avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar.configure(title, av_path, cid)
		row_hbox.add_child(avatar)

		var mid_col := VBoxContainer.new()
		mid_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_col.alignment = BoxContainer.ALIGNMENT_CENTER
		mid_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_col.add_theme_constant_override("separation", 3)
		row_hbox.add_child(mid_col)

		var name_lbl := Label.new()
		name_lbl.text = title
		name_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_col.add_child(name_lbl)

		var prev_lbl := Label.new()
		prev_lbl.text = preview
		prev_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		prev_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
		prev_lbl.add_theme_font_size_override("font_size", 14)
		prev_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_col.add_child(prev_lbl)

		var right_col := VBoxContainer.new()
		right_col.alignment = BoxContainer.ALIGNMENT_CENTER
		right_col.custom_minimum_size = Vector2(54, 0)
		right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right_col.add_theme_constant_override("separation", 6)
		row_hbox.add_child(right_col)

		if unread > 0:
			var dot_holder := HBoxContainer.new()
			dot_holder.alignment = BoxContainer.ALIGNMENT_END
			dot_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			right_col.add_child(dot_holder)
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(10, 10)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dst := StyleBoxFlat.new()
			dst.bg_color = NightwirePalette.ACCENT_UNREAD_PINK
			dst.set_corner_radius_all(5)
			dot.add_theme_stylebox_override("panel", dst)
			dot_holder.add_child(dot)

		if not ts.is_empty():
			var ts_lbl := Label.new()
			ts_lbl.text = ts
			ts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ts_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
			ts_lbl.add_theme_font_size_override("font_size", 12)
			ts_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			right_col.add_child(ts_lbl)
