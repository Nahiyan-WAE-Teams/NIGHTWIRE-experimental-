class_name AndroidMediaBridge
extends RefCounted
## Replaceable bridge to the Android Media3 / ExoPlayer Godot plugin ("NightwireMediaPlugin").
## Never fakes video playback with static images or timers.

const PLUGIN_SINGLETON_NAME := "NightwireMediaPlugin"


static func is_native_video_supported() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_SINGLETON_NAME)


static func play_mp4(local_file_path: String, loop: bool = false) -> Dictionary:
	if not is_native_video_supported():
		return {
			"ok": false,
			"error": "Android Media3/ExoPlayer plugin '%s' is not available on platform '%s'" % [PLUGIN_SINGLETON_NAME, OS.get_name()],
		}
	var plugin := Engine.get_singleton(PLUGIN_SINGLETON_NAME)
	var abs_path := ProjectSettings.globalize_path(local_file_path)
	plugin.call("playVideo", abs_path, loop)
	return {"ok": true}


static func pause_video() -> void:
	if is_native_video_supported():
		Engine.get_singleton(PLUGIN_SINGLETON_NAME).call("pauseVideo")


static func resume_video() -> void:
	if is_native_video_supported():
		Engine.get_singleton(PLUGIN_SINGLETON_NAME).call("resumeVideo")


static func stop_video() -> void:
	if is_native_video_supported():
		Engine.get_singleton(PLUGIN_SINGLETON_NAME).call("stopVideo")
