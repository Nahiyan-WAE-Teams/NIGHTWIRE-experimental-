class_name MediaProvider
extends RefCounted
## Resolves local cached media paths for an active episode without hardcoding filenames.


static func resolve_episode_asset(episode_id: String, version: String, manifest: Dictionary, media_id: String) -> String:
	if media_id.is_empty():
		return ""
	for item in manifest.get("media", []):
		if typeof(item) == TYPE_DICTIONARY and str(item.get("id", "")) == media_id:
			return MediaCacheManager.resolve_media_path(episode_id, version, str(item.get("path", "")))
	return ""
