extends Node
## Discovers, stages, verifies, activates, and rolls back episode packages safely.

var _catalog: Array[Dictionary] = []


func get_cached_catalog() -> Array[Dictionary]:
	return _catalog.duplicate(true)


func get_active_version(episode_id: String) -> String:
	if not EpisodeSchema.is_valid_id(episode_id):
		return ""
	var ptr := MediaCacheManager.EPISODES_ROOT.path_join(episode_id).path_join("active_version")
	if not FileAccess.file_exists(ptr):
		return ""
	var f := FileAccess.open(ptr, FileAccess.READ)
	if f == null:
		return ""
	var ver := f.get_as_text().strip_edges()
	f.close()
	return ver


func install_and_activate_local_package(manifest: Dictionary, episode: Dictionary, media_blobs: Dictionary = {}) -> Dictionary:
	## Safely stages, verifies, and atomically activates an episode package without
	## overwriting the previous active version or touching player saves on failure.
	var compat := CompatibilityManager.check_manifest_compatibility(manifest)
	if not compat.get("ok", false):
		return {"ok": false, "error": compat.get("error", "Incompatible package")}

	var ep_id := str(manifest.get("episode_id", ""))
	var version := str(manifest.get("version", ""))
	if not EpisodeSchema.is_valid_id(ep_id) or version.is_empty():
		return {"ok": false, "error": "Invalid episode_id or version"}

	var prev_version := get_active_version(ep_id)
	var version_dir := MediaCacheManager.get_version_dir(ep_id, version)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(version_dir))

	for m_entry in manifest.get("media", []):
		if typeof(m_entry) != TYPE_DICTIONARY:
			continue
		var mid := str(m_entry.get("id", ""))
		var rel_path := str(m_entry.get("path", ""))
		if media_blobs.has(mid):
			var stage_res := MediaCacheManager.stage_bytes_atomic(
				version_dir.path_join(rel_path),
				media_blobs[mid],
				str(m_entry.get("sha256", ""))
			)
			if not stage_res.get("ok", false):
				return stage_res

	var ep_file := str(manifest.get("episode_file", "episode.json"))
	var m_commit := MediaCacheManager.stage_bytes_atomic(
		version_dir.path_join("manifest.json"),
		JSON.stringify(manifest, "\t").to_utf8_buffer()
	)
	if not m_commit.get("ok", false):
		return m_commit

	var e_commit := MediaCacheManager.stage_bytes_atomic(
		version_dir.path_join(ep_file),
		JSON.stringify(episode, "\t").to_utf8_buffer(),
		str(manifest.get("episode_sha256", ""))
	)
	if not e_commit.get("ok", false):
		return e_commit

	var verify := EpisodeVerifier.verify_package(manifest, episode, version_dir)
	if not verify.get("valid", false):
		return {"ok": false, "error": "Package failed EpisodeVerifier", "errors": verify.get("errors", [])}

	var ptr_path := MediaCacheManager.EPISODES_ROOT.path_join(ep_id).path_join("active_version")
	var ptr_res := MediaCacheManager.stage_bytes_atomic(ptr_path, version.to_utf8_buffer())
	if not ptr_res.get("ok", false):
		if not prev_version.is_empty():
			AppLogger.warn("EpisodeCatalogManager", "Activation failed for %s v%s; retaining v%s" % [ep_id, version, prev_version])
		return ptr_res

	return {"ok": true, "episode_id": ep_id, "version": version, "previous_version": prev_version}


func load_installed_episode(episode_id: String, slot_id: String = "slot_0") -> Dictionary:
	var ver := get_active_version(episode_id)
	if ver.is_empty():
		return {"ok": false, "error": "Episode '%s' is not installed locally" % episode_id}

	var vdir := MediaCacheManager.get_version_dir(episode_id, ver)
	var m_res := EpisodeParser.parse_json_file(vdir.path_join("manifest.json"), "manifest")
	if not m_res.get("ok", false):
		return {"ok": false, "error": str(m_res["error"].get("message", "Manifest missing"))}

	var manifest: Dictionary = m_res["data"]
	var ep_file := str(manifest.get("episode_file", "episode.json"))
	var e_res := EpisodeParser.parse_json_file(vdir.path_join(ep_file), "episode")
	if not e_res.get("ok", false):
		return {"ok": false, "error": str(e_res["error"].get("message", "Episode missing"))}

	var saved_state: Dictionary = {}
	if SaveManager.has_episode_save(episode_id, slot_id):
		var load_res := SaveManager.load_episode_state(episode_id, slot_id, e_res["data"])
		if load_res.get("ok", false):
			saved_state = load_res["state"]

	return await EpisodeRuntime.start_episode(manifest, e_res["data"], vdir, slot_id, saved_state)


func discover_installed_episodes() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var abs_root := ProjectSettings.globalize_path(MediaCacheManager.EPISODES_ROOT)
	var dir := DirAccess.open(abs_root)
	if dir == null:
		return found

	dir.list_dir_begin()
	var ep_id := dir.get_next()
	while not ep_id.is_empty():
		if dir.current_is_dir() and not ep_id.begins_with(".") and EpisodeSchema.is_valid_id(ep_id):
			var ver := get_active_version(ep_id)
			if not ver.is_empty():
				var vdir := MediaCacheManager.get_version_dir(ep_id, ver)
				var m_res := EpisodeParser.parse_json_file(vdir.path_join("manifest.json"), "manifest")
				if m_res.get("ok", false):
					var manifest: Dictionary = m_res["data"]
					manifest["version"] = ver
					found.append(manifest)
		ep_id = dir.get_next()
	dir.list_dir_end()
	_catalog = found.duplicate(true)
	EventBus.catalog_updated.emit(get_cached_catalog())
	return found


func ensure_default_catalog_installed(catalog_path: String = "res://episodes/catalog.json") -> Array[Dictionary]:
	var existing := discover_installed_episodes()
	if not existing.is_empty():
		return existing

	if not FileAccess.file_exists(catalog_path):
		return existing

	var cat_res := EpisodeParser.parse_json_file(catalog_path, "catalog")
	if not cat_res.get("ok", false):
		AppLogger.warn("EpisodeCatalogManager", "Invalid bundled catalog at %s" % catalog_path)
		return existing

	var cat_data: Dictionary = cat_res["data"]
	var entries: Variant = cat_data.get("episodes", [])
	if typeof(entries) != TYPE_ARRAY:
		return existing

	for item in entries:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var pkg_dir := str(item.get("package_path", ""))
		if pkg_dir.is_empty():
			continue
		var m_res := EpisodeParser.parse_json_file(pkg_dir.path_join("manifest.json"), "manifest")
		if not m_res.get("ok", false):
			continue
		var manifest: Dictionary = m_res["data"]
		var ep_file := str(manifest.get("episode_file", "episode.json"))
		var e_res := EpisodeParser.parse_json_file(pkg_dir.path_join(ep_file), "episode")
		if not e_res.get("ok", false):
			continue
		var install_res := install_and_activate_local_package(manifest, e_res["data"])
		if not install_res.get("ok", false):
			AppLogger.warn("EpisodeCatalogManager", "Failed to stage bundled episode '%s': %s" % [str(manifest.get("episode_id", "")), str(install_res.get("error", ""))])

	return discover_installed_episodes()


func get_preferred_launch_episode() -> Dictionary:
	var installed := ensure_default_catalog_installed()
	if installed.is_empty():
		return {}

	var prof := SaveManager.get_player_profile()
	var preferred_id := str(prof.get("active_episode_id", ""))
	if not preferred_id.is_empty():
		for item in installed:
			if str(item.get("episode_id", "")) == preferred_id:
				return item.duplicate(true)

	return installed[0].duplicate(true)

