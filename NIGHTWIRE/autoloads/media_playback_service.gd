extends Node
## Unified GDScript media service API for audio playback and hardware-decoded MP4 video.

var _audio_player: AudioStreamPlayer
var _current_media_id: String = ""
var _current_media_type: String = ""


func _ready() -> void:
	_audio_player = AudioStreamPlayer.new()
	add_child(_audio_player)
	_audio_player.finished.connect(_on_audio_finished)


func play_audio_file(media_id: String, local_path: String) -> Dictionary:
	if local_path.is_empty() or not FileAccess.file_exists(local_path):
		var msg := "Audio file unavailable for media '%s'" % media_id
		EventBus.media_playback_failed.emit(media_id, msg)
		return {"ok": false, "error": msg}

	var stream: AudioStream = ResourceLoader.load(local_path) as AudioStream
	if stream == null:
		var err_msg := "Unsupported audio stream at '%s'" % local_path
		EventBus.media_playback_failed.emit(media_id, err_msg)
		return {"ok": false, "error": err_msg}

	_current_media_id = media_id
	_current_media_type = "audio"
	_audio_player.stream = stream
	_audio_player.play()
	EventBus.media_playback_started.emit(media_id, "audio")
	return {"ok": true}


func play_video_file(media_id: String, local_path: String, loop: bool = false) -> Dictionary:
	if local_path.is_empty() or not FileAccess.file_exists(local_path):
		var msg := "Video file unavailable for media '%s'" % media_id
		EventBus.media_playback_failed.emit(media_id, msg)
		return {"ok": false, "error": msg}

	var res := AndroidMediaBridge.play_mp4(local_path, loop)
	if not res.get("ok", false):
		EventBus.media_playback_failed.emit(media_id, str(res.get("error", "Video playback unavailable")))
		return res

	_current_media_id = media_id
	_current_media_type = "video"
	EventBus.media_playback_started.emit(media_id, "video")
	return {"ok": true}


func stop_all() -> void:
	if _audio_player and _audio_player.playing:
		_audio_player.stop()
	AndroidMediaBridge.stop_video()
	_current_media_id = ""
	_current_media_type = ""


func _on_audio_finished() -> void:
	if not _current_media_id.is_empty():
		var finished_id := _current_media_id
		_current_media_id = ""
		_current_media_type = ""
		EventBus.media_playback_finished.emit(finished_id, "audio")
