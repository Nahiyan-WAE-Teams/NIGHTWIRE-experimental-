extends Control
## Root application controller orchestrating NIGHTWIRE's live startup & presentation flow:
## SplashScreen -> TitleScreen -> Intro VideoPlayerScreen (new game) -> AppShell (Messenger & investigation).

enum Stage {
	SPLASH,
	TITLE,
	INTRO_VIDEO,
	GAME,
}

@export var auto_advance_splash: bool = true
@export var title_delay_sec: float = 0.75

var _stage: Stage = Stage.SPLASH
var _splash: SplashScreen
var _title: TitleScreen
var _video: VideoPlayerScreen
var _shell: AppShell
var _toast: ToastBanner
var _pending_manifest: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var base_bg := ColorRect.new()
	base_bg.color = NightwirePalette.BG_SPLASH_BLACK
	base_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base_bg)

	_splash = SplashScreen.new()
	_splash.auto_advance = auto_advance_splash
	_splash.splash_finished.connect(_on_splash_finished)
	add_child(_splash)

	_title = TitleScreen.new()
	_title.visible = false
	_title.start_story_requested.connect(_on_start_story_requested)
	add_child(_title)

	_video = VideoPlayerScreen.new()
	_video.visible = false
	_video.intro_finished.connect(_on_intro_finished)
	add_child(_video)

	_shell = AppShell.new()
	_shell.visible = false
	_shell.restart_story_requested.connect(_on_restart_story_requested)
	_shell.reset_episode_requested.connect(_on_reset_episode_requested)
	add_child(_shell)

	_toast = ToastBanner.new()
	add_child(_toast)

	EventBus.episode_load_failed.connect(_on_episode_load_failed)
	EventBus.error_reported.connect(_on_error_reported)

	# Pre-discover bundled/downloaded catalog in background while Splash shows
	EpisodeCatalogManager.ensure_default_catalog_installed()
	_splash.mark_startup_ready()


func get_current_stage() -> Stage:
	return _stage


func skip_splash() -> void:
	if _stage == Stage.SPLASH:
		_on_splash_finished()


func get_splash_screen() -> SplashScreen:
	return _splash


func get_title_screen() -> TitleScreen:
	return _title


func get_video_screen() -> VideoPlayerScreen:
	return _video


func get_app_shell() -> AppShell:
	return _shell


func _on_splash_finished() -> void:
	if _stage != Stage.SPLASH:
		return
	_show_title()


func _show_title() -> void:
	_stage = Stage.TITLE
	_splash.visible = false
	_video.visible = false
	_shell.visible = false
	_title.visible = true
	await _title.prepare_catalog(title_delay_sec)


func _on_start_story_requested(manifest: Dictionary, is_continue: bool) -> void:
	_pending_manifest = manifest
	var ep_id := str(manifest.get("episode_id", ""))
	if ep_id.is_empty():
		_toast.show_toast("No playable episode package installed.")
		await _title.prepare_catalog(0.2)
		return

	SaveManager.update_player_profile({"active_episode_id": ep_id})

	if not is_continue:
		_stage = Stage.INTRO_VIDEO
		_splash.visible = false
		_title.visible = false
		_shell.visible = false
		_video.visible = true
		_video.play_intro_for_manifest(manifest)
	else:
		await _enter_game_for_manifest(manifest)


func _on_intro_finished() -> void:
	if _stage != Stage.INTRO_VIDEO:
		return
	await _enter_game_for_manifest(_pending_manifest)


func _enter_game_for_manifest(manifest: Dictionary) -> void:
	var ep_id := str(manifest.get("episode_id", ""))
	if ep_id.is_empty():
		await _show_title()
		return

	_stage = Stage.GAME
	_splash.visible = false
	_title.visible = false
	_video.visible = false
	_shell.reset_to_messenger()
	_shell.visible = true

	var res := await EpisodeCatalogManager.load_installed_episode(ep_id, "slot_0")
	if not bool(res.get("ok", false)):
		_toast.show_toast(str(res.get("error", "Failed to start episode")))
		await _show_title()


func _on_restart_story_requested() -> void:
	MediaPlaybackService.stop_all()
	await _show_title()


func _on_reset_episode_requested() -> void:
	MediaPlaybackService.stop_all()
	var ep_id := str(_pending_manifest.get("episode_id", ""))
	if ep_id.is_empty():
		var snap: Dictionary = EpisodeRuntime.get_state_snapshot()
		ep_id = str(snap.get("episode_id", ""))
	if not ep_id.is_empty():
		SaveManager.reset_episode_slot(ep_id, "slot_0")
		var manifest := EpisodeCatalogManager.get_preferred_launch_episode()
		if not manifest.is_empty():
			_pending_manifest = manifest
			await _enter_game_for_manifest(manifest)
			return
	await _show_title()


func _on_episode_load_failed(_episode_id: String, reason: String) -> void:
	if not reason.is_empty():
		_toast.show_toast(reason)


func _on_error_reported(_context: String, user_message: String) -> void:
	if _stage != Stage.GAME and not user_message.is_empty():
		_toast.show_toast(user_message)
