class_name SplashScreen
extends Control
## Cold Launch & Studio Splash matching Video 5 (00:00-00:07).
## Displays top greeting pill, centered NIGHTWIRE brand mark, bottom disclaimer, loading..., and app version.

signal splash_finished

@export var auto_advance: bool = true

var _greeting_pill: PanelContainer
var _brand_box: Control
var _disclaimer_label: Label
var _version_label: Label
var _loading_label: Label
var _finished_emitted: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.BG_SPLASH_BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var safe := SafeAreaContainer.new()
	safe.extra_top_padding = 16
	safe.extra_bottom_padding = 14
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 0)
	safe.add_child(root_col)

	# Top greeting pill container
	var top_center := CenterContainer.new()
	top_center.custom_minimum_size = Vector2(0, 74)
	root_col.add_child(top_center)

	var prof: Dictionary = SaveManager.get_player_profile()
	var display_name := str(prof.get("display_name", "Investigator"))
	var level_num := int(prof.get("level", 1))

	_greeting_pill = PanelContainer.new()
	_greeting_pill.modulate.a = 0.0
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color("#1B1D24")
	pill_style.set_corner_radius_all(26)
	pill_style.content_margin_left = 10
	pill_style.content_margin_right = 20
	pill_style.content_margin_top = 8
	pill_style.content_margin_bottom = 8
	_greeting_pill.add_theme_stylebox_override("panel", pill_style)
	top_center.add_child(_greeting_pill)

	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 12)
	_greeting_pill.add_child(pill_row)

	var avatar := AvatarView.new()
	avatar.avatar_diameter = 36.0
	avatar.configure(display_name, "", str(prof.get("player_id", "local")))
	pill_row.add_child(avatar)

	var greet_text := VBoxContainer.new()
	greet_text.alignment = BoxContainer.ALIGNMENT_CENTER
	greet_text.add_theme_constant_override("separation", 1)
	pill_row.add_child(greet_text)

	var hello_lbl := Label.new()
	hello_lbl.text = "Hey there, %s" % display_name
	hello_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	hello_lbl.add_theme_font_size_override("font_size", 14)
	greet_text.add_child(hello_lbl)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "Level %d" % level_num
	lvl_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	lvl_lbl.add_theme_font_size_override("font_size", 12)
	greet_text.add_child(lvl_lbl)

	# Center brand mark
	var mid_center := CenterContainer.new()
	mid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(mid_center)

	_brand_box = Control.new()
	_brand_box.custom_minimum_size = Vector2(340, 96)
	_brand_box.modulate.a = 0.0
	mid_center.add_child(_brand_box)

	var emblem_center := CenterContainer.new()
	emblem_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_brand_box.add_child(emblem_center)

	var emblem := NightwireIcon.new()
	emblem.icon_kind = NightwireIcon.IconKind.NIGHTWIRE_EMBLEM
	emblem.custom_minimum_size = Vector2(72, 86)
	emblem_center.add_child(emblem)

	var brand_lbl := Label.new()
	brand_lbl.text = "N I G H T W I R E"
	brand_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brand_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	brand_lbl.add_theme_font_size_override("font_size", 32)
	brand_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	brand_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_brand_box.add_child(brand_lbl)

	# Bottom fiction disclaimer + loading / version row
	var bottom_pad := MarginContainer.new()
	bottom_pad.add_theme_constant_override("margin_left", 20)
	bottom_pad.add_theme_constant_override("margin_right", 20)
	root_col.add_child(bottom_pad)

	var bottom_col := VBoxContainer.new()
	bottom_col.add_theme_constant_override("separation", 12)
	bottom_pad.add_child(bottom_col)

	_disclaimer_label = Label.new()
	_disclaimer_label.text = "This is a work of interactive fiction. All characters, names, numbers, and incidents in these stories are products of fiction. Any resemblance to real persons or events is coincidental."
	_disclaimer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disclaimer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_disclaimer_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_disclaimer_label.add_theme_font_size_override("font_size", 11)
	bottom_col.add_child(_disclaimer_label)

	var status_row := HBoxContainer.new()
	bottom_col.add_child(status_row)

	_loading_label = Label.new()
	_loading_label.text = "loading..."
	_loading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loading_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_loading_label.add_theme_font_size_override("font_size", 11)
	status_row.add_child(_loading_label)

	_version_label = Label.new()
	_version_label.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_version_label.add_theme_font_size_override("font_size", 11)
	status_row.add_child(_version_label)

	if auto_advance:
		_play_sequence()


func _play_sequence() -> void:
	var tw_brand := create_tween()
	tw_brand.tween_property(_brand_box, "modulate:a", 1.0, 0.55).set_delay(0.35)

	var tw_pill := create_tween()
	tw_pill.tween_property(_greeting_pill, "modulate:a", 1.0, 0.35).set_delay(0.75)
	tw_pill.tween_interval(1.9)
	tw_pill.tween_property(_greeting_pill, "modulate:a", 0.0, 0.35)

	await get_tree().create_timer(3.7).timeout
	if is_instance_valid(self) and not _finished_emitted:
		_finished_emitted = true
		splash_finished.emit()
