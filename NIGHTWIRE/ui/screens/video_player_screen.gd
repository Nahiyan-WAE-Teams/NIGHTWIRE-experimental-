class_name VideoPlayerScreen
extends Control
## 16:9 letterboxed full-screen Intro Video presentation matching Video 5 (00:16-00:45).
## Uses real MediaPlaybackService (Media3/ExoPlayer on Android or VideoStreamPlayer for .ogv).
## Never substitutes a fake static image timer as completed video playback.

signal intro_finished

var _video_player: VideoStreamPlayer
var _fallback_stage: PanelContainer
var _caption_label: Label
var _status_label: Label
var _continue_button: Button
var _active_media_id: String = ""
var _finished: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.BG_SPLASH_BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 16.0 / 9.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_WIDTH_CONTROLS_HEIGHT
	aspect.custom_minimum_size = Vector2(0, 220)
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(aspect)

	_video_player = VideoStreamPlayer.new()
	_video_player.visible = false
	_video_player.expand = true
	_video_player.finished.connect(_on_native_video_finished)
	aspect.add_child(_video_player)

	_fallback_stage = PanelContainer.new()
	_fallback_stage.visible = true
	var stage_style := StyleBoxFlat.new()
	stage_style.bg_color = Color("#0C0F18")
	stage_style.border_color = Color("#1F2638")
	stage_style.set_border_width_all(1)
	stage_style.content_margin_left = 24
	stage_style.content_margin_right = 24
	stage_style.content_margin_top = 24
	stage_style.content_margin_bottom = 24
	_fallback_stage.add_theme_stylebox_override("panel", stage_style)
	aspect.add_child(_fallback_stage)

	var stage_col := VBoxContainer.new()
	stage_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_col.add_theme_constant_override("separation", 10)
	_fallback_stage.add_child(stage_col)

	var ep_badge := Label.new()
	ep_badge.text = "N I G H T W I R E"
	ep_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ep_badge.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	ep_badge.add_theme_font_size_override("font_size", 12)
	stage_col.add_child(ep_badge)

	_caption_label = Label.new()
	_caption_label.text = "EPISODE PRELUDE"
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_caption_label.add_theme_font_size_override("font_size", 20)
	stage_col.add_child(_caption_label)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_status_label.add_theme_font_size_override("font_size", 12)
	stage_col.add_child(_status_label)

	var safe := SafeAreaContainer.new()
	safe.respect_top = false
	safe.extra_bottom_padding = 28
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)

	var bot_align := VBoxContainer.new()
	bot_align.alignment = BoxContainer.ALIGNMENT_END
	bot_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(bot_align)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_align.add_child(bot_row)

	_continue_button = Button.new()
	_continue_button.text = "Continue"
	_continue_button.custom_minimum_size = Vector2(180, 48)
	_continue_button.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_continue_button.add_theme_font_size_override("font_size", 16)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.22, 0.25, 0.34, 0.95)
	btn_style.border_color = Color(1.0, 1.0, 1.0, 0.24)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(24)
	btn_style.content_margin_left = 24
	btn_style.content_margin_right = 24
	btn_style.content_margin_top = 10
	btn_style.content_margin_bottom = 10
	var btn_pressed := btn_style.duplicate()
	btn_pressed.bg_color = Color(0.30, 0.34, 0.44, 0.98)
	_continue_button.add_theme_stylebox_override("normal", btn_style)
	_continue_button.add_theme_stylebox_override("hover", btn_style)
	_continue_button.add_theme_stylebox_override("pressed", btn_pressed)
	_continue_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_continue_button.pressed.connect(_complete_intro)
	bot_row.add_child(_continue_button)

	EventBus.media_playback_finished.connect(_on_service_finished)
	EventBus.media_playback_failed.connect(_on_service_failed)


func play_intro_for_manifest(manifest: Dictionary) -> void:
	_finished = false
	var ep_id := str(manifest.get("episode_id", ""))
	var ver := str(manifest.get("version", ""))
	_active_media_id = str(manifest.get("intro_video_media_id", ""))
	var title_txt := str(manifest.get("title", "NIGHTWIRE")).to_upper()
	var caption_txt := str(manifest.get("intro_caption", title_txt))
	_caption_label.text = "%s — %s" % [title_txt, caption_txt] if caption_txt != title_txt else title_txt
	_status_label.text = ""
	_fallback_stage.visible = true
	_video_player.visible = false
	_continue_button.text = "Continue"

	if _active_media_id.is_empty():
		_status_label.text = "Tap Continue to open Messenger."
		return

	var local_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, _active_media_id)
	if not local_path.is_empty() and local_path.to_lower().ends_with(".ogv") and FileAccess.file_exists(local_path):
		var stream := ResourceLoader.load(local_path) as VideoStream
		if stream != null:
			_fallback_stage.visible = false
			_video_player.visible = true
			_video_player.stream = stream
			_video_player.play()
			_continue_button.text = "Skip"
			return

	var res := MediaPlaybackService.play_video_file(_active_media_id, local_path, false)
	if res.get("ok", false):
		_fallback_stage.visible = false
		_continue_button.text = "Skip"
	else:
		_fallback_stage.visible = true
		_status_label.text = "%s\nTap Continue to enter Messenger." % str(res.get("error", "Intro video unavailable"))


func _on_native_video_finished() -> void:
	_complete_intro()


func _on_service_finished(media_id: String, media_type: String) -> void:
	if not visible:
		return
	if media_type == "video" and media_id == _active_media_id:
		_complete_intro()


func _on_service_failed(media_id: String, reason: String) -> void:
	if not visible:
		return
	if media_id == _active_media_id and is_instance_valid(_status_label):
		_fallback_stage.visible = true
		_status_label.text = "%s\nTap Continue to enter Messenger." % reason


func _complete_intro() -> void:
	if _finished:
		return
	_finished = true
	if _video_player.is_playing():
		_video_player.stop()
	MediaPlaybackService.stop_all()
	intro_finished.emit()
