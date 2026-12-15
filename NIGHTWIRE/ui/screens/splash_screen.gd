class_name SplashScreen
extends Control
## Cold Launch & Studio Splash matching Video 5 (00:00-00:07).
## Displays the NIGHTWIRE loading banner enhanced with horizontal volumetric fog,
## top greeting pill, bottom fiction disclaimer, loading..., and app version.

signal splash_finished

const LOADING_BANNER_PATH := "res://assets/textures/loading_banner.jpg"
const LOADING_MUSIC_PATH := "res://assets/audio/loading_music.mp3"

@export var auto_advance: bool = true
@export var minimum_display_duration_sec: float = 5.5

var _startup_ready: bool = false
@export var loading_music_volume_db: float = -2.0

var _banner_rect: TextureRect
var _fog_layer: AtmosphericFogLayer
var _music_player: AudioStreamPlayer
var _music_active: bool = false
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

	var banner_tex: Texture2D = _load_banner_texture()

	_banner_rect = TextureRect.new()
	_banner_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_rect.texture = banner_tex
	_banner_rect.visible = banner_tex != null
	add_child(_banner_rect)

	_fog_layer = AtmosphericFogLayer.new()
	_fog_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_layer.visible = banner_tex != null
	add_child(_fog_layer)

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
	top_center.custom_minimum_size = Vector2(0, 92)
	root_col.add_child(top_center)

	var prof: Dictionary = SaveManager.get_player_profile()
	var display_name := str(prof.get("display_name", "Investigator"))
	var level_num := int(prof.get("level", 1))

	_greeting_pill = PanelContainer.new()
	_greeting_pill.modulate.a = 0.0
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color("#1B1D24")
	pill_style.set_corner_radius_all(26)
	pill_style.content_margin_left = 18
	pill_style.content_margin_right = 22
	pill_style.content_margin_top = 12
	pill_style.content_margin_bottom = 12
	_greeting_pill.add_theme_stylebox_override("panel", pill_style)
	top_center.add_child(_greeting_pill)

	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 14)
	_greeting_pill.add_child(pill_row)

	var avatar := AvatarView.new()
	avatar.avatar_diameter = 40.0
	avatar.configure(display_name, "", str(prof.get("player_id", "local")))
	pill_row.add_child(avatar)

	var greet_text := VBoxContainer.new()
	greet_text.alignment = BoxContainer.ALIGNMENT_CENTER
	greet_text.add_theme_constant_override("separation", 1)
	pill_row.add_child(greet_text)

	var hello_lbl := Label.new()
	hello_lbl.text = "Hey there, %s" % display_name
	hello_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	hello_lbl.add_theme_font_size_override("font_size", 16)
	greet_text.add_child(hello_lbl)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "Level %d" % level_num
	lvl_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	lvl_lbl.add_theme_font_size_override("font_size", 14)
	greet_text.add_child(lvl_lbl)

	# Center brand mark (fallback only when banner image is unavailable)
	var mid_center := CenterContainer.new()
	mid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(mid_center)

	_brand_box = Control.new()
	_brand_box.custom_minimum_size = Vector2(340, 96)
	_brand_box.modulate.a = 0.0
	_brand_box.visible = banner_tex == null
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

	var footer_text_color := Color("#D2D7E2") if banner_tex != null else NightwirePalette.TEXT_MUTED_LIGHT
	var footer_shadow := Color(0.0, 0.0, 0.0, 0.92)

	_disclaimer_label = Label.new()
	_disclaimer_label.text = "This is a work of interactive fiction. All characters, names, numbers, and incidents in these stories are products of fiction. Any resemblance to real persons or events is coincidental."
	_disclaimer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_disclaimer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_disclaimer_label.add_theme_color_override("font_color", footer_text_color)
	_disclaimer_label.add_theme_font_size_override("font_size", 11)
	_disclaimer_label.add_theme_color_override("font_shadow_color", footer_shadow)
	_disclaimer_label.add_theme_constant_override("shadow_offset_x", 0)
	_disclaimer_label.add_theme_constant_override("shadow_offset_y", 1)
	bottom_col.add_child(_disclaimer_label)

	if banner_tex != null:
		# Keep centered bottom banner branding ("PRESENTED BY NAHIYAN WAE") unobstructed
		# between the disclaimer above and corner loading/version labels below.
		var branding_clearance := Control.new()
		branding_clearance.custom_minimum_size = Vector2(0, 44)
		branding_clearance.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom_col.add_child(branding_clearance)

	var status_row := HBoxContainer.new()
	bottom_col.add_child(status_row)

	_loading_label = Label.new()
	_loading_label.text = "loading..."
	_loading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loading_label.add_theme_color_override("font_color", footer_text_color)
	_loading_label.add_theme_font_size_override("font_size", 11)
	_loading_label.add_theme_color_override("font_shadow_color", footer_shadow)
	_loading_label.add_theme_constant_override("shadow_offset_x", 0)
	_loading_label.add_theme_constant_override("shadow_offset_y", 1)
	status_row.add_child(_loading_label)

	_version_label = Label.new()
	_version_label.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version_label.add_theme_color_override("font_color", footer_text_color)
	_version_label.add_theme_font_size_override("font_size", 11)
	_version_label.add_theme_color_override("font_shadow_color", footer_shadow)
	_version_label.add_theme_constant_override("shadow_offset_x", 0)
	_version_label.add_theme_constant_override("shadow_offset_y", 1)
	status_row.add_child(_version_label)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "LoadingMusicPlayer"
	_music_player.volume_db = loading_music_volume_db
	_music_player.stream = _load_loading_music_stream()
	add_child(_music_player)

	visibility_changed.connect(_on_visibility_changed)
	_sync_music_with_visibility()

	if auto_advance:
		_play_sequence()


func _exit_tree() -> void:
	_stop_loading_music()


func get_banner_rect() -> TextureRect:
	return _banner_rect


func get_fog_layer() -> AtmosphericFogLayer:
	return _fog_layer


func get_music_player() -> AudioStreamPlayer:
	return _music_player


func is_loading_music_playing() -> bool:
	return _music_player != null and _music_player.playing


func stop_loading_music() -> void:
	_stop_loading_music()


func mark_startup_ready() -> void:
	_startup_ready = true


func _on_visibility_changed() -> void:
	_sync_music_with_visibility()


func _sync_music_with_visibility() -> void:
	if is_inside_tree() and is_visible_in_tree():
		_start_loading_music()
	else:
		_stop_loading_music()


func _start_loading_music() -> void:
	if _music_player == null or not is_inside_tree() or not is_visible_in_tree():
		return
	if _music_active and _music_player.playing:
		return
	if _music_player.stream == null:
		_music_player.stream = _load_loading_music_stream()
	if _music_player.stream == null:
		return
	_music_player.stop()
	_music_player.volume_db = loading_music_volume_db
	_music_player.play(0.0)
	_music_active = true


func _stop_loading_music() -> void:
	_music_active = false
	if _music_player != null and _music_player.playing:
		_music_player.stop()


func _load_banner_texture() -> Texture2D:
	if ResourceLoader.exists(LOADING_BANNER_PATH):
		var loaded := ResourceLoader.load(LOADING_BANNER_PATH) as Texture2D
		if loaded != null:
			return loaded
	if FileAccess.file_exists(LOADING_BANNER_PATH):
		var img := Image.load_from_file(LOADING_BANNER_PATH)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _load_loading_music_stream() -> AudioStream:
	var stream: AudioStream = null
	if ResourceLoader.exists(LOADING_MUSIC_PATH):
		stream = ResourceLoader.load(LOADING_MUSIC_PATH) as AudioStream
	if stream == null and FileAccess.file_exists(LOADING_MUSIC_PATH):
		var f := FileAccess.open(LOADING_MUSIC_PATH, FileAccess.READ)
		if f != null:
			var mp3 := AudioStreamMP3.new()
			mp3.data = f.get_buffer(f.get_length())
			stream = mp3
	if stream is AudioStreamMP3:
		var mp3_stream := stream as AudioStreamMP3
		mp3_stream.loop = true
	return stream


func _play_sequence() -> void:
	if _brand_box.visible:
		var tw_brand := create_tween()
		tw_brand.tween_property(_brand_box, "modulate:a", 1.0, 0.55).set_delay(0.35)

	var tw_pill := create_tween()
	tw_pill.tween_property(_greeting_pill, "modulate:a", 1.0, 0.35).set_delay(0.75)
	tw_pill.tween_interval(1.9)
	tw_pill.tween_property(_greeting_pill, "modulate:a", 0.0, 0.35)

	await get_tree().create_timer(maxf(0.0, minimum_display_duration_sec)).timeout
	while is_instance_valid(self) and not _startup_ready:
		await get_tree().process_frame
	if is_instance_valid(self) and not _finished_emitted:
		_finished_emitted = true
		splash_finished.emit()
