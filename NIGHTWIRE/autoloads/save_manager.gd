extends Node
## Atomic, versioned persistence layer storing player profile and per-episode saves
## strictly separate from downloaded episode packages.

const SAVE_FORMAT_VERSION := 1
const DEFAULT_SAVE_ROOT := "user://saves"

var _save_root: String = DEFAULT_SAVE_ROOT
var _player_profile: Dictionary = {}


func _ready() -> void:
	_ensure_dir(_save_root)
	_player_profile = _load_or_init_player_profile()


func set_save_root(path: String) -> void:
	## Allows unit tests to isolate persistence into a temporary test directory.
	_save_root = path
	_ensure_dir(_save_root)
	_player_profile = _load_or_init_player_profile()


func get_player_profile() -> Dictionary:
	return _player_profile.duplicate(true)


func update_player_profile(patch: Dictionary) -> Dictionary:
	for k in patch.keys():
		_player_profile[k] = patch[k]
	_player_profile["updated_at_unix"] = int(Time.get_unix_time_from_system())
	_write_atomic_json(_profile_path(), _player_profile)
	EventBus.player_profile_updated.emit(get_player_profile())
	return get_player_profile()


func add_currency(currency: String, amount: int) -> void:
	if currency != "coins" and currency != "gems":
		return
	var cur := int(_player_profile.get(currency, 0))
	_player_profile[currency] = maxi(0, cur + amount)
	_player_profile["updated_at_unix"] = int(Time.get_unix_time_from_system())
	_write_atomic_json(_profile_path(), _player_profile)
	EventBus.player_profile_updated.emit(get_player_profile())


func save_episode_state(episode_id: String, slot_id: String, runtime_state: Dictionary) -> Dictionary:
	if not EpisodeSchema.is_valid_id(episode_id) or not EpisodeSchema.is_valid_id(slot_id):
		return {"ok": false, "error": "Invalid episode_id or slot_id"}
	var ep_dir := _episode_save_dir(episode_id)
	_ensure_dir(ep_dir)

	var envelope := {
		"save_format_version": SAVE_FORMAT_VERSION,
		"episode_id": episode_id,
		"episode_version": str(runtime_state.get("episode_version", "")),
		"slot_id": slot_id,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"state": runtime_state.duplicate(true),
	}
	var target := _episode_slot_path(episode_id, slot_id)
	var ok := _write_atomic_json(target, envelope)
	if ok:
		EventBus.save_updated.emit(episode_id, slot_id)
	return {"ok": ok, "path": target}


func load_episode_state(episode_id: String, slot_id: String, target_episode: Dictionary = {}) -> Dictionary:
	if not EpisodeSchema.is_valid_id(episode_id) or not EpisodeSchema.is_valid_id(slot_id):
		return {"ok": false, "error": "Invalid episode_id or slot_id"}

	var target := _episode_slot_path(episode_id, slot_id)
	var res := _read_json_with_backup_recovery(target)
	if not res.get("ok", false):
		return res

	var envelope: Dictionary = res["data"]
	var state: Dictionary = envelope.get("state", {})
	var recovered_from_backup := bool(res.get("recovered_from_backup", false))

	if not target_episode.is_empty():
		state = migrate_state_for_episode_update(state, target_episode)

	return {
		"ok": true,
		"save_format_version": int(envelope.get("save_format_version", SAVE_FORMAT_VERSION)),
		"saved_at_unix": int(envelope.get("saved_at_unix", 0)),
		"recovered_from_backup": recovered_from_backup,
		"state": state,
	}


func has_episode_save(episode_id: String, slot_id: String = "slot_0") -> bool:
	var target := _episode_slot_path(episode_id, slot_id)
	return FileAccess.file_exists(target) or FileAccess.file_exists(target + ".bak")


func reset_episode_slot(episode_id: String, slot_id: String = "slot_0") -> void:
	var target := _episode_slot_path(episode_id, slot_id)
	for p in [target, target + ".bak", target + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func migrate_state_for_episode_update(state: Dictionary, new_episode: Dictionary) -> Dictionary:
	## Preserves player progress across episode updates, resolving optional id_aliases
	## and ensuring current_node remains valid.
	var migrated := state.duplicate(true)
	var aliases: Dictionary = new_episode.get("migration_aliases", {})
	var node_aliases: Dictionary = aliases.get("nodes", {})
	var nodes: Dictionary = new_episode.get("nodes", {})

	var cur_node := str(migrated.get("current_node", ""))
	if node_aliases.has(cur_node):
		cur_node = str(node_aliases[cur_node])
	if not nodes.is_empty() and not nodes.has(cur_node):
		cur_node = str(new_episode.get("start_node", cur_node))
	migrated["current_node"] = cur_node
	migrated["episode_version"] = str(new_episode.get("version", migrated.get("episode_version", "")))
	return migrated


func _load_or_init_player_profile() -> Dictionary:
	var res := _read_json_with_backup_recovery(_profile_path())
	if res.get("ok", false):
		return res["data"]
	var fresh := {
		"save_format_version": SAVE_FORMAT_VERSION,
		"player_id": _generate_local_player_id(),
		"display_name": "Investigator",
		"level": 1,
		"coins": 0,
		"gems": 0,
		"avatar_id": "default",
		"frame_id": "default",
		"background_id": "default",
		"bio": {},
		"preferences": {
			"notifications": true,
			"sound_enabled": true,
			"vibration_enabled": true,
			"subtitles_enabled": false,
			"language": "English",
			"achievement_notifications": false,
		},
		"updated_at_unix": int(Time.get_unix_time_from_system()),
	}
	_write_atomic_json(_profile_path(), fresh)
	return fresh


func _profile_path() -> String:
	return _save_root.path_join("player_profile.json")


func _episode_save_dir(episode_id: String) -> String:
	return _save_root.path_join("episodes").path_join(episode_id)


func _episode_slot_path(episode_id: String, slot_id: String) -> String:
	return _episode_save_dir(episode_id).path_join("%s.json" % slot_id)


func _write_atomic_json(target_path: String, payload: Dictionary) -> bool:
	var dir_path := target_path.get_base_dir()
	_ensure_dir(dir_path)

	var tmp_path := target_path + ".tmp"
	var bak_path := target_path + ".bak"
	var json_str := JSON.stringify(payload, "\t")

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		AppLogger.error("SaveManager", "Failed to open temp save file %s" % tmp_path)
		return false
	f.store_string(json_str)
	f.flush()
	f.close()

	var abs_target := ProjectSettings.globalize_path(target_path)
	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	if FileAccess.file_exists(target_path):
		var copy_err := DirAccess.copy_absolute(abs_target, abs_bak)
		if copy_err != OK:
			AppLogger.warn("SaveManager", "Could not update backup file %s (err=%d)" % [bak_path, copy_err])

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_target)
	if rename_err != OK:
		AppLogger.error("SaveManager", "Atomic rename failed for %s (err=%d)" % [target_path, rename_err])
		return false
	return true


func _read_json_with_backup_recovery(target_path: String) -> Dictionary:
	var primary := _try_read_json_dict(target_path)
	if primary.get("ok", false):
		return {"ok": true, "data": primary["data"], "recovered_from_backup": false}

	var bak_path := target_path + ".bak"
	if FileAccess.file_exists(bak_path):
		var backup := _try_read_json_dict(bak_path)
		if backup.get("ok", false):
			AppLogger.warn("SaveManager", "Recovered corrupted save from backup: %s" % target_path)
			_write_atomic_json(target_path, backup["data"])
			return {"ok": true, "data": backup["data"], "recovered_from_backup": true}

	return {"ok": false, "error": primary.get("error", "Save file unavailable")}


func _try_read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "File does not exist"}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Cannot open file"}
	var txt := f.get_as_text()
	f.close()
	var parsed := EpisodeParser.parse_json_string(txt, "save")
	if not parsed.get("ok", false):
		return {"ok": false, "error": str(parsed["error"].get("message", "Corrupted save"))}
	return {"ok": true, "data": parsed["data"]}


func _ensure_dir(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))


func _generate_local_player_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var bytes := PackedByteArray()
	for i in 12:
		bytes.append(rng.randi_range(0, 255))
	return "NW_" + bytes.hex_encode().to_upper()
