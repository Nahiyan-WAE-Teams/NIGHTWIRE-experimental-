class_name NotificationBanner
extends Control
## Floating top rounded notification card matching Video 5 (00:46-00:53).

signal banner_tapped(chat_id: String)

var _safe: SafeAreaContainer
var _card: PanelContainer
var _avatar: AvatarView
var _title_label: Label
var _body_label: Label
var _chat_id: String = ""
var _show_seq: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	_safe = SafeAreaContainer.new()
	_safe.respect_bottom = false
	_safe.extra_top_padding = 8
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(_safe)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	_safe.add_child(margin)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(0, 74)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = NightwirePalette.SURFACE_WHITE
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 14
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", style)
	_card.gui_input.connect(_on_card_gui_input)
	margin.add_child(_card)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	_card.add_child(row)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 46.0
	_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_avatar)

	var text_col := VBoxContainer.new()
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_title_label.add_theme_font_size_override("font_size", 15)
	text_col.add_child(_title_label)

	_body_label = Label.new()
	_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_body_label.add_theme_font_size_override("font_size", 13)
	_body_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_col.add_child(_body_label)


func show_notification(title: String, body: String, chat_id: String = "", avatar_path: String = "", seed_id: String = "") -> void:
	_show_seq += 1
	var my_seq := _show_seq
	_chat_id = chat_id
	_title_label.text = title
	_body_label.text = body
	_avatar.configure(title, avatar_path, seed_id if not seed_id.is_empty() else chat_id)

	visible = true
	_card.modulate.a = 0.0
	_card.position.y = -28.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.22)
	tw.tween_property(_card, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	await get_tree().create_timer(4.6).timeout
	if my_seq != _show_seq or not is_instance_valid(self) or not is_inside_tree():
		return
	await hide_banner()


func _exit_tree() -> void:
	_show_seq += 1


func hide_banner() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 0.0, 0.2)
	tw.tween_property(_card, "position:y", -24.0, 0.2)
	await tw.finished
	if is_instance_valid(self):
		visible = false


func _on_card_gui_input(event: InputEvent) -> void:
	var is_tap := false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		is_tap = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		is_tap = st.pressed
	if is_tap:
		var target := _chat_id
		_show_seq += 1
		visible = false
		banner_tapped.emit(target)
