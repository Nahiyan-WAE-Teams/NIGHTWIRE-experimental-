class_name SettingsDrawer
extends Control
## Slide-out Settings & Progress side drawer matching Video 3 (00:04-00:08).

signal closed
signal reset_episode_requested
signal restart_story_requested
signal save_load_requested(message: String)
signal coming_soon_requested(message: String)

var _backdrop: ColorRect
var _drawer_wrap: Control
var _avatar: AvatarView
var _id_label: Label
var _subtitles_value: Label
var _quick_buttons: Array[Button] = []
var _quick_keys: Array[String] = [
	"notifications",
	"sound_enabled",
	"vibration_enabled",
	"subtitles_enabled",
	"achievement_notifications",
]
var _confirm_overlay: ColorRect
var _confirm_title: Label
var _confirm_body: Label
var _confirm_action_btn: Button
var _confirm_mode: String = ""


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.0, 0.0, 0.0, 0.58)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_drawer_wrap = Control.new()
	_drawer_wrap.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_drawer_wrap.anchor_right = 0.82
	_drawer_wrap.offset_right = 0.0
	add_child(_drawer_wrap)

	var drawer_bg := ColorRect.new()
	drawer_bg.color = NightwirePalette.BG_DRAWER_DARK
	drawer_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_wrap.add_child(drawer_bg)

	# Outside circular close button straddling right edge (Video 3 00:04)
	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(48, 48)
	close_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = 10
	close_btn.offset_top = 42
	close_btn.offset_right = 54
	close_btn.offset_bottom = 86
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color("#262B3A")
	cst.set_corner_radius_all(22)
	close_btn.add_theme_stylebox_override("normal", cst)
	close_btn.add_theme_stylebox_override("hover", cst)
	close_btn.add_theme_stylebox_override("pressed", cst)
	close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close_btn.pressed.connect(close_drawer)
	_drawer_wrap.add_child(close_btn)

	var close_icon := NightwireIcon.new()
	close_icon.icon_kind = NightwireIcon.IconKind.BACK
	close_icon.icon_color = NightwirePalette.TEXT_WHITE
	close_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_btn.add_child(close_icon)

	var safe := SafeAreaContainer.new()
	safe.extra_top_padding = 28
	safe.extra_bottom_padding = 16
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drawer_wrap.add_child(safe)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe.add_child(scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	scroll.add_child(col)

	# Player Identity Row
	var id_pad := MarginContainer.new()
	id_pad.add_theme_constant_override("margin_left", 18)
	id_pad.add_theme_constant_override("margin_right", 18)
	id_pad.add_theme_constant_override("margin_top", 8)
	id_pad.add_theme_constant_override("margin_bottom", 14)
	col.add_child(id_pad)

	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 12)
	id_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	id_pad.add_child(id_row)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 46.0
	_avatar.ring_color = NightwirePalette.SURFACE_WHITE
	_avatar.ring_width = 2.0
	id_row.add_child(_avatar)

	_id_label = Label.new()
	_id_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_id_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_id_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_id_label.add_theme_font_size_override("font_size", 13)
	id_row.add_child(_id_label)

	col.add_child(_make_divider())

	# Highlighted Save/Load row with recommended badge
	var save_panel := PanelContainer.new()
	var save_style := StyleBoxFlat.new()
	save_style.bg_color = Color("#8C3B9E")
	save_style.content_margin_left = 18
	save_style.content_margin_right = 16
	save_style.content_margin_top = 13
	save_style.content_margin_bottom = 13
	save_panel.add_theme_stylebox_override("panel", save_style)
	col.add_child(save_panel)

	var save_btn := Button.new()
	save_btn.flat = true
	save_btn.custom_minimum_size = Vector2(0, 48)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	save_btn.pressed.connect(_on_save_load_pressed)
	save_panel.add_child(save_btn)

	var save_row := HBoxContainer.new()
	save_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_row.add_theme_constant_override("separation", 8)
	save_btn.add_child(save_row)

	var save_lbl := Label.new()
	save_lbl.text = "Save/Load game progress"
	save_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	save_lbl.add_theme_font_size_override("font_size", 15)
	save_row.add_child(save_lbl)

	var rec_pill := PanelContainer.new()
	rec_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rec_st := StyleBoxFlat.new()
	rec_st.bg_color = NightwirePalette.ACCENT_PURPLE
	rec_st.set_corner_radius_all(10)
	rec_st.content_margin_left = 8
	rec_st.content_margin_right = 8
	rec_st.content_margin_top = 2
	rec_st.content_margin_bottom = 2
	rec_pill.add_theme_stylebox_override("panel", rec_st)
	save_row.add_child(rec_pill)

	var rec_lbl := Label.new()
	rec_lbl.text = "recommended"
	rec_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rec_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	rec_lbl.add_theme_font_size_override("font_size", 11)
	rec_pill.add_child(rec_lbl)

	# Core actions
	col.add_child(_make_action_row("Reset Episode", func() -> void: _open_confirm("reset_episode")))
	col.add_child(_make_divider())
	col.add_child(_make_action_row("Restart Story", func() -> void: _open_confirm("restart_story")))
	col.add_child(_make_divider())
	col.add_child(_make_action_row("Delete account", func() -> void: _open_confirm("delete_account")))
	col.add_child(_make_divider())

	# 5 Cyan Quick Preference Toggles
	var quick_pad := MarginContainer.new()
	quick_pad.add_theme_constant_override("margin_left", 16)
	quick_pad.add_theme_constant_override("margin_right", 16)
	quick_pad.add_theme_constant_override("margin_top", 16)
	quick_pad.add_theme_constant_override("margin_bottom", 16)
	col.add_child(quick_pad)

	var quick_row := HBoxContainer.new()
	quick_row.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_row.add_theme_constant_override("separation", 12)
	quick_pad.add_child(quick_row)

	var kinds: Array[NightwireIcon.IconKind] = [
		NightwireIcon.IconKind.BELL,
		NightwireIcon.IconKind.SOUND,
		NightwireIcon.IconKind.PHONE,
		NightwireIcon.IconKind.NEW_MESSAGES,
		NightwireIcon.IconKind.AWARD,
	]
	for idx in kinds.size():
		var qb := Button.new()
		qb.custom_minimum_size = Vector2(48, 48)
		qb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var key_name: String = _quick_keys[idx]
		qb.pressed.connect(func() -> void: _toggle_preference(key_name))
		quick_row.add_child(qb)

		var q_ico := NightwireIcon.new()
		q_ico.icon_kind = kinds[idx]
		q_ico.icon_color = NightwirePalette.TEXT_WHITE
		q_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		q_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qb.add_child(q_ico)
		_quick_buttons.append(qb)

	col.add_child(_make_divider())

	# Language Row
	var lang_btn := _make_kv_row("Language:", "English", true, func() -> void:
		coming_soon_requested.emit("English is active. Additional languages coming soon.")
	)
	col.add_child(lang_btn)
	col.add_child(_make_divider())

	# Subtitles Row
	var sub_row := _make_kv_row("Subtitles:", "Off", false, func() -> void: _toggle_preference("subtitles_enabled"))
	_subtitles_value = sub_row.get_meta("val_label") as Label
	col.add_child(sub_row)
	col.add_child(_make_divider())

	# Open help center purple banner
	var help_btn := Button.new()
	help_btn.custom_minimum_size = Vector2(0, 48)
	var help_st := StyleBoxFlat.new()
	help_st.bg_color = NightwirePalette.ACCENT_PURPLE
	help_st.content_margin_left = 18
	help_st.content_margin_right = 18
	help_btn.add_theme_stylebox_override("normal", help_st)
	help_btn.add_theme_stylebox_override("hover", help_st)
	help_btn.add_theme_stylebox_override("pressed", help_st)
	help_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	help_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	help_btn.text = "Open help center"
	help_btn.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	help_btn.add_theme_font_size_override("font_size", 15)
	help_btn.pressed.connect(func() -> void: _open_confirm("help"))
	col.add_child(help_btn)

	# Legal & footer links
	col.add_child(_make_muted_row("Privacy Policy", func() -> void: _open_confirm("privacy")))
	col.add_child(_make_divider())
	col.add_child(_make_muted_row("Local Storage & Saves", func() -> void: _on_save_load_pressed()))
	col.add_child(_make_divider())

	var ver_pad := MarginContainer.new()
	ver_pad.add_theme_constant_override("margin_top", 22)
	ver_pad.add_theme_constant_override("margin_bottom", 12)
	col.add_child(ver_pad)

	var ver_lbl := Label.new()
	ver_lbl.text = "NIGHTWIRE V%s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	ver_lbl.add_theme_font_size_override("font_size", 13)
	ver_pad.add_child(ver_lbl)

	_build_confirm_modal()
	EventBus.player_profile_updated.connect(_on_profile_updated)


func open_drawer() -> void:
	_refresh()
	visible = true
	_backdrop.modulate.a = 0.0
	_drawer_wrap.position.x = -360.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 1.0, 0.18)
	tw.tween_property(_drawer_wrap, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close_drawer() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 0.0, 0.16)
	tw.tween_property(_drawer_wrap, "position:x", -360.0, 0.18)
	await tw.finished
	if is_instance_valid(self):
		visible = false
		closed.emit()


func _refresh() -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var dname := str(prof.get("display_name", "Investigator"))
	var pid := str(prof.get("player_id", "local"))
	_id_label.text = "ID: %s" % pid
	_avatar.configure(dname, "", pid)

	var prefs: Dictionary = prof.get("preferences", {})
	for i in _quick_buttons.size():
		var key_name: String = _quick_keys[i]
		var enabled := bool(prefs.get(key_name, false))
		var st := StyleBoxFlat.new()
		st.bg_color = NightwirePalette.ACCENT_CYAN_TOGGLE if enabled else Color("#2B3042")
		st.set_corner_radius_all(22)
		_quick_buttons[i].add_theme_stylebox_override("normal", st)
		_quick_buttons[i].add_theme_stylebox_override("hover", st)
		_quick_buttons[i].add_theme_stylebox_override("pressed", st)

	var sub_on := bool(prefs.get("subtitles_enabled", false))
	_subtitles_value.text = "On" if sub_on else "Off"


func _on_profile_updated(_prof: Dictionary) -> void:
	if visible:
		_refresh()


func _toggle_preference(pref_key: String) -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var prefs: Dictionary = prof.get("preferences", {}).duplicate(true)
	prefs[pref_key] = not bool(prefs.get(pref_key, false))
	SaveManager.update_player_profile({"preferences": prefs})
	_refresh()


func _on_save_load_pressed() -> void:
	var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
	var ep_id := str(snap.get("episode_id", ""))
	if ep_id.is_empty():
		save_load_requested.emit("Local profile active. Start an episode to save progress.")
		return
	var res := SaveManager.save_episode_state(ep_id, "slot_0", snap)
	if bool(res.get("ok", false)):
		save_load_requested.emit("Progress saved locally (Slot 0)")
	else:
		save_load_requested.emit("Could not write local save slot")


func _make_divider() -> ColorRect:
	var r := ColorRect.new()
	r.color = NightwirePalette.DIVIDER_DARK
	r.custom_minimum_size = Vector2(0, 1)
	return r


func _make_action_row(title: String, cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(0, 50)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "  " + title
	b.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	return b


func _make_muted_row(title: String, cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(0, 48)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "  " + title
	b.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	return b


func _make_kv_row(k_text: String, v_text: String, show_chevron: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 16)
	b.add_child(pad)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	pad.add_child(row)

	var kl := Label.new()
	kl.text = k_text
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	kl.add_theme_font_size_override("font_size", 15)
	row.add_child(kl)

	var vl := Label.new()
	vl.text = v_text
	vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	vl.add_theme_font_size_override("font_size", 14)
	row.add_child(vl)
	b.set_meta("val_label", vl)

	if show_chevron:
		var chev := NightwireIcon.new()
		chev.icon_kind = NightwireIcon.IconKind.CHEVRON_RIGHT
		chev.icon_color = NightwirePalette.TEXT_MUTED_LIGHT
		chev.custom_minimum_size = Vector2(16, 16)
		chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(chev)

	return b


func _build_confirm_modal() -> void:
	_confirm_overlay = ColorRect.new()
	_confirm_overlay.visible = false
	_confirm_overlay.color = Color(0.0, 0.0, 0.0, 0.72)
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_confirm_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(310, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.BG_DARK_HEADER
	st.set_corner_radius_all(18)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 20
	st.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_confirm_title = Label.new()
	_confirm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_title.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_confirm_title.add_theme_font_size_override("font_size", 18)
	v.add_child(_confirm_title)

	_confirm_body = Label.new()
	_confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_confirm_body.add_theme_font_size_override("font_size", 14)
	v.add_child(_confirm_body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.text = "Close"
	cancel_btn.custom_minimum_size = Vector2(110, 48)
	cancel_btn.pressed.connect(func() -> void: _confirm_overlay.visible = false)
	btn_row.add_child(cancel_btn)

	_confirm_action_btn = Button.new()
	_confirm_action_btn.text = "Confirm"
	_confirm_action_btn.custom_minimum_size = Vector2(110, 48)
	_confirm_action_btn.pressed.connect(_on_confirm_accepted)
	btn_row.add_child(_confirm_action_btn)


func _open_confirm(mode: String) -> void:
	_confirm_mode = mode
	_confirm_action_btn.visible = true
	match mode:
		"reset_episode":
			_confirm_title.text = "Reset Episode?"
			_confirm_body.text = "Restart the active episode from the beginning. This clears your current episode slot."
			_confirm_action_btn.text = "Reset"
		"restart_story":
			_confirm_title.text = "Restart Story?"
			_confirm_body.text = "Return to the title screen. Your saved progress remains intact."
			_confirm_action_btn.text = "Return"
		"delete_account":
			_confirm_title.text = "Clear Local Profile?"
			_confirm_body.text = "Reset local player profile, customization, and active episode save."
			_confirm_action_btn.text = "Clear"
		"help":
			_confirm_title.text = "NIGHTWIRE Help"
			_confirm_body.text = "Open chats in Messenger, tap 'Write message...' to pick replies, accept or decline incoming calls, and inspect clues inside Case Board in the Apps tab."
			_confirm_action_btn.visible = false
		"privacy":
			_confirm_title.text = "Privacy & Storage"
			_confirm_body.text = "NIGHTWIRE stores player saves and downloaded episodes locally in app-private storage. Offline play is supported."
			_confirm_action_btn.visible = false
	_confirm_overlay.visible = true


func _on_confirm_accepted() -> void:
	_confirm_overlay.visible = false
	visible = false
	if _confirm_mode == "reset_episode":
		reset_episode_requested.emit()
	elif _confirm_mode == "restart_story":
		restart_story_requested.emit()
	elif _confirm_mode == "delete_account":
		var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
		var ep_id := str(snap.get("episode_id", ""))
		if not ep_id.is_empty():
			SaveManager.reset_episode_slot(ep_id, "slot_0")
		SaveManager.update_player_profile({
			"display_name": "Investigator",
			"avatar_id": "default",
			"frame_id": "default",
			"background_id": "default",
			"bio": {},
		})
		restart_story_requested.emit()


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_drawer()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			close_drawer()
