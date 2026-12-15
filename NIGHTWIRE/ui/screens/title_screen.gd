class_name TitleScreen
extends Control
## Atmospheric Title Screen matching Video 5 (00:08-00:15).
## Transitions from rotating spinner to rounded pill "Start story" / "Continue" CTA.

signal start_story_requested(manifest: Dictionary, is_continue: bool)

var _backdrop: TitleBackdrop
var _title_label: Label
var _subtitle_label: Label
var _spinner: LoadingSpinner
var _start_button: Button
var _version_label: Label
var _episode_manifest: Dictionary = {}
var _is_continue: bool = false
var _launch_locked: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_backdrop = TitleBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_backdrop)

	var safe := SafeAreaContainer.new()
	safe.extra_bottom_padding = 24
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)

	var root_col := VBoxContainer.new()
	root_col.alignment = BoxContainer.ALIGNMENT_END
	root_col.add_theme_constant_override("separation", 6)
	safe.add_child(root_col)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(spacer)

	_title_label = Label.new()
	_title_label.text = "N I G H T W I R E"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	_title_label.add_theme_constant_override("shadow_offset_y", 2)
	root_col.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "INTERACTIVE MYSTERY"
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_color_override("font_color", Color("#E4E8F2"))
	_subtitle_label.add_theme_font_size_override("font_size", 15)
	root_col.add_child(_subtitle_label)

	var mid_gap := Control.new()
	mid_gap.custom_minimum_size = Vector2(0, 26)
	root_col.add_child(mid_gap)

	var action_slot := CenterContainer.new()
	action_slot.custom_minimum_size = Vector2(0, 56)
	root_col.add_child(action_slot)

	_spinner = LoadingSpinner.new()
	_spinner.visible = true
	action_slot.add_child(_spinner)

	_start_button = Button.new()
	_start_button.visible = false
	_start_button.custom_minimum_size = Vector2(180, 48)
	_start_button.text = "Start story"
	_start_button.add_theme_font_size_override("font_size", 16)
	_start_button.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_start_button.add_theme_color_override("font_hover_color", NightwirePalette.TEXT_WHITE)
	_start_button.add_theme_color_override("font_pressed_color", NightwirePalette.TEXT_WHITE)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.24, 0.27, 0.34, 0.88)
	btn_norm.border_color = Color(1.0, 1.0, 1.0, 0.16)
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(12)
	btn_norm.content_margin_left = 26
	btn_norm.content_margin_right = 26
	btn_norm.content_margin_top = 10
	btn_norm.content_margin_bottom = 10

	var btn_pressed := btn_norm.duplicate()
	btn_pressed.bg_color = Color(0.32, 0.36, 0.45, 0.95)

	_start_button.add_theme_stylebox_override("normal", btn_norm)
	_start_button.add_theme_stylebox_override("hover", btn_norm)
	_start_button.add_theme_stylebox_override("pressed", btn_pressed)
	_start_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_start_button.pressed.connect(_on_start_pressed)
	action_slot.add_child(_start_button)

	var bot_gap := Control.new()
	bot_gap.custom_minimum_size = Vector2(0, 18)
	root_col.add_child(bot_gap)

	_version_label = Label.new()
	_version_label.text = "NIGHTWIRE - v%s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_version_label.add_theme_font_size_override("font_size", 11)
	root_col.add_child(_version_label)


func prepare_catalog(delay_sec: float = 0.75) -> void:
	_launch_locked = false
	_spinner.visible = true
	_start_button.visible = false

	_episode_manifest = EpisodeCatalogManager.get_preferred_launch_episode()
	var ep_id := str(_episode_manifest.get("episode_id", ""))
	_is_continue = not ep_id.is_empty() and SaveManager.has_episode_save(ep_id, "slot_0")

	if not _episode_manifest.is_empty():
		var ep_sub := str(_episode_manifest.get("title", "")).to_upper()
		if not ep_sub.is_empty():
			_subtitle_label.text = ep_sub
		var key_art_id := str(_episode_manifest.get("title_key_art_media_id", ""))
		if not key_art_id.is_empty():
			var art_path := MediaProvider.resolve_episode_asset(
				ep_id,
				str(_episode_manifest.get("version", "")),
				_episode_manifest,
				key_art_id
			)
			_backdrop.set_custom_image_path(art_path)

	if delay_sec > 0.0:
		await get_tree().create_timer(delay_sec).timeout
	if not is_instance_valid(self):
		return

	_spinner.visible = false
	_start_button.text = "Continue" if _is_continue else "Start story"
	_start_button.modulate.a = 0.0
	_start_button.visible = true
	var tw := create_tween()
	tw.tween_property(_start_button, "modulate:a", 1.0, 0.22)


func get_loaded_manifest() -> Dictionary:
	return _episode_manifest.duplicate(true)


func trigger_start_for_test() -> void:
	_on_start_pressed()


func _on_start_pressed() -> void:
	if _launch_locked:
		return
	_launch_locked = true
	_start_button.visible = false
	_spinner.visible = true
	start_story_requested.emit(_episode_manifest.duplicate(true), _is_continue)
