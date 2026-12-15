extends Control
## Root application shell (Phase 1 foundation).
## Subscribes to EventBus and SaveManager without hardcoding story content.

@onready var _status_label: Label = %StatusLabel
@onready var _toast_panel: PanelContainer = %ErrorToastPanel
@onready var _toast_label: Label = %ErrorToastLabel


func _ready() -> void:
	_toast_panel.visible = false
	EventBus.episode_load_started.connect(_on_episode_load_started)
	EventBus.episode_ready.connect(_on_episode_ready)
	EventBus.episode_load_failed.connect(_on_episode_load_failed)
	EventBus.error_reported.connect(_on_error_reported)

	var profile := SaveManager.get_player_profile()
	_status_label.text = "NIGHTWIRE Runtime Foundation\nPlayer ID: %s\nAwaiting Phase 5 Screen Binding" % str(profile.get("player_id", "local"))


func _on_episode_load_started(episode_id: String, version: String) -> void:
	_status_label.text = "Loading episode %s (%s)..." % [episode_id, version]


func _on_episode_ready(episode_id: String, version: String, metadata: Dictionary) -> void:
	_status_label.text = "Episode ready: %s v%s" % [str(metadata.get("title", episode_id)), version]


func _on_episode_load_failed(_episode_id: String, reason: String) -> void:
	_show_toast(reason)


func _on_error_reported(_context: String, user_message: String) -> void:
	_show_toast(user_message)


func _show_toast(message: String) -> void:
	_toast_label.text = message
	_toast_panel.visible = true
	await get_tree().create_timer(3.5).timeout
	if is_instance_valid(_toast_panel):
		_toast_panel.visible = false
