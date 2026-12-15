class_name ChatScreen
extends Control
## DM / Group Chat screen matching Videos 1, 2, and 4.

signal back_requested
signal profile_requested(character_id: String)

var _chat_id: String = ""
var _primary_char_id: String = ""
var _title_label: Label
var _status_label: Label
var _scroll: ScrollContainer
var _messages_box: VBoxContainer
var _typing_row: HBoxContainer
var _typing_avatar: AvatarView
var _typing_dots: Control
var _input_prompt_label: Label
var _send_icon: NightwireIcon
var _choice_drawer: ChoiceDrawer
var _puzzle_overlay: Control
var _puzzle_title: Label
var _puzzle_digits_label: Label
var _puzzle_status_label: Label
var _active_puzzle_id: String = ""
var _puzzle_code_input: String = ""
var _puzzle_max_digits: int = 4
var _last_seen_msg_count: Dictionary = {}


class TypingDotsIndicator extends Control:
	var _t: float = 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(44, 20)

	func _process(delta: float) -> void:
		if visible:
			_t += delta * 5.0
			queue_redraw()

	func _draw() -> void:
		var cy := size.y * 0.5
		for i in 3:
			var phase := _t - float(i) * 0.9
			var offset_y := -absf(sin(phase)) * 4.5
			var x := 10.0 + float(i) * 12.0
			draw_circle(Vector2(x, cy + offset_y), 3.3, Color("#FFFFFF"))


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.BG_DARK_CANVAS
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_col := VBoxContainer.new()
	root_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_col.add_theme_constant_override("separation", 0)
	add_child(root_col)

	# Dark Header (PanelContainer automatically expands vertically for Android status bar inset)
	var header_bg := PanelContainer.new()
	var hbg_st := StyleBoxFlat.new()
	hbg_st.bg_color = NightwirePalette.BG_DARK_HEADER
	header_bg.add_theme_stylebox_override("panel", hbg_st)
	header_bg.custom_minimum_size = Vector2(0, 96)
	root_col.add_child(header_bg)

	var header_safe := SafeAreaContainer.new()
	header_safe.respect_bottom = false
	header_safe.extra_top_padding = 28
	header_bg.add_child(header_safe)

	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 10)
	h_pad.add_theme_constant_override("margin_right", 14)
	h_pad.add_theme_constant_override("margin_bottom", 8)
	header_safe.add_child(h_pad)

	var h_row := HBoxContainer.new()
	h_row.alignment = BoxContainer.ALIGNMENT_CENTER
	h_pad.add_child(h_row)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(48, 48)
	back_btn.flat = true
	back_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	h_row.add_child(back_btn)

	var back_icon := NightwireIcon.new()
	back_icon.icon_kind = NightwireIcon.IconKind.BACK
	back_icon.icon_color = NightwirePalette.TEXT_WHITE
	back_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.add_child(back_icon)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 1)
	h_row.add_child(title_col)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_title_label.add_theme_font_size_override("font_size", 20)
	title_col.add_child(_title_label)

	_status_label = Label.new()
	_status_label.text = "online"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_status_label.add_theme_font_size_override("font_size", 12)
	title_col.add_child(_status_label)

	var prof_btn := Button.new()
	prof_btn.custom_minimum_size = Vector2(48, 48)
	prof_btn.flat = true
	prof_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	prof_btn.pressed.connect(_on_profile_pressed)
	h_row.add_child(prof_btn)

	var prof_icon := NightwireIcon.new()
	prof_icon.icon_kind = NightwireIcon.IconKind.PROFILE
	prof_icon.icon_color = NightwirePalette.TEXT_WHITE
	prof_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_btn.add_child(prof_icon)

	# Scrollable Messages Canvas
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_col.add_child(_scroll)

	var m_pad := MarginContainer.new()
	m_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_pad.add_theme_constant_override("margin_left", 14)
	m_pad.add_theme_constant_override("margin_right", 14)
	m_pad.add_theme_constant_override("margin_top", 14)
	m_pad.add_theme_constant_override("margin_bottom", 14)
	_scroll.add_child(m_pad)

	var col_wrap := VBoxContainer.new()
	col_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_wrap.add_theme_constant_override("separation", 8)
	m_pad.add_child(col_wrap)

	_messages_box = VBoxContainer.new()
	_messages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages_box.add_theme_constant_override("separation", 6)
	col_wrap.add_child(_messages_box)

	# Inline typing indicator row (bottom of message feed)
	_typing_row = HBoxContainer.new()
	_typing_row.visible = false
	_typing_row.add_theme_constant_override("separation", 8)
	col_wrap.add_child(_typing_row)

	_typing_avatar = AvatarView.new()
	_typing_avatar.avatar_diameter = 34.0
	_typing_row.add_child(_typing_avatar)

	var typing_bubble := PanelContainer.new()
	var t_st := StyleBoxFlat.new()
	t_st.bg_color = NightwirePalette.SURFACE_INCOMING_BUBBLE
	t_st.set_corner_radius_all(14)
	t_st.content_margin_left = 10
	t_st.content_margin_right = 10
	t_st.content_margin_top = 8
	t_st.content_margin_bottom = 8
	typing_bubble.add_theme_stylebox_override("panel", t_st)
	_typing_row.add_child(typing_bubble)

	_typing_dots = TypingDotsIndicator.new()
	typing_bubble.add_child(_typing_dots)

	# Slanted White Composer Footer
	var footer_slant := SlantedPanel.new()
	footer_slant.fill_color = NightwirePalette.SURFACE_WHITE
	footer_slant.slant_height = 14.0
	footer_slant.slant_up_right = true
	footer_slant.custom_minimum_size = Vector2(0, 74)
	footer_slant.gui_input.connect(_on_footer_gui_input)
	root_col.add_child(footer_slant)

	var footer_safe := SafeAreaContainer.new()
	footer_safe.respect_top = false
	footer_safe.extra_bottom_padding = 8
	footer_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	footer_slant.add_child(footer_safe)
	footer_safe.minimum_size_changed.connect(func() -> void:
		footer_slant.custom_minimum_size.y = maxf(74.0, footer_safe.get_combined_minimum_size().y)
	)

	var f_pad := MarginContainer.new()
	f_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_pad.add_theme_constant_override("margin_left", 22)
	f_pad.add_theme_constant_override("margin_right", 18)
	f_pad.add_theme_constant_override("margin_top", 20)
	f_pad.add_theme_constant_override("margin_bottom", 8)
	footer_safe.add_child(f_pad)

	var f_row := HBoxContainer.new()
	f_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_row.alignment = BoxContainer.ALIGNMENT_CENTER
	f_pad.add_child(f_row)

	_input_prompt_label = Label.new()
	_input_prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_prompt_label.text = ""
	_input_prompt_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_input_prompt_label.add_theme_font_size_override("font_size", 15)
	_input_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_row.add_child(_input_prompt_label)

	_send_icon = NightwireIcon.new()
	_send_icon.icon_kind = NightwireIcon.IconKind.SEND
	_send_icon.icon_color = Color("#B0B6C6")
	_send_icon.custom_minimum_size = Vector2(24, 24)
	_send_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_row.add_child(_send_icon)

	# Choice Drawer Overlay
	_choice_drawer = ChoiceDrawer.new()
	_choice_drawer.choice_selected.connect(_on_choice_selected)
	add_child(_choice_drawer)

	# Code Decryptor / Keypad Modal (for puzzle_gate nodes)
	_build_puzzle_modal()

	EventBus.message_delivered.connect(_on_message_delivered)
	EventBus.typing_state_changed.connect(_on_typing_changed)
	EventBus.choices_available.connect(_on_choices_available)
	EventBus.runtime_updated.connect(_on_runtime_updated)
	EventBus.puzzle_requested.connect(_on_puzzle_requested)


func open_chat(chat_id: String) -> void:
	_chat_id = chat_id
	_typing_row.visible = false
	visible = true
	EpisodeRuntime.mark_chat_read(chat_id)
	_refresh_chat()


func _on_message_delivered(cid: String, _msg: Dictionary) -> void:
	if visible and cid == _chat_id:
		EpisodeRuntime.mark_chat_read(cid)
		_refresh_chat()


func _on_runtime_updated(_snapshot: Dictionary) -> void:
	if visible and not _chat_id.is_empty():
		_refresh_chat()


func _on_choices_available(cid: String, _choices: Array) -> void:
	if visible and cid == _chat_id:
		_update_composer_state()


func _on_typing_changed(cid: String, char_id: String, is_typing: bool) -> void:
	if not visible or cid != _chat_id:
		return
	_typing_row.visible = is_typing
	if is_typing:
		var manifest: Dictionary = EpisodeRuntime.get_manifest()
		var ep_id := str(manifest.get("episode_id", ""))
		var ver := str(manifest.get("version", ""))
		var chars: Dictionary = EpisodeRuntime.get_characters()
		var ch_def: Dictionary = chars.get(char_id, {})
		var av_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, str(ch_def.get("avatar_media_id", "")))
		var cname := EpisodeRuntime.resolve_character_display_name(char_id)
		_typing_avatar.configure(cname, av_path, char_id)
		_update_composer_state()
		_scroll_to_bottom.call_deferred()


func _refresh_chat() -> void:
	if _chat_id.is_empty():
		return

	var chats: Dictionary = EpisodeRuntime.get_chats()
	var chat: Dictionary = chats.get(_chat_id, {})
	var ctype := str(chat.get("type", "direct"))
	var parts: Array = chat.get("participant_ids", [])
	_primary_char_id = str(parts[0]) if not parts.is_empty() else ""

	if ctype == "direct" and not _primary_char_id.is_empty():
		_title_label.text = EpisodeRuntime.resolve_character_display_name(_primary_char_id)
		_status_label.text = "online" if bool(chat.get("is_online", true)) else "offline"
	else:
		_title_label.text = str(chat.get("title", _chat_id))
		_status_label.text = "%d participants" % parts.size()

	for child in _messages_box.get_children():
		child.queue_free()

	var snapshot: Dictionary = EpisodeRuntime.get_state_snapshot()
	var histories: Dictionary = snapshot.get("chat_histories", {})
	var msgs: Array = histories.get(_chat_id, [])
	var manifest: Dictionary = EpisodeRuntime.get_manifest()
	var ep_id := str(manifest.get("episode_id", ""))
	var ver := str(manifest.get("version", ""))
	var chars: Dictionary = EpisodeRuntime.get_characters()

	var prev_seen := int(_last_seen_msg_count.get(_chat_id, msgs.size()))
	var inserted_new_divider := false

	for i in msgs.size():
		var msg: Dictionary = msgs[i]
		var sender_id := str(msg.get("sender_id", ""))
		var is_player := sender_id == "player"

		if not inserted_new_divider and i >= prev_seen and prev_seen > 0 and not is_player:
			inserted_new_divider = true
			_messages_box.add_child(_build_new_messages_divider())

		var is_last_in_group := true
		var is_first_in_group := true
		if i > 0:
			var prev_msg: Dictionary = msgs[i - 1]
			is_first_in_group = str(prev_msg.get("sender_id", "")) != sender_id
		if i < msgs.size() - 1:
			var next_msg: Dictionary = msgs[i + 1]
			is_last_in_group = str(next_msg.get("sender_id", "")) != sender_id

		if is_player:
			_messages_box.add_child(_build_outgoing_bubble(msg, is_last_in_group))
		else:
			var ch_def: Dictionary = chars.get(sender_id, {})
			var av_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, str(ch_def.get("avatar_media_id", "")))
			var cname := EpisodeRuntime.resolve_character_display_name(sender_id)
			var show_name := ctype == "group" and is_first_in_group
			_messages_box.add_child(_build_incoming_bubble(msg, cname, av_path, sender_id, is_last_in_group, show_name))

	_last_seen_msg_count[_chat_id] = msgs.size()
	_update_composer_state()
	_scroll_to_bottom.call_deferred()


func _build_new_messages_divider() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var icon := NightwireIcon.new()
	icon.icon_kind = NightwireIcon.IconKind.NEW_MESSAGES
	icon.icon_color = NightwirePalette.TEXT_MUTED_LIGHT
	icon.custom_minimum_size = Vector2(16, 16)
	row.add_child(icon)
	var lbl := Label.new()
	lbl.text = "NEW MESSAGES"
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	lbl.add_theme_font_size_override("font_size", 11)
	row.add_child(lbl)
	return row


func _build_incoming_bubble(msg: Dictionary, sender_name: String, av_path: String, seed_id: String, show_avatar_and_time: bool, show_sender_name: bool) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)

	var av_holder := Control.new()
	av_holder.custom_minimum_size = Vector2(36, 36)
	row.add_child(av_holder)
	if show_avatar_and_time:
		var av := AvatarView.new()
		av.avatar_diameter = 34.0
		av.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		av.offset_top = -34
		av.offset_right = 34
		av.configure(sender_name, av_path, seed_id)
		av_holder.add_child(av)

	var bubble := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.SURFACE_INCOMING_BUBBLE
	st.set_corner_radius_all(14)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	bubble.add_theme_stylebox_override("panel", st)
	row.add_child(bubble)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	bubble.add_child(inner)

	if show_sender_name:
		var s_lbl := Label.new()
		s_lbl.text = sender_name
		s_lbl.add_theme_color_override("font_color", NightwirePalette.ACCENT_CYAN_TOGGLE)
		s_lbl.add_theme_font_size_override("font_size", 12)
		inner.add_child(s_lbl)

	var mtype := str(msg.get("message_type", "text"))
	if mtype == "image":
		var tag := Label.new()
		tag.text = "[Photo Attachment]"
		tag.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		tag.add_theme_font_size_override("font_size", 12)
		inner.add_child(tag)
	elif mtype == "audio":
		var tag := Label.new()
		tag.text = "[Voice Message]"
		tag.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		tag.add_theme_font_size_override("font_size", 12)
		inner.add_child(tag)

	var lbl := Label.new()
	lbl.text = str(msg.get("text", ""))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Measure the text and size the bubble to its content, capped to the
	# available screen width so long messages wrap instead of stretching.
	var font := lbl.get_theme_font("font")
	var text_width := font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var max_text_width := maxf(80.0, get_viewport_rect().size.x * 0.62)
	lbl.custom_minimum_size = Vector2(minf(text_width, max_text_width), 0)
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	lbl.add_theme_font_size_override("font_size", 15)
	inner.add_child(lbl)

	if show_avatar_and_time:
		var ts_row := HBoxContainer.new()
		ts_row.add_theme_constant_override("separation", 8)
		col.add_child(ts_row)
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(38, 1)
		ts_row.add_child(sp)
		var ts := Label.new()
		ts.text = str(msg.get("timestamp", ""))
		ts.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		ts.add_theme_font_size_override("font_size", 10)
		ts_row.add_child(ts)

	return col


func _build_outgoing_bubble(msg: Dictionary, show_time: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)

	var bubble := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.SURFACE_OUTGOING_BUBBLE
	st.set_corner_radius_all(14)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	bubble.add_theme_stylebox_override("panel", st)
	row.add_child(bubble)

	var lbl := Label.new()
	lbl.text = str(msg.get("text", ""))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if lbl.text.length() > 30:
		lbl.custom_minimum_size = Vector2(280, 0)
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	lbl.add_theme_font_size_override("font_size", 15)
	bubble.add_child(lbl)

	if show_time:
		var ts := Label.new()
		ts.text = str(msg.get("timestamp", ""))
		ts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ts.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		ts.add_theme_font_size_override("font_size", 10)
		col.add_child(ts)

	return col


func _update_composer_state() -> void:
	var has_choices := false
	if not _typing_row.visible:
		var choices: Array[Dictionary] = EpisodeRuntime.get_available_choices()
		if not choices.is_empty():
			var matched_chat := EpisodeRuntime.get_current_choice_chat_id()
			has_choices = matched_chat.is_empty() or matched_chat == _chat_id

	_input_prompt_label.text = "Write message..." if has_choices else ""
	_send_icon.icon_color = NightwirePalette.TEXT_DARK_PRIMARY if has_choices else Color("#B0B6C6")


func _get_current_choice_chat_id() -> String:
	return EpisodeRuntime.get_current_choice_chat_id()


func _on_footer_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		tapped = st.pressed
	if not tapped or _typing_row.visible:
		return
	var choices: Array[Dictionary] = EpisodeRuntime.get_available_choices()
	if choices.is_empty():
		return
	var choice_chat := _get_current_choice_chat_id()
	if not choice_chat.is_empty() and choice_chat != _chat_id:
		return
	_choice_drawer.open_choices(choices)


func _on_choice_selected(choice_id: String) -> void:
	await EpisodeRuntime.submit_choice(choice_id)


func _on_profile_pressed() -> void:
	if not _primary_char_id.is_empty():
		profile_requested.emit(_primary_char_id)


func _scroll_to_bottom() -> void:
	if not is_instance_valid(_scroll):
		return
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		var vbar := _scroll.get_v_scroll_bar()
		_scroll.scroll_vertical = int(vbar.max_value)


func _build_puzzle_modal() -> void:
	_puzzle_overlay = ColorRect.new()
	_puzzle_overlay.visible = false
	_puzzle_overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	_puzzle_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_puzzle_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_puzzle_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.BG_DARK_HEADER
	st.set_corner_radius_all(18)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	_puzzle_title = Label.new()
	_puzzle_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_title.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_puzzle_title.add_theme_font_size_override("font_size", 18)
	col.add_child(_puzzle_title)

	_puzzle_digits_label = Label.new()
	_puzzle_digits_label.text = "_ _ _ _"
	_puzzle_digits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_digits_label.add_theme_color_override("font_color", NightwirePalette.ACCENT_CYAN_TOGGLE)
	_puzzle_digits_label.add_theme_font_size_override("font_size", 26)
	col.add_child(_puzzle_digits_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)

	for label in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = Vector2(78, 48)
		b.pressed.connect(func() -> void: _on_keypad_press(label))
		grid.add_child(b)

	_puzzle_status_label = Label.new()
	_puzzle_status_label.text = ""
	_puzzle_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_status_label.add_theme_color_override("font_color", NightwirePalette.ACCENT_UNREAD_PINK)
	_puzzle_status_label.add_theme_font_size_override("font_size", 12)
	col.add_child(_puzzle_status_label)


func _on_puzzle_requested(puzzle_id: String, puzzle_config: Dictionary) -> void:
	if str(puzzle_config.get("minigame_type", "")) != "code_decryptor":
		return
	_active_puzzle_id = puzzle_id
	_puzzle_code_input = ""
	_puzzle_max_digits = int(puzzle_config.get("config", {}).get("digits", 4))
	_puzzle_title.text = str(puzzle_config.get("title", "Decryptor"))
	_puzzle_status_label.text = ""
	_refresh_puzzle_display()
	_puzzle_overlay.visible = true


func _on_keypad_press(key: String) -> void:
	if key == "CLR":
		_puzzle_code_input = ""
		_puzzle_status_label.text = ""
		_refresh_puzzle_display()
		return
	if key == "OK":
		var res := await EpisodeRuntime.submit_puzzle_attempt(_active_puzzle_id, _puzzle_code_input)
		if res.get("solved", false):
			_puzzle_overlay.visible = false
		else:
			_puzzle_status_label.text = "Incorrect code"
			_puzzle_code_input = ""
			_refresh_puzzle_display()
		return
	if _puzzle_code_input.length() < _puzzle_max_digits:
		_puzzle_code_input += key
		_refresh_puzzle_display()


func _refresh_puzzle_display() -> void:
	var chars_arr: Array[String] = []
	for i in _puzzle_max_digits:
		if i < _puzzle_code_input.length():
			chars_arr.append(_puzzle_code_input.substr(i, 1))
		else:
			chars_arr.append("_")
	_puzzle_digits_label.text = " ".join(chars_arr)
