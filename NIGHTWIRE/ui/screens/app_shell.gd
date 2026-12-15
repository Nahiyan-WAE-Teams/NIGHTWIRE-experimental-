class_name AppShell
extends Control
## Main in-game presentation shell wiring Messenger, Player Profile, Apps, Shop,
## Chat, Character Profile, Customize, Call overlay, Settings Drawer, Notification Banner,
## and bottom tab navigation cleanly around EpisodeRuntime and SaveManager.

signal restart_story_requested
signal reset_episode_requested

var _tab_container: Control
var _messenger: MessengerScreen
var _player_profile: PlayerProfileScreen
var _apps: AppsScreen
var _shop: ShopScreen

var _bottom_nav_panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_icons: Array[NightwireIcon] = []
var _tab_labels: Array[Label] = []
var _chat_unread_dot: Panel
var _currency_hud_wrap: SafeAreaContainer

var _chat_screen: ChatScreen
var _char_profile_screen: CharacterProfileScreen
var _customize_screen: CustomizeProfileScreen
var _call_screen: CallScreen
var _settings_drawer: SettingsDrawer
var _notification_banner: NotificationBanner
var _toast_banner: ToastBanner
var _ending_modal: ColorRect
var _ending_title_lbl: Label
var _ending_summary_lbl: Label

var _active_tab: int = 0
var _previous_non_shop_tab: int = 0

const TAB_SPECS: Array[Array] = [
	["Chat", NightwireIcon.IconKind.CHAT_TAB],
	["Profile", NightwireIcon.IconKind.PROFILE_TAB],
	["Apps", NightwireIcon.IconKind.APPS_TAB],
	["Shop", NightwireIcon.IconKind.SHOP_TAB],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var main_col := VBoxContainer.new()
	main_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_col.add_theme_constant_override("separation", 0)
	add_child(main_col)

	# Tab Content Host
	_tab_container = Control.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_col.add_child(_tab_container)

	_messenger = MessengerScreen.new()
	_messenger.chat_selected.connect(open_chat_by_id)
	_messenger.settings_requested.connect(_open_settings)
	_messenger.coming_soon_requested.connect(func() -> void: _show_toast("Coming soon"))
	_tab_container.add_child(_messenger)

	_player_profile = PlayerProfileScreen.new()
	_player_profile.visible = false
	_player_profile.customize_requested.connect(_open_customize)
	_player_profile.coming_soon_requested.connect(func(msg: String) -> void: _show_toast(msg))
	_tab_container.add_child(_player_profile)

	_apps = AppsScreen.new()
	_apps.visible = false
	_apps.settings_requested.connect(_open_settings)
	_apps.coming_soon_requested.connect(func(msg: String) -> void: _show_toast(msg))
	_tab_container.add_child(_apps)

	# Persistent Bottom 4-Tab Bar (Chat | Profile | Apps | Shop)
	_bottom_nav_panel = PanelContainer.new()
	var nav_style := StyleBoxFlat.new()
	nav_style.bg_color = NightwirePalette.SURFACE_WHITE
	nav_style.border_color = NightwirePalette.DIVIDER_LIGHT
	nav_style.border_width_top = 1
	nav_style.content_margin_top = 10
	nav_style.content_margin_bottom = 10
	_bottom_nav_panel.add_theme_stylebox_override("panel", nav_style)
	main_col.add_child(_bottom_nav_panel)

	var nav_safe := SafeAreaContainer.new()
	nav_safe.respect_top = false
	nav_safe.extra_bottom_padding = 4
	_bottom_nav_panel.add_child(nav_safe)

	var nav_row := HBoxContainer.new()
	nav_row.custom_minimum_size = Vector2(0, 60)
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_safe.add_child(nav_row)

	for i in TAB_SPECS.size():
		var spec: Array = TAB_SPECS[i]
		var tab_title: String = str(spec[0])
		var kind: NightwireIcon.IconKind = spec[1]
		var idx: int = i

		var btn := Button.new()
		btn.flat = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.pressed.connect(func() -> void: select_tab(idx))
		nav_row.add_child(btn)

		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		btn.add_child(v)

		var ico_wrap := CenterContainer.new()
		ico_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ico_wrap)

		var ico_holder := Control.new()
		ico_holder.custom_minimum_size = Vector2(30, 30)
		ico_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico_wrap.add_child(ico_holder)

		var ico := NightwireIcon.new()
		ico.icon_kind = kind
		ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico_holder.add_child(ico)
		_tab_icons.append(ico)

		if idx == 0:
			_chat_unread_dot = Panel.new()
			_chat_unread_dot.visible = false
			_chat_unread_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_chat_unread_dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			_chat_unread_dot.offset_left = -6
			_chat_unread_dot.offset_top = -1
			_chat_unread_dot.offset_right = 2
			_chat_unread_dot.offset_bottom = 7
			var dst := StyleBoxFlat.new()
			dst.bg_color = NightwirePalette.ACCENT_UNREAD_PINK
			dst.set_corner_radius_all(4)
			_chat_unread_dot.add_theme_stylebox_override("panel", dst)
			ico_holder.add_child(_chat_unread_dot)

		var lbl := Label.new()
		lbl.text = tab_title
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 13)
		v.add_child(lbl)
		_tab_labels.append(lbl)
		_tab_buttons.append(btn)

	# Full-screen Push Screens & Modals
	_chat_screen = ChatScreen.new()
	_chat_screen.back_requested.connect(_close_chat)
	_chat_screen.profile_requested.connect(_open_character_profile)
	add_child(_chat_screen)

	_char_profile_screen = CharacterProfileScreen.new()
	_char_profile_screen.back_requested.connect(_close_character_profile)
	add_child(_char_profile_screen)

	_customize_screen = CustomizeProfileScreen.new()
	_customize_screen.closed.connect(_on_customize_closed)
	add_child(_customize_screen)

	_shop = ShopScreen.new()
	_shop.back_requested.connect(_close_shop)
	_shop.coming_soon_requested.connect(func(msg: String) -> void: _show_toast(msg))
	add_child(_shop)

	# Persistent Top-Right Currency HUD (Messenger, Profile, Apps, Chat, Customize, Shop)
	_currency_hud_wrap = SafeAreaContainer.new()
	_currency_hud_wrap.respect_bottom = false
	_currency_hud_wrap.extra_top_padding = 6
	_currency_hud_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_currency_hud_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_currency_hud_wrap.offset_left = -190
	_currency_hud_wrap.offset_top = 0
	_currency_hud_wrap.offset_right = -12
	_currency_hud_wrap.offset_bottom = 64
	add_child(_currency_hud_wrap)

	var hud := CurrencyHud.new()
	_currency_hud_wrap.add_child(hud)

	# Call, Ending, Drawer, Notification Banner, and Toast Overlays (highest z-order)
	_call_screen = CallScreen.new()
	add_child(_call_screen)

	_build_ending_modal()

	_settings_drawer = SettingsDrawer.new()
	_settings_drawer.reset_episode_requested.connect(func() -> void: reset_episode_requested.emit())
	_settings_drawer.restart_story_requested.connect(func() -> void: restart_story_requested.emit())
	_settings_drawer.save_load_requested.connect(func(msg: String) -> void: _show_toast(msg))
	_settings_drawer.coming_soon_requested.connect(func(msg: String) -> void: _show_toast(msg))
	add_child(_settings_drawer)

	_notification_banner = NotificationBanner.new()
	_notification_banner.banner_tapped.connect(_on_banner_tapped)
	add_child(_notification_banner)

	_toast_banner = ToastBanner.new()
	add_child(_toast_banner)

	EventBus.notification_pushed.connect(_on_notification_pushed)
	EventBus.message_delivered.connect(_on_message_delivered)
	EventBus.runtime_updated.connect(_on_runtime_updated)
	EventBus.episode_ready.connect(_on_episode_ready)
	EventBus.achievement_awarded.connect(_on_achievement_awarded)
	EventBus.episode_completed.connect(_on_episode_completed)
	EventBus.call_state_changed.connect(_on_call_state_changed)
	EventBus.error_reported.connect(_on_error_reported)

	select_tab(0)
	_refresh_unread_badge()


func select_tab(idx: int) -> void:
	if idx == 3:
		_previous_non_shop_tab = _active_tab if _active_tab < 3 else 0
		_shop.visible = true
		_update_currency_visibility()
		return
	_shop.visible = false
	_active_tab = idx
	_messenger.visible = idx == 0
	_player_profile.visible = idx == 1
	_apps.visible = idx == 2

	if idx == 0:
		_messenger.refresh_chats()
	elif idx == 1:
		_player_profile.refresh_profile()
	elif idx == 2:
		_apps.refresh_apps()

	for i in _tab_icons.size():
		var active := i == idx
		var col := NightwirePalette.TEXT_DARK_PRIMARY if active else NightwirePalette.TEXT_DARK_SECONDARY
		_tab_icons[i].icon_color = col
		_tab_labels[i].add_theme_color_override("font_color", col)
	_update_currency_visibility()


func reset_to_messenger() -> void:
	_chat_screen.visible = false
	_char_profile_screen.visible = false
	_customize_screen.visible = false
	_shop.visible = false
	_call_screen.visible = false
	_settings_drawer.visible = false
	_ending_modal.visible = false
	select_tab(0)
	_refresh_unread_badge()


func open_chat_by_id(chat_id: String) -> void:
	if chat_id.is_empty():
		return
	_char_profile_screen.visible = false
	_customize_screen.visible = false
	_shop.visible = false
	_chat_screen.open_chat(chat_id)
	_update_currency_visibility()
	_refresh_unread_badge()


func get_active_tab_name() -> String:
	return str(TAB_SPECS[_active_tab][0])


func is_chat_open() -> bool:
	return _chat_screen.visible


func get_messenger_screen() -> MessengerScreen:
	return _messenger


func get_chat_screen() -> ChatScreen:
	return _chat_screen


func get_notification_banner() -> NotificationBanner:
	return _notification_banner


func _close_chat() -> void:
	_chat_screen.visible = false
	_messenger.refresh_chats()
	_refresh_unread_badge()
	_update_currency_visibility()


func _open_character_profile(char_id: String) -> void:
	_char_profile_screen.open_character(char_id)
	_update_currency_visibility()


func _close_character_profile() -> void:
	_char_profile_screen.visible = false
	_update_currency_visibility()


func _open_customize() -> void:
	_customize_screen.open_customize()
	_update_currency_visibility()


func _on_customize_closed() -> void:
	_player_profile.refresh_profile()
	_update_currency_visibility()


func _close_shop() -> void:
	_shop.visible = false
	select_tab(_previous_non_shop_tab)


func _open_settings() -> void:
	_settings_drawer.open_drawer()


func _on_banner_tapped(chat_id: String) -> void:
	if not chat_id.is_empty():
		open_chat_by_id(chat_id)


func _on_notification_pushed(payload: Dictionary) -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var prefs: Dictionary = prof.get("preferences", {})
	if not bool(prefs.get("notifications", true)):
		return

	var title := str(payload.get("title", "NIGHTWIRE"))
	var body := str(payload.get("body", "New message"))
	var cid := str(payload.get("chat_id", ""))
	if _chat_screen.visible and not cid.is_empty():
		return

	var av_path := ""
	var seed_id := cid
	if not cid.is_empty():
		var chats: Dictionary = EpisodeRuntime.get_chats()
		var chat: Dictionary = chats.get(cid, {})
		var av_media := str(chat.get("avatar_media_id", ""))
		var manifest: Dictionary = EpisodeRuntime.get_manifest()
		av_path = MediaProvider.resolve_episode_asset(
			str(manifest.get("episode_id", "")),
			str(manifest.get("version", "")),
			manifest,
			av_media
		)
	_notification_banner.show_notification(title, body, cid, av_path, seed_id)


func _on_message_delivered(chat_id: String, msg: Dictionary) -> void:
	_refresh_unread_badge()
	if _chat_screen.visible:
		return
	var sender_id := str(msg.get("sender_id", ""))
	if sender_id == "player" or sender_id.is_empty():
		return
	# If the banner isn't already triggered by an explicit push_notification effect,
	# display subtle banner for background messages once messenger is visible.
	if not _notification_banner.visible and visible:
		var prof: Dictionary = SaveManager.get_player_profile()
		var prefs: Dictionary = prof.get("preferences", {})
		if not bool(prefs.get("notifications", true)):
			return
		var chats: Dictionary = EpisodeRuntime.get_chats()
		var chat: Dictionary = chats.get(chat_id, {})
		var title := EpisodeRuntime.resolve_character_display_name(sender_id)
		var body := str(msg.get("text", "New message"))
		var manifest: Dictionary = EpisodeRuntime.get_manifest()
		var chars: Dictionary = EpisodeRuntime.get_characters()
		var ch_def: Dictionary = chars.get(sender_id, {})
		var av_path := MediaProvider.resolve_episode_asset(
			str(manifest.get("episode_id", "")),
			str(manifest.get("version", "")),
			manifest,
			str(ch_def.get("avatar_media_id", ""))
		)
		_notification_banner.show_notification(title, body, chat_id, av_path, str(chat.get("id", chat_id)))


func _on_runtime_updated(_snapshot: Dictionary) -> void:
	_refresh_unread_badge()


func _on_episode_ready(_id: String, _ver: String, _meta: Dictionary) -> void:
	_refresh_unread_badge()
	_messenger.refresh_chats()
	_player_profile.refresh_profile()
	_apps.refresh_apps()


func _on_achievement_awarded(_ach_id: String, ach_data: Dictionary) -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	var prefs: Dictionary = prof.get("preferences", {})
	if bool(prefs.get("achievement_notifications", false)):
		_show_toast("Achievement unlocked: %s" % str(ach_data.get("title", "Award")))


func _on_episode_completed(_ending_id: String, ending_data: Dictionary) -> void:
	_ending_title_lbl.text = str(ending_data.get("title", "Episode Complete"))
	_ending_summary_lbl.text = str(ending_data.get("summary", "You reached an ending for this episode."))
	_ending_modal.visible = true


func _on_call_state_changed(_cid: String, _state_name: String, _data: Dictionary) -> void:
	_update_currency_visibility()


func _on_error_reported(_context: String, user_message: String) -> void:
	if visible and not user_message.is_empty():
		_show_toast(user_message)


func _refresh_unread_badge() -> void:
	if not is_instance_valid(_chat_unread_dot):
		return
	var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
	var unreads: Dictionary = snap.get("unread_counts", {})
	var total := 0
	for cid in unreads.keys():
		total += int(unreads[cid])
	_chat_unread_dot.visible = total > 0


func _update_currency_visibility() -> void:
	var hide_hud := _call_screen.visible or _char_profile_screen.visible
	_currency_hud_wrap.visible = not hide_hud


func _show_toast(message: String) -> void:
	_toast_banner.show_toast(message)


func _build_ending_modal() -> void:
	_ending_modal = ColorRect.new()
	_ending_modal.visible = false
	_ending_modal.color = Color(0.0, 0.0, 0.0, 0.76)
	_ending_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ending_modal)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = NightwirePalette.BG_DARK_HEADER
	st.border_color = NightwirePalette.ACCENT_PURPLE
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 24
	st.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)

	var eyebrow := Label.new()
	eyebrow.text = "EPISODE COMPLETE"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_color_override("font_color", NightwirePalette.ACCENT_CYAN_TOGGLE)
	eyebrow.add_theme_font_size_override("font_size", 12)
	col.add_child(eyebrow)

	_ending_title_lbl = Label.new()
	_ending_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_title_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_ending_title_lbl.add_theme_font_size_override("font_size", 22)
	col.add_child(_ending_title_lbl)

	_ending_summary_lbl = Label.new()
	_ending_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ending_summary_lbl.add_theme_color_override("font_color", NightwirePalette.TEXT_MUTED_LIGHT)
	_ending_summary_lbl.add_theme_font_size_override("font_size", 14)
	col.add_child(_ending_summary_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	col.add_child(btn_row)

	var replay_btn := Button.new()
	replay_btn.text = "Replay Episode"
	replay_btn.custom_minimum_size = Vector2(130, 48)
	replay_btn.pressed.connect(func() -> void:
		_ending_modal.visible = false
		reset_episode_requested.emit()
	)
	btn_row.add_child(replay_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(100, 48)
	close_btn.pressed.connect(func() -> void: _ending_modal.visible = false)
	btn_row.add_child(close_btn)
