class_name SyncRepository
extends RefCounted
## Optional cloud synchronization boundary with deliberate timestamp-based conflict resolution.
## Guest/local play never requires cloud sync.


static func resolve_save_conflict(local_save: Dictionary, remote_save: Dictionary) -> Dictionary:
	## Never silently overwrite a newer local save with an older remote save.
	var local_ts := int(local_save.get("saved_at_unix", 0))
	var remote_ts := int(remote_save.get("saved_at_unix", 0))
	if local_ts >= remote_ts:
		return {"winner": "local", "save": local_save}
	return {"winner": "remote", "save": remote_save}
