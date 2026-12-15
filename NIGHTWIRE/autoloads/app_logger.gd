extends Node
## Ring-buffered diagnostic logger writing app-private logs to user://logs/.
## Avoids exposing internal file paths or stack traces to players.

const LOG_DIR := "user://logs"
const LOG_FILE := "user://logs/nightwire.log"
const MAX_MEMORY_ENTRIES := 300

var _entries: Array[Dictionary] = []
var _file_logging_enabled: bool = true


func _ready() -> void:
	_ensure_log_dir()
	info("AppLogger", "NIGHTWIRE logger initialized (version %s)" % ProjectSettings.get_setting("application/config/version", "0.1.0"))


func set_file_logging_enabled(enabled: bool) -> void:
	_file_logging_enabled = enabled


func info(tag: String, message: String) -> void:
	_record("INFO", tag, message)


func warn(tag: String, message: String) -> void:
	_record("WARN", tag, message)


func error(tag: String, message: String, user_safe_message: String = "") -> void:
	_record("ERROR", tag, message)
	if not user_safe_message.is_empty() and EventBus:
		EventBus.error_reported.emit(tag, user_safe_message)


func get_recent_entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func clear_memory_entries() -> void:
	_entries.clear()


func _record(level: String, tag: String, message: String) -> void:
	var timestamp := Time.get_datetime_string_from_system(true)
	var entry := {
		"timestamp": timestamp,
		"level": level,
		"tag": tag,
		"message": message,
	}
	_entries.append(entry)
	if _entries.size() > MAX_MEMORY_ENTRIES:
		_entries.pop_front()

	var line := "[%s] [%s] [%s] %s" % [timestamp, level, tag, message]
	if level == "ERROR":
		push_error(line)
	elif level == "WARN":
		push_warning(line)
	else:
		print(line)

	if _file_logging_enabled:
		_append_to_file(line)


func _ensure_log_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))


func _append_to_file(line: String) -> void:
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE
	var file := FileAccess.open(LOG_FILE, mode)
	if file == null:
		return
	file.seek_end()
	file.store_line(line)
	file.close()
