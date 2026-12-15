extends Node
## Manages app-private episode media caching, SHA-256 verification, and offline resolution.

const EPISODES_ROOT := "user://episodes"


func get_version_dir(episode_id: String, version: String) -> String:
	return EPISODES_ROOT.path_join(episode_id).path_join("versions").path_join(version)


func get_staging_dir(episode_id: String, version: String) -> String:
	return EPISODES_ROOT.path_join(episode_id).path_join("staging").path_join(version)


func resolve_media_path(episode_id: String, version: String, relative_media_path: String) -> String:
	if not EpisodeSchema.is_valid_id(episode_id) or not EpisodeSchema.is_safe_relative_path(relative_media_path):
		return ""
	var candidate := get_version_dir(episode_id, version).path_join(relative_media_path)
	if FileAccess.file_exists(candidate):
		return candidate
	return ""


func stage_bytes_atomic(dest_path: String, bytes: PackedByteArray, expected_sha256: String = "") -> Dictionary:
	var dir_path := dest_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))

	var part_path := dest_path + ".part"
	var f := FileAccess.open(part_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Failed to open .part file for writing"}
	f.store_buffer(bytes)
	f.flush()
	f.close()

	if not expected_sha256.is_empty():
		var actual := compute_sha256_bytes(bytes)
		if actual != expected_sha256.to_lower():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(part_path))
			return {"ok": false, "error": "SHA-256 verification failed"}

	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(part_path), ProjectSettings.globalize_path(dest_path))
	if err != OK:
		return {"ok": false, "error": "Failed to commit staged file (err=%d)" % err}
	return {"ok": true, "path": dest_path}


func compute_sha256_bytes(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode().to_lower()
