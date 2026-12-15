class_name CharacterProfileScreen
extends Control
## Character Profile screen matching Video 1 (collapsing banner, straddling avatar,
## italic quote, 2-column bio table, Media + public badge, 3-col gallery with star bookmarks).

signal back_requested

var _character_id: String = ""
var _scroll: ScrollContainer
var _banner_bg: ColorRect
var _banner_tex: TextureRect
var _sticky_header: ColorRect
var _sticky_title: Label
var _avatar: AvatarView
var _name_label: Label
var _quote_label: Label
var _bio_box: VBoxContainer
var _gallery_grid: GridContainer
var _lightbox: ColorRect
var _lightbox_tex: TextureRect
var _lightbox_caption: Label


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.SURFACE_WHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_scroll = ScrollContainer.new()
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scroll_changed)
	add_child(_scroll)

	var root_col := VBoxContainer.new()
	root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_col.add_theme_constant_override("separation", 0)
	_scroll.add_child(root_col)

	# Banner Container
	var hero := Control.new()
	hero.custom_minimum_size = Vector2(0, 260)
	root_col.add_child(hero)

	_banner_bg = ColorRect.new()
	_banner_bg.color = Color("#2C354D")
	_banner_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero.add_child(_banner_bg)

	_banner_tex = TextureRect.new()
	_banner_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero.add_child(_banner_tex)

	# Slanted White Sheet straddled by Avatar + Name
	var sheet_wrap := Control.new()
	sheet_wrap.custom_minimum_size = Vector2(0, 72)
	root_col.add_child(sheet_wrap)

	var slant := SlantedPanel.new()
	slant.fill_color = NightwirePalette.SURFACE_WHITE
	slant.slant_height = 22.0
	slant.slant_up_right = true
	slant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slant.offset_top = -22
	sheet_wrap.add_child(slant)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 104.0
	_avatar.ring_color = NightwirePalette.SURFACE_WHITE
	_avatar.ring_width = 4.0
	_avatar.position = Vector2(22, -62)
	sheet_wrap.add_child(_avatar)

	_name_label = Label.new()
	_name_label.position = Vector2(142, 10)
	_name_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_name_label.add_theme_font_size_override("font_size", 20)
	sheet_wrap.add_child(_name_label)

	# Body Content
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 20)
	body_pad.add_theme_constant_override("margin_right", 20)
	body_pad.add_theme_constant_override("margin_top", 4)
	body_pad.add_theme_constant_override("margin_bottom", 32)
	root_col.add_child(body_pad)

	var body_col := VBoxContainer.new()
	body_col.add_theme_constant_override("separation", 14)
	body_pad.add_child(body_col)

	_quote_label = Label.new()
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_quote_label.add_theme_font_size_override("font_size", 15)
	body_col.add_child(_quote_label)

	var div := ColorRect.new()
	div.color = NightwirePalette.DIVIDER_LIGHT
	div.custom_minimum_size = Vector2(0, 1)
	body_col.add_child(div)

	_bio_box = VBoxContainer.new()
	_bio_box.add_theme_constant_override("separation", 10)
	body_col.add_child(_bio_box)

	var media_hdr := HBoxContainer.new()
	media_hdr.add_theme_constant_override("separation", 10)
	body_col.add_child(media_hdr)

	var media_lbl := Label.new()
	media_lbl.text = "Media"
	media_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	media_lbl.add_theme_font_size_override("font_size", 17)
	media_hdr.add_child(media_lbl)

	var badge := PanelContainer.new()
	var bst := StyleBoxFlat.new()
	bst.bg_color = NightwirePalette.ACCENT_PUBLIC_BLUE
	bst.set_corner_radius_all(6)
	bst.content_margin_left = 8
	bst.content_margin_right = 8
	bst.content_margin_top = 2
	bst.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", bst)
	media_hdr.add_child(badge)

	var badge_lbl := Label.new()
	badge_lbl.text = "public"
	badge_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	badge_lbl.add_theme_font_size_override("font_size", 12)
	badge.add_child(badge_lbl)

	_gallery_grid = GridContainer.new()
	_gallery_grid.columns = 3
	_gallery_grid.add_theme_constant_override("h_separation", 6)
	_gallery_grid.add_theme_constant_override("v_separation", 6)
	body_col.add_child(_gallery_grid)

	# Sticky Top Header (appears on scroll collapse) + Back Button
	_sticky_header = ColorRect.new()
	_sticky_header.color = NightwirePalette.BG_DARK_HEADER
	_sticky_header.modulate.a = 0.0
	_sticky_header.custom_minimum_size = Vector2(0, 88)
	_sticky_header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sticky_header.offset_bottom = 88
	add_child(_sticky_header)

	_sticky_title = Label.new()
	_sticky_title.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sticky_title.offset_top = -42
	_sticky_title.offset_bottom = -12
	_sticky_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sticky_title.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_sticky_title.add_theme_font_size_override("font_size", 18)
	_sticky_header.add_child(_sticky_title)

	var top_safe := SafeAreaContainer.new()
	top_safe.respect_bottom = false
	top_safe.extra_top_padding = 12
	top_safe.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(top_safe)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(48, 48)
	back_btn.flat = true
	back_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	top_safe.add_child(back_btn)

	var back_icon := NightwireIcon.new()
	back_icon.icon_kind = NightwireIcon.IconKind.BACK
	back_icon.icon_color = NightwirePalette.TEXT_WHITE
	back_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.add_child(back_icon)

	# Lightbox Modal
	_lightbox = ColorRect.new()
	_lightbox.visible = false
	_lightbox.color = Color(0.0, 0.0, 0.0, 0.92)
	_lightbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lightbox.gui_input.connect(_on_lightbox_input)
	add_child(_lightbox)

	var lb_col := VBoxContainer.new()
	lb_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_lightbox.add_child(lb_col)

	_lightbox_tex = TextureRect.new()
	_lightbox_tex.custom_minimum_size = Vector2(360, 360)
	_lightbox_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lb_col.add_child(_lightbox_tex)

	_lightbox_caption = Label.new()
	_lightbox_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lightbox_caption.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_lightbox_caption.add_theme_font_size_override("font_size", 14)
	lb_col.add_child(_lightbox_caption)


func open_character(character_id: String) -> void:
	_character_id = character_id
	_scroll.scroll_vertical = 0
	_sticky_header.modulate.a = 0.0
	visible = true
	_refresh()


func _refresh() -> void:
	var chars: Dictionary = EpisodeRuntime.get_characters()
	var ch: Dictionary = chars.get(_character_id, {})
	var manifest: Dictionary = EpisodeRuntime.get_manifest()
	var ep_id := str(manifest.get("episode_id", ""))
	var ver := str(manifest.get("version", ""))
	var state: Dictionary = EpisodeRuntime.get_state_snapshot()

	var cname := EpisodeRuntime.resolve_character_display_name(_character_id)
	_name_label.text = cname
	_sticky_title.text = cname
	_quote_label.text = str(ch.get("status_quote", ""))

	var av_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, str(ch.get("avatar_media_id", "")))
	_avatar.configure(cname, av_path, _character_id)

	var banner_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, str(ch.get("banner_media_id", "")))
	_banner_tex.texture = null
	if not banner_path.is_empty() and FileAccess.file_exists(banner_path):
		var img := Image.load_from_file(banner_path)
		if img != null and not img.is_empty():
			_banner_tex.texture = ImageTexture.create_from_image(img)

	for c in _bio_box.get_children():
		c.queue_free()
	for d in ch.get("details", []):
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var cond := str(d.get("condition", ""))
		var eval_res := ConditionEvaluator.evaluate(cond, state)
		if not eval_res.get("ok", false) or not eval_res.get("value", false):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var lbl_k := Label.new()
		lbl_k.text = str(d.get("label", ""))
		lbl_k.custom_minimum_size = Vector2(128, 0)
		lbl_k.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
		lbl_k.add_theme_font_size_override("font_size", 14)
		row.add_child(lbl_k)
		var lbl_v := Label.new()
		lbl_v.text = str(d.get("value", ""))
		lbl_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_v.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
		lbl_v.add_theme_font_size_override("font_size", 14)
		row.add_child(lbl_v)
		_bio_box.add_child(row)

	for c in _gallery_grid.get_children():
		c.queue_free()
	var bookmarks: Dictionary = state.get("bookmarked_gallery", {})
	var char_marks: Array = bookmarks.get(_character_id, [])

	for gal in ch.get("gallery", []):
		if typeof(gal) != TYPE_DICTIONARY:
			continue
		var gid := str(gal.get("id", ""))
		var gcond := str(gal.get("unlock_condition", ""))
		var g_eval := ConditionEvaluator.evaluate(gcond, state)
		if not g_eval.get("ok", false) or not g_eval.get("value", false):
			continue
		var g_path := MediaProvider.resolve_episode_asset(ep_id, ver, manifest, str(gal.get("media_id", "")))
		var tile := _build_gallery_tile(gid, g_path, char_marks.has(gid))
		_gallery_grid.add_child(tile)


func _build_gallery_tile(gallery_id: String, img_path: String, is_bookmarked: bool) -> Control:
	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(158, 158)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#2B3245")
	st.set_corner_radius_all(4)
	tile.add_theme_stylebox_override("panel", st)

	var inner := Control.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(inner)

	var tex_rect := TextureRect.new()
	tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not img_path.is_empty() and FileAccess.file_exists(img_path):
		var img := Image.load_from_file(img_path)
		if img != null and not img.is_empty():
			tex_rect.texture = ImageTexture.create_from_image(img)
	inner.add_child(tex_rect)

	var tap_btn := Button.new()
	tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap_btn.flat = true
	tap_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap_btn.pressed.connect(func() -> void:
		_lightbox_tex.texture = tex_rect.texture
		_lightbox_caption.text = gallery_id if tex_rect.texture == null else ""
		_lightbox.visible = true
	)
	inner.add_child(tap_btn)

	var star_btn := Button.new()
	star_btn.custom_minimum_size = Vector2(48, 48)
	star_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	star_btn.offset_left = -52
	star_btn.offset_top = 4
	star_btn.offset_right = -4
	star_btn.offset_bottom = 52
	star_btn.flat = true
	star_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	inner.add_child(star_btn)

	var star_icon := NightwireIcon.new()
	star_icon.icon_kind = NightwireIcon.IconKind.STAR_FILLED if is_bookmarked else NightwireIcon.IconKind.STAR
	star_icon.icon_color = NightwirePalette.ACCENT_GOLD if is_bookmarked else Color(1.0, 1.0, 1.0, 0.72)
	star_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	star_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_btn.add_child(star_icon)

	star_btn.pressed.connect(func() -> void:
		var now_marked := EpisodeRuntime.toggle_gallery_bookmark(_character_id, gallery_id)
		star_icon.icon_kind = NightwireIcon.IconKind.STAR_FILLED if now_marked else NightwireIcon.IconKind.STAR
		star_icon.icon_color = NightwirePalette.ACCENT_GOLD if now_marked else Color(1.0, 1.0, 1.0, 0.72)
	)

	return tile


func _on_scroll_changed(val: float) -> void:
	_sticky_header.modulate.a = clampf((val - 120.0) / 80.0, 0.0, 1.0)


func _on_lightbox_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_lightbox.visible = false
	elif event is InputEventScreenTouch and event.pressed:
		_lightbox.visible = false
