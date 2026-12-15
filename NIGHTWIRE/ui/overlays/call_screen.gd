class_name CallScreen
extends Control
## Incoming & Active Voice Call screen matching Video 2 (01:54-02:47).

var _caller_label: Label
var _sub_label: Label
var _avatar: AvatarView
var _subtitle_label: Label
var _ringing_row: HBoxContainer
var _active_row: HBoxContainer
var _call_id: String = ""
var _call_data: Dictionary = {}
var _is_active: bool = false
var _elapsed: float = 0.0


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.BG_DARK_HEADER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var safe := SafeAreaContainer.new()
	safe.extra_top_padding = 48
	safe.extra_bottom_padding = 48
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	safe.add_child(col)

	_caller_label = Label.new()
	_caller_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caller_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_caller_label.add_theme_font_size_override("font_size", 28)
	col.add_child(_caller_label)

	_sub_label = Label.new()
	_sub_label.text = "Incoming phone call"
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_sub_label.add_theme_font_size_override("font_size", 16)
	col.add_child(_sub_label)

	var av_center := CenterContainer.new()
	av_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(av_center)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 148.0
	av_center.add_child(_avatar)

	_subtitle_label = Label.new()
	_subtitle_label.text = ""
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.custom_minimum_size = Vector2(360, 48)
	_subtitle_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_subtitle_label.add_theme_font_size_override("font_size", 15)
	col.add_child(_subtitle_label)

	var actions := CenterContainer.new()
	actions.custom_minimum_size = Vector2(0, 100)
	col.add_child(actions)

	_ringing_row = HBoxContainer.new()
	_ringing_row.add_theme_constant_override("separation", 84)
	actions.add_child(_ringing_row)

	_ringing_row.add_child(_build_call_btn("Decline", NightwirePalette.ACCENT_CALL_DECLINE, NightwireIcon.IconKind.HANGUP, _on_decline))
	_ringing_row.add_child(_build_call_btn("Accept", NightwirePalette.ACCENT_CALL_ACCEPT, NightwireIcon.IconKind.PHONE, _on_accept))

	_active_row = HBoxContainer.new()
	_active_row.visible = false
	_active_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_child(_active_row)
	_active_row.add_child(_build_call_btn("", NightwirePalette.ACCENT_CALL_DECLINE, NightwireIcon.IconKind.HANGUP, _on_hangup))

	EventBus.call_state_changed.connect(_on_call_state_changed)


func _build_call_btn(caption: String, color: Color, kind: NightwireIcon.IconKind, cb: Callable) -> Control:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)

	var b := Button.new()
	b.custom_minimum_size = Vector2(68, 68)
	var st := StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(34)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(cb)
	v.add_child(b)

	var ico := NightwireIcon.new()
	ico.icon_kind = kind
	ico.icon_color = NightwirePalette.TEXT_WHITE
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ico)

	if not caption.is_empty():
		var lbl := Label.new()
		lbl.text = caption
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
		lbl.add_theme_font_size_override("font_size", 13)
		v.add_child(lbl)

	return v


func _process(delta: float) -> void:
	if not visible or not _is_active:
		return
	_elapsed += delta
	var secs := int(_elapsed)
	_sub_label.text = "%02d:%02d" % [secs / 60, secs % 60]

	var subs: Array = _call_data.get("subtitles", [])
	var sub_txt := ""
	for s in subs:
		if typeof(s) == TYPE_DICTIONARY:
			if _elapsed >= float(s.get("start_sec", 0.0)) and _elapsed <= float(s.get("end_sec", 0.0)):
				sub_txt = str(s.get("text", ""))
				break
	_subtitle_label.text = sub_txt


func _on_call_state_changed(call_id: String, state_name: String, call_data: Dictionary) -> void:
	_call_id = call_id
	_call_data = call_data
	var char_id := str(call_data.get("character_id", ""))
	var cname := EpisodeRuntime.resolve_character_display_name(char_id)
	var manifest: Dictionary = EpisodeRuntime.get_manifest()
	var chars: Dictionary = EpisodeRuntime.get_characters()
	var ch_def: Dictionary = chars.get(char_id, {})
	var av_path := MediaProvider.resolve_episode_asset(
		str(manifest.get("episode_id", "")),
		str(manifest.get("version", "")),
		manifest,
		str(ch_def.get("avatar_media_id", ""))
	)
	_caller_label.text = cname
	_avatar.configure(cname, av_path, char_id)

	match state_name:
		"ringing":
			_is_active = false
			_elapsed = 0.0
			_sub_label.text = "Incoming phone call"
			_subtitle_label.text = ""
			_ringing_row.visible = true
			_active_row.visible = false
			visible = true
		"active":
			_is_active = true
			_elapsed = 0.0
			_sub_label.text = "00:00"
			_ringing_row.visible = false
			_active_row.visible = true
			visible = true
			var amid := str(call_data.get("audio_media_id", ""))
			if not amid.is_empty():
				var apath := MediaProvider.resolve_episode_asset(
					str(manifest.get("episode_id", "")),
					str(manifest.get("version", "")),
					manifest,
					amid
				)
				if not apath.is_empty():
					MediaPlaybackService.play_audio_file(amid, apath)
		"declined", "ended":
			_is_active = false
			visible = false
			MediaPlaybackService.stop_all()


func _on_accept() -> void:
	await EpisodeRuntime.accept_call()


func _on_decline() -> void:
	visible = false
	await EpisodeRuntime.decline_call()


func _on_hangup() -> void:
	_is_active = false
	visible = false
	await EpisodeRuntime.complete_call()
