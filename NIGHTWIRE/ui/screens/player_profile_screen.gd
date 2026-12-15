class_name PlayerProfileScreen
extends Control
## Player Profile tab matching Video 3 (00:10-00:21 & 00:36-00:37).

signal customize_requested
signal coming_soon_requested(message: String)

var _banner: ColorRect
var _avatar: AvatarView
var _name_label: Label
var _bio_box: VBoxContainer
var _awards_value: Label
var _media_summary: Label
var _ep_pct_label: Label
var _ep_bar: ColorRect
var _gen_pct_label: Label
var _gen_bar: ColorRect
var _ach_toggle_bg: PanelContainer
var _ach_toggle_knob: Control

const BIO_ROWS: Array[Array] = [
	["status_quote", "Say something about yourself!"],
	["relationship", "Relationship"],
	["meet_me", "Meet me here"],
	["social_media", "Social media"],
	["zodiac", "Zodiac sign"],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = NightwirePalette.SURFACE_LIGHT_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var root_col := VBoxContainer.new()
	root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_col.add_theme_constant_override("separation", 0)
	scroll.add_child(root_col)

	# Blurred Dark Atmospheric Banner (no back button on tab view per Video 3)
	_banner = ColorRect.new()
	_banner.color = Color("#2C354D")
	_banner.custom_minimum_size = Vector2(0, 195)
	root_col.add_child(_banner)

	# Slanted Sheet Header with framed avatar + display name + Customize pill
	var sheet_hdr := Control.new()
	sheet_hdr.custom_minimum_size = Vector2(0, 82)
	root_col.add_child(sheet_hdr)

	var slant := SlantedPanel.new()
	slant.fill_color = NightwirePalette.SURFACE_LIGHT_BG
	slant.slant_height = 20.0
	slant.slant_up_right = true
	slant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slant.offset_top = -20
	sheet_hdr.add_child(slant)

	_avatar = AvatarView.new()
	_avatar.avatar_diameter = 104.0
	_avatar.ring_color = NightwirePalette.SURFACE_WHITE
	_avatar.ring_width = 5.0
	_avatar.position = Vector2(20, -56)
	sheet_hdr.add_child(_avatar)

	var info_col := VBoxContainer.new()
	info_col.position = Vector2(140, 8)
	info_col.add_theme_constant_override("separation", 6)
	sheet_hdr.add_child(info_col)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_name_label.add_theme_font_size_override("font_size", 17)
	info_col.add_child(_name_label)

	var cust_btn := Button.new()
	cust_btn.custom_minimum_size = Vector2(114, 48)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color("#ECEEF3")
	cst.set_corner_radius_all(14)
	cst.content_margin_left = 10
	cst.content_margin_right = 12
	cust_btn.add_theme_stylebox_override("normal", cst)
	cust_btn.add_theme_stylebox_override("hover", cst)
	cust_btn.add_theme_stylebox_override("pressed", cst)
	cust_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	cust_btn.pressed.connect(func() -> void: customize_requested.emit())
	info_col.add_child(cust_btn)

	var cust_row := HBoxContainer.new()
	cust_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cust_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cust_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cust_row.add_theme_constant_override("separation", 6)
	cust_btn.add_child(cust_row)

	var edit_ico := NightwireIcon.new()
	edit_ico.icon_kind = NightwireIcon.IconKind.EDIT
	edit_ico.icon_color = NightwirePalette.TEXT_DARK_SECONDARY
	edit_ico.custom_minimum_size = Vector2(14, 14)
	edit_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cust_row.add_child(edit_ico)

	var cust_lbl := Label.new()
	cust_lbl.text = "Customize"
	cust_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cust_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	cust_lbl.add_theme_font_size_override("font_size", 13)
	cust_row.add_child(cust_lbl)

	# Body cards container
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 16)
	body_pad.add_theme_constant_override("margin_right", 16)
	body_pad.add_theme_constant_override("margin_top", 12)
	body_pad.add_theme_constant_override("margin_bottom", 32)
	root_col.add_child(body_pad)

	var cards_col := VBoxContainer.new()
	cards_col.add_theme_constant_override("separation", 12)
	body_pad.add_child(cards_col)

	# Card 1: Bio Details
	var bio_card := _make_card()
	cards_col.add_child(bio_card)
	_bio_box = VBoxContainer.new()
	_bio_box.add_theme_constant_override("separation", 10)
	bio_card.add_child(_bio_box)

	# Card 2: Awards
	var aw_card := _make_card()
	cards_col.add_child(aw_card)
	var aw_row := HBoxContainer.new()
	aw_card.add_child(aw_row)
	var aw_lbl := Label.new()
	aw_lbl.text = "Awards"
	aw_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aw_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	aw_lbl.add_theme_font_size_override("font_size", 16)
	aw_row.add_child(aw_lbl)

	var lvl_pill := PanelContainer.new()
	var l_st := StyleBoxFlat.new()
	l_st.bg_color = Color("#ECEEF3")
	l_st.set_corner_radius_all(8)
	l_st.content_margin_left = 10
	l_st.content_margin_right = 10
	l_st.content_margin_top = 4
	l_st.content_margin_bottom = 4
	lvl_pill.add_theme_stylebox_override("panel", l_st)
	aw_row.add_child(lvl_pill)

	var lvl_inner := HBoxContainer.new()
	lvl_inner.add_theme_constant_override("separation", 6)
	lvl_pill.add_child(lvl_inner)

	var star_aw := NightwireIcon.new()
	star_aw.icon_kind = NightwireIcon.IconKind.AWARD
	star_aw.icon_color = NightwirePalette.ACCENT_GOLD
	star_aw.custom_minimum_size = Vector2(18, 18)
	lvl_inner.add_child(star_aw)

	_awards_value = Label.new()
	_awards_value.text = "Level 1"
	_awards_value.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	_awards_value.add_theme_font_size_override("font_size", 13)
	lvl_inner.add_child(_awards_value)

	# Card 3: Bookmarked Media
	var media_card := _make_card()
	cards_col.add_child(media_card)
	var media_col := VBoxContainer.new()
	media_col.add_theme_constant_override("separation", 10)
	media_card.add_child(media_col)

	var m_hdr := HBoxContainer.new()
	media_col.add_child(m_hdr)
	var m_title := Label.new()
	m_title.text = "Media"
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	m_title.add_theme_font_size_override("font_size", 16)
	m_hdr.add_child(m_title)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 12)
	media_col.add_child(m_row)
	var fav_star := NightwireIcon.new()
	fav_star.icon_kind = NightwireIcon.IconKind.STAR_FILLED
	fav_star.icon_color = NightwirePalette.ACCENT_GOLD
	fav_star.custom_minimum_size = Vector2(28, 28)
	m_row.add_child(fav_star)

	_media_summary = Label.new()
	_media_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_media_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_media_summary.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	_media_summary.add_theme_font_size_override("font_size", 13)
	m_row.add_child(_media_summary)

	# Card 4: Achievements
	var ach_card := _make_card()
	cards_col.add_child(ach_card)
	var ach_col := VBoxContainer.new()
	ach_col.add_theme_constant_override("separation", 10)
	ach_card.add_child(ach_col)

	var a_title := Label.new()
	a_title.text = "Achievements"
	a_title.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	a_title.add_theme_font_size_override("font_size", 16)
	ach_col.add_child(a_title)

	var a_desc := Label.new()
	a_desc.text = "Uncover NIGHTWIRE's secrets and unlock exclusive rewards! Replay episodes to discover hidden branches."
	a_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a_desc.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	a_desc.add_theme_font_size_override("font_size", 13)
	ach_col.add_child(a_desc)

	var ep_pair := _make_progress_row("Episode", ach_col)
	_ep_pct_label = ep_pair[0] as Label
	_ep_bar = ep_pair[1] as ColorRect

	var gen_pair := _make_progress_row("General", ach_col)
	_gen_pct_label = gen_pair[0] as Label
	_gen_bar = gen_pair[1] as ColorRect

	var notif_row := HBoxContainer.new()
	notif_row.add_theme_constant_override("separation", 10)
	ach_col.add_child(notif_row)

	var notif_txt_col := VBoxContainer.new()
	notif_txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notif_row.add_child(notif_txt_col)
	var n_t := Label.new()
	n_t.text = "Notifications"
	n_t.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	n_t.add_theme_font_size_override("font_size", 14)
	notif_txt_col.add_child(n_t)
	var n_s := Label.new()
	n_s.text = "Notifications for achievements"
	n_s.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	n_s.add_theme_font_size_override("font_size", 12)
	notif_txt_col.add_child(n_s)

	var toggle_btn := Button.new()
	toggle_btn.flat = true
	toggle_btn.custom_minimum_size = Vector2(56, 48)
	toggle_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	toggle_btn.pressed.connect(_on_toggle_ach_notifs)
	notif_row.add_child(toggle_btn)

	_ach_toggle_bg = PanelContainer.new()
	_ach_toggle_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_toggle_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_ach_toggle_bg.offset_left = -26
	_ach_toggle_bg.offset_top = -15
	_ach_toggle_bg.offset_right = 26
	_ach_toggle_bg.offset_bottom = 15
	toggle_btn.add_child(_ach_toggle_bg)

	_ach_toggle_knob = Control.new()
	_ach_toggle_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_toggle_knob.custom_minimum_size = Vector2(22, 22)
	var knob_panel := Panel.new()
	knob_panel.custom_minimum_size = Vector2(22, 22)
	var k_st := StyleBoxFlat.new()
	k_st.bg_color = NightwirePalette.SURFACE_WHITE
	k_st.set_corner_radius_all(11)
	knob_panel.add_theme_stylebox_override("panel", k_st)
	_ach_toggle_knob.add_child(knob_panel)
	toggle_btn.add_child(_ach_toggle_knob)

	# Card 5: Share
	var share_card := _make_card()
	cards_col.add_child(share_card)
	var share_btn := Button.new()
	share_btn.flat = true
	share_btn.custom_minimum_size = Vector2(0, 64)
	share_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	share_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	share_btn.pressed.connect(func() -> void: coming_soon_requested.emit("Share cards coming soon"))
	share_card.add_child(share_btn)

	var sh_col := VBoxContainer.new()
	sh_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh_col.add_theme_constant_override("separation", 4)
	share_btn.add_child(sh_col)
	var sh_t := Label.new()
	sh_t.text = "Share"
	sh_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh_t.add_theme_color_override("font_color", NightwirePalette.ACCENT_UNREAD_PINK)
	sh_t.add_theme_font_size_override("font_size", 16)
	sh_col.add_child(sh_t)
	var sh_s := Label.new()
	sh_s.text = "Let others know who you are and what you've achieved so far!"
	sh_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sh_s.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	sh_s.add_theme_font_size_override("font_size", 13)
	sh_col.add_child(sh_s)

	EventBus.player_profile_updated.connect(_on_updated)
	EventBus.runtime_updated.connect(_on_updated)
	EventBus.achievement_awarded.connect(_on_ach_awarded)
	refresh_profile()


func _on_updated(_arg = null) -> void:
	refresh_profile()


func _on_ach_awarded(_id: String, _data: Dictionary) -> void:
	refresh_profile()


func refresh_profile() -> void:
	if not is_instance_valid(_bio_box):
		return
	var prof: Dictionary = SaveManager.get_player_profile()
	var dname := str(prof.get("display_name", "Investigator"))
	var pid := str(prof.get("player_id", "local"))
	_name_label.text = dname
	_awards_value.text = "Level %d" % int(prof.get("level", 1))

	_avatar.ring_color = _frame_color_for(str(prof.get("frame_id", "default")))
	_banner.color = _bg_color_for(str(prof.get("background_id", "default")))
	_avatar.configure(dname, "", _avatar_seed_for(prof, pid))

	for c in _bio_box.get_children():
		c.queue_free()
	var bio: Dictionary = prof.get("bio", {})
	for row_spec in BIO_ROWS:
		var key_name: String = str(row_spec[0])
		var label_txt: String = str(row_spec[1])
		var val := str(bio.get(key_name, ""))

		var row_btn := Button.new()
		row_btn.flat = true
		row_btn.custom_minimum_size = Vector2(0, 48)
		row_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		row_btn.pressed.connect(func() -> void: customize_requested.emit())
		_bio_box.add_child(row_btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row_btn.add_child(row)

		var k_lbl := Label.new()
		k_lbl.text = val if (key_name == "status_quote" and not val.is_empty()) else label_txt
		k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY if key_name == "status_quote" else NightwirePalette.TEXT_DARK_PRIMARY)
		k_lbl.add_theme_font_size_override("font_size", 14)
		row.add_child(k_lbl)

		if key_name != "status_quote":
			var v_lbl := Label.new()
			v_lbl.text = val if not val.is_empty() else "..."
			v_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
			v_lbl.add_theme_font_size_override("font_size", 14)
			row.add_child(v_lbl)

		var chev := NightwireIcon.new()
		chev.icon_kind = NightwireIcon.IconKind.CHEVRON_RIGHT
		chev.icon_color = NightwirePalette.TEXT_DARK_SECONDARY
		chev.custom_minimum_size = Vector2(14, 14)
		chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(chev)

	var own_panel := str(bio.get("own_panel", ""))
	if not own_panel.is_empty():
		var op_lbl := Label.new()
		op_lbl.text = own_panel
		op_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		op_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
		op_lbl.add_theme_font_size_override("font_size", 13)
		_bio_box.add_child(op_lbl)

	# Media summary
	var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
	var bookmarks: Dictionary = snap.get("bookmarked_gallery", {})
	var count := 0
	for cid in bookmarks.keys():
		var arr: Variant = bookmarks[cid]
		if typeof(arr) == TYPE_ARRAY:
			count += arr.size()
	if count > 0:
		_media_summary.text = "%d bookmarked gallery item%s" % [count, "s" if count != 1 else ""]
	else:
		_media_summary.text = "Bookmark your favorite media content for it to show up here"

	# Achievements progress
	var all_ach: Dictionary = EpisodeRuntime.get_achievements_definitions()
	var unlocked_ach: Array = snap.get("achievements", [])
	var ep_total := 0
	var ep_done := 0
	for aid in all_ach.keys():
		var def: Dictionary = all_ach[aid]
		if str(def.get("scope", "episode")) == "episode":
			ep_total += 1
			if unlocked_ach.has(aid):
				ep_done += 1
	var ep_pct := int(round(100.0 * float(ep_done) / float(maxi(1, ep_total)))) if ep_total > 0 else 0
	var gen_pct := int(round(100.0 * float(unlocked_ach.size()) / float(maxi(1, all_ach.size())))) if not all_ach.is_empty() else 0
	_ep_pct_label.text = "%d%%" % ep_pct
	_gen_pct_label.text = "%d%%" % gen_pct
	_ep_bar.custom_minimum_size = Vector2(maxf(4.0, 260.0 * float(ep_pct) / 100.0), 4.0)
	_gen_bar.custom_minimum_size = Vector2(maxf(4.0, 260.0 * float(gen_pct) / 100.0), 4.0)

	# Achievement toggle style
	var prefs: Dictionary = prof.get("preferences", {})
	var on := bool(prefs.get("achievement_notifications", false))
	var tst := StyleBoxFlat.new()
	tst.bg_color = NightwirePalette.ACCENT_CYAN_TOGGLE if on else Color("#C8CDD8")
	tst.set_corner_radius_all(15)
	_ach_toggle_bg.add_theme_stylebox_override("panel", tst)
	_ach_toggle_knob.position = Vector2(26.0 if on else 4.0, 4.0)


func _on_toggle_ach_notifs() -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var prefs: Dictionary = prof.get("preferences", {}).duplicate(true)
	prefs["achievement_notifications"] = not bool(prefs.get("achievement_notifications", false))
	SaveManager.update_player_profile({"preferences": prefs})
	refresh_profile()


func _make_card() -> PanelContainer:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.SURFACE_WHITE
	st.border_color = NightwirePalette.DIVIDER_LIGHT
	st.set_border_width_all(1)
	st.set_corner_radius_all(14)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", st)
	return card


func _make_progress_row(label_text: String, parent_box: VBoxContainer) -> Array:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	parent_box.add_child(col)

	var row := HBoxContainer.new()
	col.add_child(row)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_PRIMARY)
	lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(lbl)

	var pct := Label.new()
	pct.text = "0%"
	pct.add_theme_color_override("font_color", NightwirePalette.TEXT_DARK_SECONDARY)
	pct.add_theme_font_size_override("font_size", 14)
	row.add_child(pct)

	var track := ColorRect.new()
	track.color = Color("#E5E7EE")
	track.custom_minimum_size = Vector2(260, 4)
	col.add_child(track)

	var fill := ColorRect.new()
	fill.color = NightwirePalette.ACCENT_CYAN_TOGGLE
	fill.custom_minimum_size = Vector2(4, 4)
	track.add_child(fill)

	return [pct, fill]


static func _frame_color_for(frame_id: String) -> Color:
	match frame_id:
		"gold":
			return NightwirePalette.ACCENT_GOLD
		"cyan":
			return NightwirePalette.ACCENT_CYAN_TOGGLE
		"crimson":
			return NightwirePalette.ACCENT_UNREAD_PINK
		"violet":
			return NightwirePalette.ACCENT_PURPLE
		"silver":
			return Color("#C7CEDE")
		_:
			return NightwirePalette.SURFACE_WHITE


static func _bg_color_for(bg_id: String) -> Color:
	match bg_id:
		"pine":
			return Color("#223832")
		"dusk":
			return Color("#3B2D4E")
		"amber_sky":
			return Color("#4E352B")
		"midnight":
			return Color("#161B2E")
		_:
			return Color("#2C354D")


static func _avatar_seed_for(prof: Dictionary, fallback_pid: String) -> String:
	var aid := str(prof.get("avatar_id", "default"))
	return fallback_pid if aid == "default" else aid
