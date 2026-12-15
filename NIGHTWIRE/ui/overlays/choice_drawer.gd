class_name ChoiceDrawer
extends Control
## Bottom slide-up choice drawer matching Videos 2 and 4 with player avatar straddling top-right.

signal choice_selected(choice_id: String)
signal dismissed

var _backdrop: ColorRect
var _sheet_wrap: Control
var _list_box: VBoxContainer
var _player_avatar: AvatarView


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.0, 0.0, 0.0, 0.42)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	_sheet_wrap = Control.new()
	_sheet_wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet_wrap.custom_minimum_size = Vector2(0, 240)
	_sheet_wrap.offset_top = -280
	_sheet_wrap.offset_bottom = 0
	add_child(_sheet_wrap)

	var bg_slant := SlantedPanel.new()
	bg_slant.fill_color = NightwirePalette.SURFACE_WHITE
	bg_slant.slant_height = 14.0
	bg_slant.slant_up_right = true
	bg_slant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_slant.offset_top = 24
	_sheet_wrap.add_child(bg_slant)

	var safe := SafeAreaContainer.new()
	safe.respect_top = false
	safe.extra_bottom_padding = 12
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_slant.add_child(safe)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 8)
	safe.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 0)
	scroll.add_child(_list_box)

	# Circular player avatar straddling top-right of drawer
	_player_avatar = AvatarView.new()
	_player_avatar.avatar_diameter = 64.0
	_player_avatar.ring_color = NightwirePalette.SURFACE_WHITE
	_player_avatar.ring_width = 4.0
	_player_avatar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_player_avatar.offset_left = -88
	_player_avatar.offset_right = -24
	_player_avatar.offset_top = 0
	_player_avatar.offset_bottom = 64
	_sheet_wrap.add_child(_player_avatar)


func open_choices(choices: Array[Dictionary]) -> void:
	for child in _list_box.get_children():
		child.queue_free()

	var prof: Dictionary = SaveManager.get_player_profile()
	_player_avatar.configure(str(prof.get("display_name", "?")), "", str(prof.get("player_id", "local")))

	var est_height := maxi(210, mini(420, 96 + choices.size() * 68))
	_sheet_wrap.offset_top = -est_height

	for i in choices.size():
		var ch: Dictionary = choices[i]
		var ch_id := str(ch.get("id", ""))
		var ch_text := str(ch.get("text", ""))
		if ch_text.is_empty():
			ch_text = "(Don't say anything)"

		var btn := Button.new()
		btn.text = ch_text
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
		btn.add_theme_color_override("font_hover_color", NightwirePalette.TEXT_DARK_PRIMARY)
		btn.add_theme_color_override("font_pressed_color", NightwirePalette.TEXT_DARK_SECONDARY)
		btn.add_theme_font_size_override("font_size", 16)

		var pressed_st := StyleBoxFlat.new()
		pressed_st.bg_color = Color("#F2F4F8")
		pressed_st.content_margin_left = 8
		pressed_st.content_margin_right = 8
		var norm_st := StyleBoxEmpty.new()
		norm_st.content_margin_left = 8
		norm_st.content_margin_right = 8
		btn.add_theme_stylebox_override("normal", norm_st)
		btn.add_theme_stylebox_override("hover", pressed_st)
		btn.add_theme_stylebox_override("pressed", pressed_st)
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.pressed.connect(func() -> void: _pick(ch_id))
		_list_box.add_child(btn)

		if i < choices.size() - 1:
			var sep := ColorRect.new()
			sep.color = NightwirePalette.DIVIDER_LIGHT
			sep.custom_minimum_size = Vector2(0, 1)
			_list_box.add_child(sep)

	visible = true
	_backdrop.modulate.a = 0.0
	var rest_y := maxf(0.0, size.y - float(est_height))
	_sheet_wrap.position.y = rest_y + float(est_height)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 1.0, 0.18)
	tw.tween_property(_sheet_wrap, "position:y", rest_y, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close_drawer() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 0.0, 0.14)
	tw.tween_property(_sheet_wrap, "position:y", size.y + 20.0, 0.16)
	await tw.finished
	if is_instance_valid(self):
		visible = false


func _pick(choice_id: String) -> void:
	await close_drawer()
	choice_selected.emit(choice_id)


func _on_backdrop_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		tapped = st.pressed
	if tapped:
		await close_drawer()
		dismissed.emit()
