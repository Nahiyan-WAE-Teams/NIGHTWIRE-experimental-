class_name TestPhase5UiFlow
extends RefCounted
## Verifies Phase 5 screen binding, startup routing, bundled catalog loading,
## and absence of the Phase 1 placeholder screen.


static func run(host_node: Node) -> Array[String]:
	var failures: Array[String] = []

	var root_test_save := "user://test_phase5_saves"
	var root_test_cache := "user://test_phase5_cache"
	var root_test_eps := "user://test_phase5_episodes"
	SaveManager.set_save_root(root_test_save)
	MediaCacheManager.set_storage_roots(root_test_cache, root_test_eps)
	EpisodeRuntime.set_instant_mode(true)

	# 1. Verify bundled episode catalog installs and verifies cleanly
	var launch_manifest := EpisodeCatalogManager.get_preferred_launch_episode()
	if launch_manifest.is_empty():
		failures.append("Phase5: bundled catalog did not return a preferred launch episode")
		return failures

	# 2. Load res://ui/main.tscn and ensure no placeholder text remains anywhere
	var main_packed := ResourceLoader.load("res://ui/main.tscn") as PackedScene
	if main_packed == null:
		failures.append("Phase5: failed to load res://ui/main.tscn")
		return failures

	var main_inst := main_packed.instantiate()
	main_inst.auto_advance_splash = false
	main_inst.title_delay_sec = 0.0
	host_node.add_child(main_inst)
	await host_node.get_tree().process_frame

	var vp_size: Vector2 = main_inst.get_viewport_rect().size
	_assert_full_size(failures, "Main", main_inst, vp_size)

	var dumped_texts := _collect_all_label_texts(main_inst)
	for txt in dumped_texts:
		if "Awaiting Phase 5 Screen Binding" in txt or "NIGHTWIRE Runtime Foundation" in txt:
			failures.append("Phase5: placeholder text still rendered in ui/main.tscn: %s" % txt)

	# 3. Verify Splash -> Title -> Start Story -> Intro Video -> Messenger & Floating Notification
	if main_inst.get_current_stage() != main_inst.Stage.SPLASH:
		failures.append("Phase5: expected initial stage SPLASH")
	var splash: SplashScreen = main_inst.get_splash_screen()
	if not splash.visible:
		failures.append("Phase5: SplashScreen should be visible at cold launch")
	_assert_full_size(failures, "SplashScreen", splash, vp_size)
	for child in splash.get_children():
		if child is ColorRect:
			_assert_full_size(failures, "SplashScreen.bg", child as Control, vp_size)
			break

	main_inst.skip_splash()
	await host_node.get_tree().process_frame

	if main_inst.get_current_stage() != main_inst.Stage.TITLE:
		failures.append("Phase5: expected stage TITLE after splash")
	var title: TitleScreen = main_inst.get_title_screen()
	if not title.visible:
		failures.append("Phase5: TitleScreen should be visible after splash")
	if title.get_loaded_manifest().is_empty():
		failures.append("Phase5: TitleScreen did not bind preferred episode manifest")
	_assert_full_size(failures, "TitleScreen", title, vp_size)
	for child in title.get_children():
		if child is TitleBackdrop:
			_assert_full_size(failures, "TitleScreen.backdrop", child as Control, vp_size)
			break

	# Trigger Start Story -> Intro VideoPlayerScreen
	title.trigger_start_for_test()
	await host_node.get_tree().process_frame
	if main_inst.get_current_stage() != main_inst.Stage.INTRO_VIDEO:
		failures.append("Phase5: expected stage INTRO_VIDEO on Start story")
	var video: VideoPlayerScreen = main_inst.get_video_screen()
	if not video.visible:
		failures.append("Phase5: VideoPlayerScreen should be visible after Start story")
	_assert_full_size(failures, "VideoPlayerScreen", video, vp_size)

	# Complete intro -> AppShell + EpisodeRuntime started
	video._complete_intro()
	await host_node.get_tree().process_frame
	await host_node.get_tree().process_frame

	if main_inst.get_current_stage() != main_inst.Stage.GAME:
		failures.append("Phase5: expected stage GAME after intro finished")
	var shell: AppShell = main_inst.get_app_shell()
	if not shell.visible:
		failures.append("Phase5: AppShell should be visible in GAME stage")
	_assert_full_size(failures, "AppShell", shell, vp_size)
	if not EpisodeRuntime.is_episode_loaded():
		failures.append("Phase5: EpisodeRuntime should be loaded after entering GAME stage")

	var chats: Array[Dictionary] = EpisodeRuntime.get_visible_chats()
	if chats.is_empty():
		failures.append("Phase5: expected at least one visible chat in Messenger")
	else:
		var first_chat_id := str(chats[0].get("id", ""))
		shell.open_chat_by_id(first_chat_id)
		await host_node.get_tree().process_frame
		if not shell.is_chat_open():
			failures.append("Phase5: ChatScreen did not open for chat '%s'" % first_chat_id)
		_assert_full_size(failures, "ChatScreen", shell.get_chat_screen(), vp_size)
		shell._close_chat()
		await host_node.get_tree().process_frame

	# Verify NotificationBanner reacts to EventBus.notification_pushed
	EventBus.notification_pushed.emit({
		"title": "Test Dispatch",
		"body": "New chat request",
		"chat_id": "dm_maya",
	})
	await host_node.get_tree().process_frame
	if not shell.get_notification_banner().visible:
		failures.append("Phase5: NotificationBanner did not become visible on notification_pushed")

	# Verify bottom tabs switch cleanly
	for tab_idx in [1, 2, 3, 0]:
		shell.select_tab(tab_idx)
		await host_node.get_tree().process_frame

	main_inst.queue_free()
	await host_node.get_tree().process_frame
	EpisodeRuntime.set_instant_mode(false)
	return failures


static func _collect_all_label_texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	if node is Label:
		var lbl: Label = node
		out.append(lbl.text)
	elif node is RichTextLabel:
		var rtl: RichTextLabel = node
		out.append(rtl.text)
	for child in node.get_children():
		out.append_array(_collect_all_label_texts(child))
	return out


static func _assert_full_size(failures: Array[String], label: String, ctrl: Control, vp_size: Vector2) -> void:
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		failures.append("Phase5: invalid viewport size %s for %s" % [str(vp_size), label])
		return
	if ctrl.size.x < vp_size.x - 1.0 or ctrl.size.y < vp_size.y - 1.0:
		failures.append("Phase5: %s did not fill viewport (size=%s, expected=%s)" % [label, str(ctrl.size), str(vp_size)])

