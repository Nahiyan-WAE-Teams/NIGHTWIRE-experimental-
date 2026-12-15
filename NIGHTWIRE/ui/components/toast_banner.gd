class_name ToastBanner
extends Control
## Subtle rounded bottom pill toast matching the "Coming soon" overlay in Video 3 (00:52).

var _panel: PanelContainer
var _label: Label
var _seq: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = 20
	_panel.offset_right = -20
	_panel.offset_bottom = -84
	_panel.offset_top = -148

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#ECEEF3")
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
	style.shadow_size = 10
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_label.add_theme_font_size_override("font_size", 15)
	_panel.add_child(_label)


func show_toast(message: String, duration_sec: float = 2.6) -> void:
	_seq += 1
	var my_seq := _seq
	_label.text = message
	_panel.modulate.a = 0.0
	_panel.visible = true
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16)
	await get_tree().create_timer(duration_sec).timeout
	if my_seq != _seq or not is_instance_valid(_panel) or not is_inside_tree():
		return
	var tw_out := create_tween()
	tw_out.tween_property(_panel, "modulate:a", 0.0, 0.2)
	await tw_out.finished
	if my_seq == _seq and is_instance_valid(_panel):
		_panel.visible = false


func _exit_tree() -> void:
	_seq += 1
