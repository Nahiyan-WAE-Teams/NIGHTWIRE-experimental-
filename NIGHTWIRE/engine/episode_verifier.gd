class_name EpisodeVerifier
extends RefCounted
## Programmatic internal verifier for untrusted NIGHTWIRE episode packages.
## Always runs before package activation. Never exposed as an in-game authoring UI.


static func verify_package(manifest: Dictionary, episode: Dictionary, package_dir: String = "") -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []

	_verify_manifest(manifest, package_dir, errors, warnings)
	_verify_episode_root(manifest, episode, errors)

	if errors.is_empty():
		var media_map := _index_manifest_media(manifest)
		_verify_characters(episode, media_map, errors)
		_verify_chats(episode, media_map, errors)
		_verify_calls(episode, media_map, errors)
		_verify_evidence(episode, media_map, errors)
		_verify_puzzles(episode, errors)
		_verify_apps(episode, media_map, errors)
		_verify_achievements(episode, errors)
		_verify_nodes(episode, media_map, errors, warnings)

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
	}


static func verify_json_strings(manifest_json: String, episode_json: String, package_dir: String = "") -> Dictionary:
	var m_res := EpisodeParser.parse_json_string(manifest_json, "manifest")
	if not m_res.get("ok", false):
		return {"valid": false, "errors": [m_res["error"]], "warnings": []}
	var e_res := EpisodeParser.parse_json_string(episode_json, "episode")
	if not e_res.get("ok", false):
		return {"valid": false, "errors": [e_res["error"]], "warnings": []}
	return verify_package(m_res["data"], e_res["data"], package_dir)


static func _add_error(errors: Array[Dictionary], code: String, obj_type: String, obj_id: String, field: String, msg: String) -> void:
	errors.append({
		"code": code,
		"object_type": obj_type,
		"object_id": obj_id,
		"field": field,
		"message": msg,
	})


static func _add_warning(warnings: Array[Dictionary], code: String, obj_type: String, obj_id: String, field: String, msg: String) -> void:
	warnings.append({
		"code": code,
		"object_type": obj_type,
		"object_id": obj_id,
		"field": field,
		"message": msg,
	})


static func _verify_manifest(manifest: Dictionary, package_dir: String, errors: Array[Dictionary], warnings: Array[Dictionary]) -> void:
	for req in ["schema_version", "episode_id", "version", "title"]:
		if not manifest.has(req) or str(manifest.get(req, "")).is_empty():
			_add_error(errors, "MISSING_FIELD", "manifest", "", req, "Manifest missing required field '%s'" % req)

	if not EpisodeSchema.is_valid_id(manifest.get("episode_id", "")):
		_add_error(errors, "INVALID_ID", "manifest", str(manifest.get("episode_id", "")), "episode_id", "Invalid manifest episode_id")

	var compat := CompatibilityManager.check_manifest_compatibility(manifest)
	if not compat.get("ok", false):
		_add_error(errors, "INCOMPATIBLE_VERSION", "manifest", str(manifest.get("episode_id", "")), compat.get("field", "schema_version"), compat.get("error", "Incompatible version"))

	var offline_policy := str(manifest.get("offline_policy", "required_only"))
	if not EpisodeSchema.OFFLINE_POLICIES.has(offline_policy):
		_add_error(errors, "INVALID_ENUM", "manifest", "", "offline_policy", "Unsupported offline_policy '%s'" % offline_policy)

	var ep_file := str(manifest.get("episode_file", "episode.json"))
	if not EpisodeSchema.is_safe_relative_path(ep_file):
		_add_error(errors, "UNSAFE_PATH", "manifest", "", "episode_file", "Unsafe episode_file path '%s'" % ep_file)

	var media_val: Variant = manifest.get("media", [])
	if typeof(media_val) != TYPE_ARRAY:
		_add_error(errors, "INVALID_TYPE", "manifest", "", "media", "manifest.media must be an array")
		return

	var seen_media_ids: Dictionary = {}
	for i in media_val.size():
		var item: Variant = media_val[i]
		if typeof(item) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_TYPE", "manifest_media", str(i), "media[%d]" % i, "Media entry must be an object")
			continue
		var mid := str(item.get("id", ""))
		if not EpisodeSchema.is_valid_id(mid):
			_add_error(errors, "INVALID_ID", "manifest_media", mid, "id", "Invalid media id at index %d" % i)
			continue
		if seen_media_ids.has(mid):
			_add_error(errors, "DUPLICATE_ID", "manifest_media", mid, "id", "Duplicate media id '%s'" % mid)
		seen_media_ids[mid] = true

		var mpath := str(item.get("path", ""))
		if not EpisodeSchema.is_safe_relative_path(mpath):
			_add_error(errors, "UNSAFE_PATH", "manifest_media", mid, "path", "Unsafe media path '%s'" % mpath)
		var mtype := str(item.get("type", ""))
		if not EpisodeSchema.MEDIA_TYPES.has(mtype):
			_add_error(errors, "INVALID_ENUM", "manifest_media", mid, "type", "Unsupported media type '%s'" % mtype)

		if not package_dir.is_empty():
			var full_path := package_dir.path_join(mpath)
			var is_required := bool(item.get("required", true))
			if not FileAccess.file_exists(full_path):
				if is_required:
					_add_error(errors, "MISSING_MEDIA_FILE", "manifest_media", mid, "path", "Required media file missing: %s" % mpath)
				else:
					_add_warning(warnings, "OPTIONAL_MEDIA_MISSING", "manifest_media", mid, "path", "Optional media not yet cached: %s" % mpath)
			else:
				var expected_hash := str(item.get("sha256", "")).to_lower()
				if not expected_hash.is_empty():
					var actual_hash := _compute_file_sha256(full_path)
					if actual_hash != expected_hash:
						_add_error(errors, "HASH_MISMATCH", "manifest_media", mid, "sha256", "SHA-256 mismatch for media '%s'" % mid)


static func _verify_episode_root(manifest: Dictionary, episode: Dictionary, errors: Array[Dictionary]) -> void:
	for req in ["schema_version", "episode_id", "version", "start_node", "characters", "chats", "nodes"]:
		if not episode.has(req):
			_add_error(errors, "MISSING_FIELD", "episode", "", req, "Episode missing required field '%s'" % req)

	if str(episode.get("episode_id", "")) != str(manifest.get("episode_id", "")):
		_add_error(errors, "MANIFEST_MISMATCH", "episode", str(episode.get("episode_id", "")), "episode_id", "episode.episode_id does not match manifest.episode_id")

	if str(episode.get("version", "")) != str(manifest.get("version", "")):
		_add_error(errors, "MANIFEST_MISMATCH", "episode", str(episode.get("version", "")), "version", "episode.version does not match manifest.version")

	if str(episode.get("schema_version", "")) != str(manifest.get("schema_version", "")):
		_add_error(errors, "MANIFEST_MISMATCH", "episode", "", "schema_version", "episode.schema_version does not match manifest.schema_version")

	for dict_field in ["characters", "chats", "calls", "evidence", "puzzles", "apps", "achievements", "nodes"]:
		if episode.has(dict_field) and typeof(episode[dict_field]) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_TYPE", "episode", "", dict_field, "'%s' must be an object map keyed by ID" % dict_field)


static func _index_manifest_media(manifest: Dictionary) -> Dictionary:
	var map: Dictionary = {}
	var media_arr: Variant = manifest.get("media", [])
	if typeof(media_arr) == TYPE_ARRAY:
		for item in media_arr:
			if typeof(item) == TYPE_DICTIONARY and item.has("id"):
				map[str(item["id"])] = item
	return map


static func _verify_characters(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary]) -> void:
	var chars: Variant = episode.get("characters", {})
	if typeof(chars) != TYPE_DICTIONARY:
		return
	var chats: Dictionary = episode.get("chats", {}) if typeof(episode.get("chats", {})) == TYPE_DICTIONARY else {}

	for key in chars.keys():
		var cid := str(key)
		var ch: Variant = chars[key]
		if not EpisodeSchema.is_valid_id(cid) or typeof(ch) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_CHARACTER", "character", cid, "id", "Invalid character entry '%s'" % cid)
			continue
		if str(ch.get("id", cid)) != cid:
			_add_error(errors, "ID_MISMATCH", "character", cid, "id", "Character key '%s' mismatches inner id '%s'" % [cid, str(ch.get("id", ""))])
		if str(ch.get("display_name", "")).is_empty():
			_add_error(errors, "MISSING_FIELD", "character", cid, "display_name", "Character '%s' requires display_name" % cid)
		for m_field in ["avatar_media_id", "banner_media_id"]:
			var mid := str(ch.get(m_field, ""))
			if not mid.is_empty() and not media_map.has(mid):
				_add_error(errors, "BROKEN_REF", "character", cid, m_field, "Unknown media '%s'" % mid)
		var rev_cond := str(ch.get("reveal_condition", ""))
		var cond_res := ConditionEvaluator.validate_expression(rev_cond)
		if not cond_res.get("ok", false):
			_add_error(errors, "INVALID_CONDITION", "character", cid, "reveal_condition", cond_res.get("error", "Invalid condition"))
		for detail in ch.get("details", []):
			if typeof(detail) == TYPE_DICTIONARY:
				var dc := ConditionEvaluator.validate_expression(str(detail.get("condition", "")))
				if not dc.get("ok", false):
					_add_error(errors, "INVALID_CONDITION", "character", cid, "details.condition", dc.get("error", "Invalid condition"))
		var seen_gal: Dictionary = {}
		for gal in ch.get("gallery", []):
			if typeof(gal) != TYPE_DICTIONARY:
				continue
			var gid := str(gal.get("id", ""))
			if not EpisodeSchema.is_valid_id(gid) or seen_gal.has(gid):
				_add_error(errors, "INVALID_GALLERY_ID", "character", cid, "gallery.id", "Invalid or duplicate gallery id '%s'" % gid)
			seen_gal[gid] = true
			var gmid := str(gal.get("media_id", ""))
			if gmid.is_empty() or not media_map.has(gmid):
				_add_error(errors, "BROKEN_REF", "character", cid, "gallery.media_id", "Unknown gallery media '%s'" % gmid)
			var gc := ConditionEvaluator.validate_expression(str(gal.get("unlock_condition", "")))
			if not gc.get("ok", false):
				_add_error(errors, "INVALID_CONDITION", "character", cid, "gallery.unlock_condition", gc.get("error", "Invalid condition"))
		for ch_id in ch.get("chat_ids", []):
			if not chats.has(str(ch_id)):
				_add_error(errors, "BROKEN_REF", "character", cid, "chat_ids", "Unknown chat_id '%s'" % str(ch_id))


static func _verify_chats(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary]) -> void:
	var chats: Variant = episode.get("chats", {})
	if typeof(chats) != TYPE_DICTIONARY:
		return
	var chars: Dictionary = episode.get("characters", {}) if typeof(episode.get("characters", {})) == TYPE_DICTIONARY else {}

	for key in chats.keys():
		var ch_id := str(key)
		var chat: Variant = chats[key]
		if not EpisodeSchema.is_valid_id(ch_id) or typeof(chat) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_CHAT", "chat", ch_id, "id", "Invalid chat '%s'" % ch_id)
			continue
		var ctype := str(chat.get("type", "direct"))
		if not EpisodeSchema.CHAT_TYPES.has(ctype):
			_add_error(errors, "INVALID_ENUM", "chat", ch_id, "type", "Unsupported chat type '%s'" % ctype)
		var parts: Variant = chat.get("participant_ids", [])
		if typeof(parts) != TYPE_ARRAY or parts.is_empty():
			_add_error(errors, "MISSING_FIELD", "chat", ch_id, "participant_ids", "Chat '%s' requires participant_ids" % ch_id)
		else:
			for pid in parts:
				if not chars.has(str(pid)):
					_add_error(errors, "BROKEN_REF", "chat", ch_id, "participant_ids", "Unknown participant character '%s'" % str(pid))
		var av := str(chat.get("avatar_media_id", ""))
		if not av.is_empty() and not media_map.has(av):
			_add_error(errors, "BROKEN_REF", "chat", ch_id, "avatar_media_id", "Unknown media '%s'" % av)


static func _verify_calls(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary]) -> void:
	var calls: Variant = episode.get("calls", {})
	if typeof(calls) != TYPE_DICTIONARY:
		return
	var chars: Dictionary = episode.get("characters", {}) if typeof(episode.get("characters", {})) == TYPE_DICTIONARY else {}
	var nodes: Dictionary = episode.get("nodes", {}) if typeof(episode.get("nodes", {})) == TYPE_DICTIONARY else {}

	for key in calls.keys():
		var cid := str(key)
		var call_obj: Variant = calls[key]
		if not EpisodeSchema.is_valid_id(cid) or typeof(call_obj) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_CALL", "call", cid, "id", "Invalid call '%s'" % cid)
			continue
		var char_id := str(call_obj.get("character_id", ""))
		if not chars.has(char_id):
			_add_error(errors, "BROKEN_REF", "call", cid, "character_id", "Unknown character '%s'" % char_id)
		var ctype := str(call_obj.get("call_type", "voice"))
		if not EpisodeSchema.CALL_TYPES.has(ctype):
			_add_error(errors, "INVALID_ENUM", "call", cid, "call_type", "Unsupported call_type '%s'" % ctype)
		var cdir := str(call_obj.get("direction", "incoming"))
		if not EpisodeSchema.CALL_DIRECTIONS.has(cdir):
			_add_error(errors, "INVALID_ENUM", "call", cid, "direction", "Unsupported call direction '%s'" % cdir)

		if ctype == "video":
			var vmid := str(call_obj.get("video_media_id", ""))
			if vmid.is_empty() or not media_map.has(vmid):
				_add_error(errors, "BROKEN_REF", "call", cid, "video_media_id", "Video call '%s' missing valid video_media_id" % cid)
			elif str(media_map[vmid].get("type", "")) != "video":
				_add_error(errors, "MEDIA_TYPE_MISMATCH", "call", cid, "video_media_id", "video_media_id '%s' is not of type video" % vmid)
		else:
			var amid := str(call_obj.get("audio_media_id", ""))
			if not amid.is_empty() and not media_map.has(amid):
				_add_error(errors, "BROKEN_REF", "call", cid, "audio_media_id", "Unknown audio_media_id '%s'" % amid)

		for nf in ["on_accept_node", "on_decline_node", "on_complete_node", "on_max_decline_node"]:
			var dest := str(call_obj.get(nf, ""))
			if not dest.is_empty() and not nodes.has(dest):
				_add_error(errors, "BROKEN_REF", "call", cid, nf, "Call '%s' references missing node '%s'" % [cid, dest])


static func _verify_evidence(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary]) -> void:
	var ev_map: Variant = episode.get("evidence", {})
	if typeof(ev_map) != TYPE_DICTIONARY:
		return
	for key in ev_map.keys():
		var eid := str(key)
		var ev: Variant = ev_map[key]
		if not EpisodeSchema.is_valid_id(eid) or typeof(ev) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_EVIDENCE", "evidence", eid, "id", "Invalid evidence '%s'" % eid)
			continue
		if str(ev.get("title", "")).is_empty():
			_add_error(errors, "MISSING_FIELD", "evidence", eid, "title", "Evidence '%s' requires title" % eid)
		var mid := str(ev.get("media_id", ""))
		if not mid.is_empty() and not media_map.has(mid):
			_add_error(errors, "BROKEN_REF", "evidence", eid, "media_id", "Unknown media '%s'" % mid)
		var cond_res := ConditionEvaluator.validate_expression(str(ev.get("unlock_condition", "")))
		if not cond_res.get("ok", false):
			_add_error(errors, "INVALID_CONDITION", "evidence", eid, "unlock_condition", cond_res.get("error", "Invalid condition"))


static func _verify_puzzles(episode: Dictionary, errors: Array[Dictionary]) -> void:
	var puzzles: Variant = episode.get("puzzles", {})
	if typeof(puzzles) != TYPE_DICTIONARY:
		return
	var nodes: Dictionary = episode.get("nodes", {}) if typeof(episode.get("nodes", {})) == TYPE_DICTIONARY else {}
	var refs := _build_refs(episode)

	for key in puzzles.keys():
		var pid := str(key)
		var pz: Variant = puzzles[key]
		if not EpisodeSchema.is_valid_id(pid) or typeof(pz) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_PUZZLE", "puzzle", pid, "id", "Invalid puzzle '%s'" % pid)
			continue
		var mtype := str(pz.get("minigame_type", ""))
		if not EpisodeSchema.MINIGAME_TYPES.has(mtype):
			_add_error(errors, "UNSUPPORTED_MINIGAME", "puzzle", pid, "minigame_type", "Unsupported minigame_type '%s'" % mtype)
		for nf in ["on_solve_node", "on_fail_node"]:
			var dst := str(pz.get(nf, ""))
			if not dst.is_empty() and not nodes.has(dst):
				_add_error(errors, "BROKEN_REF", "puzzle", pid, nf, "Puzzle '%s' references missing node '%s'" % [pid, dst])
		for eff_err in EffectExecutor.validate_effects(pz.get("on_solve_effects", []), refs):
			_add_error(errors, "INVALID_EFFECT", "puzzle", pid, "on_solve_effects", eff_err["message"])


static func _verify_apps(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary]) -> void:
	var apps: Variant = episode.get("apps", {})
	if typeof(apps) != TYPE_DICTIONARY:
		return
	for key in apps.keys():
		var aid := str(key)
		var app: Variant = apps[key]
		if not EpisodeSchema.is_valid_id(aid) or typeof(app) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_APP", "app", aid, "id", "Invalid app '%s'" % aid)
			continue
		var atype := str(app.get("app_type", ""))
		if not EpisodeSchema.APP_TYPES.has(atype):
			_add_error(errors, "INVALID_ENUM", "app", aid, "app_type", "Unsupported app_type '%s'" % atype)
		var imid := str(app.get("icon_media_id", ""))
		if not imid.is_empty() and not media_map.has(imid):
			_add_error(errors, "BROKEN_REF", "app", aid, "icon_media_id", "Unknown icon_media_id '%s'" % imid)


static func _verify_achievements(episode: Dictionary, errors: Array[Dictionary]) -> void:
	var achs: Variant = episode.get("achievements", {})
	if typeof(achs) != TYPE_DICTIONARY:
		return
	for key in achs.keys():
		var aid := str(key)
		var ach: Variant = achs[key]
		if not EpisodeSchema.is_valid_id(aid) or typeof(ach) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_ACHIEVEMENT", "achievement", aid, "id", "Invalid achievement '%s'" % aid)
			continue
		var scope := str(ach.get("scope", "episode"))
		if not EpisodeSchema.ACHIEVEMENT_SCOPES.has(scope):
			_add_error(errors, "INVALID_ENUM", "achievement", aid, "scope", "Unsupported achievement scope '%s'" % scope)


static func _verify_nodes(episode: Dictionary, media_map: Dictionary, errors: Array[Dictionary], warnings: Array[Dictionary]) -> void:
	var nodes: Variant = episode.get("nodes", {})
	if typeof(nodes) != TYPE_DICTIONARY or nodes.is_empty():
		_add_error(errors, "MISSING_NODES", "episode", "", "nodes", "Episode must define at least one story node")
		return

	var start_node := str(episode.get("start_node", ""))
	if not nodes.has(start_node):
		_add_error(errors, "INVALID_START_NODE", "episode", "", "start_node", "start_node '%s' does not exist in nodes" % start_node)

	var chars: Dictionary = episode.get("characters", {}) if typeof(episode.get("characters", {})) == TYPE_DICTIONARY else {}
	var chats: Dictionary = episode.get("chats", {}) if typeof(episode.get("chats", {})) == TYPE_DICTIONARY else {}
	var calls: Dictionary = episode.get("calls", {}) if typeof(episode.get("calls", {})) == TYPE_DICTIONARY else {}
	var puzzles: Dictionary = episode.get("puzzles", {}) if typeof(episode.get("puzzles", {})) == TYPE_DICTIONARY else {}
	var refs := _build_refs(episode)

	for key in nodes.keys():
		var nid := str(key)
		var node: Variant = nodes[key]
		if not EpisodeSchema.is_valid_id(nid) or typeof(node) != TYPE_DICTIONARY:
			_add_error(errors, "INVALID_NODE", "node", nid, "id", "Invalid node '%s'" % nid)
			continue
		var ntype := str(node.get("type", ""))
		if not EpisodeSchema.NODE_TYPES.has(ntype):
			_add_error(errors, "UNSUPPORTED_NODE_TYPE", "node", nid, "type", "Unsupported node type '%s'" % ntype)
			continue

		match ntype:
			"message_sequence":
				var events: Variant = node.get("events", [])
				if typeof(events) != TYPE_ARRAY:
					_add_error(errors, "INVALID_TYPE", "node", nid, "events", "events must be an array")
				else:
					for idx in events.size():
						var ev: Variant = events[idx]
						if typeof(ev) != TYPE_DICTIONARY:
							_add_error(errors, "INVALID_TYPE", "node", nid, "events[%d]" % idx, "Event must be an object")
							continue
						var ch_id := str(ev.get("chat_id", ""))
						if not chats.has(ch_id):
							_add_error(errors, "BROKEN_REF", "node", nid, "events[%d].chat_id" % idx, "Unknown chat_id '%s'" % ch_id)
						var mtype := str(ev.get("message_type", "text"))
						if not EpisodeSchema.MESSAGE_TYPES.has(mtype):
							_add_error(errors, "INVALID_ENUM", "node", nid, "events[%d].message_type" % idx, "Unsupported message_type '%s'" % mtype)
						var sender := str(ev.get("sender_id", ""))
						if mtype != "system" and sender != "player" and not chars.has(sender):
							_add_error(errors, "BROKEN_REF", "node", nid, "events[%d].sender_id" % idx, "Unknown sender_id '%s'" % sender)
						var mid := str(ev.get("media_id", ""))
						if not mid.is_empty() and not media_map.has(mid):
							_add_error(errors, "BROKEN_REF", "node", nid, "events[%d].media_id" % idx, "Unknown media_id '%s'" % mid)
						var ev_cond := ConditionEvaluator.validate_expression(str(ev.get("condition", "")))
						if not ev_cond.get("ok", false):
							_add_error(errors, "INVALID_CONDITION", "node", nid, "events[%d].condition" % idx, ev_cond.get("error", "Invalid condition"))
						for eff_err in EffectExecutor.validate_effects(ev.get("effects", []), refs):
							_add_error(errors, "INVALID_EFFECT", "node", nid, "events[%d].effects" % idx, eff_err["message"])
				var nxt := str(node.get("next_node", ""))
				if not nxt.is_empty() and not nodes.has(nxt):
					_add_error(errors, "BROKEN_REF", "node", nid, "next_node", "Unknown next_node '%s'" % nxt)
			"choice_prompt":
				var ch_id := str(node.get("chat_id", ""))
				if not chats.has(ch_id):
					_add_error(errors, "BROKEN_REF", "node", nid, "chat_id", "Unknown chat_id '%s'" % ch_id)
				var choices: Variant = node.get("choices", [])
				if typeof(choices) != TYPE_ARRAY or choices.is_empty():
					_add_error(errors, "MISSING_CHOICES", "node", nid, "choices", "choice_prompt requires non-empty choices array")
				else:
					var seen_choice_ids: Dictionary = {}
					for ci in choices.size():
						var ch: Variant = choices[ci]
						if typeof(ch) != TYPE_DICTIONARY:
							continue
						var chid := str(ch.get("id", ""))
						if not EpisodeSchema.is_valid_id(chid) or seen_choice_ids.has(chid):
							_add_error(errors, "INVALID_CHOICE_ID", "node", nid, "choices[%d].id" % ci, "Invalid or duplicate choice id '%s'" % chid)
						seen_choice_ids[chid] = true
						var dest := str(ch.get("next_node", ""))
						if dest.is_empty() or not nodes.has(dest):
							_add_error(errors, "BROKEN_REF", "node", nid, "choices[%d].next_node" % ci, "Choice '%s' points to missing node '%s'" % [chid, dest])
						var cc := ConditionEvaluator.validate_expression(str(ch.get("condition", "")))
						if not cc.get("ok", false):
							_add_error(errors, "INVALID_CONDITION", "node", nid, "choices[%d].condition" % ci, cc.get("error", "Invalid condition"))
						for eff_err in EffectExecutor.validate_effects(ch.get("effects", []), refs):
							_add_error(errors, "INVALID_EFFECT", "node", nid, "choices[%d].effects" % ci, eff_err["message"])
			"call_event":
				var call_id := str(node.get("call_id", ""))
				if not calls.has(call_id):
					_add_error(errors, "BROKEN_REF", "node", nid, "call_id", "Unknown call_id '%s'" % call_id)
				var fb := str(node.get("next_node", ""))
				if not fb.is_empty() and not nodes.has(fb):
					_add_error(errors, "BROKEN_REF", "node", nid, "next_node", "Unknown next_node '%s'" % fb)
			"puzzle_gate":
				var pid := str(node.get("puzzle_id", ""))
				if not puzzles.has(pid):
					_add_error(errors, "BROKEN_REF", "node", nid, "puzzle_id", "Unknown puzzle_id '%s'" % pid)
			"branch":
				var branches: Variant = node.get("branches", [])
				if typeof(branches) != TYPE_ARRAY:
					_add_error(errors, "INVALID_TYPE", "node", nid, "branches", "branches must be an array")
				else:
					for bi in branches.size():
						var br: Variant = branches[bi]
						if typeof(br) != TYPE_DICTIONARY:
							continue
						var bc := ConditionEvaluator.validate_expression(str(br.get("condition", "")))
						if not bc.get("ok", false):
							_add_error(errors, "INVALID_CONDITION", "node", nid, "branches[%d].condition" % bi, bc.get("error", "Invalid condition"))
						var dst := str(br.get("next_node", ""))
						if dst.is_empty() or not nodes.has(dst):
							_add_error(errors, "BROKEN_REF", "node", nid, "branches[%d].next_node" % bi, "Branch points to missing node '%s'" % dst)
						for eff_err in EffectExecutor.validate_effects(br.get("effects", []), refs):
							_add_error(errors, "INVALID_EFFECT", "node", nid, "branches[%d].effects" % bi, eff_err["message"])
				var fb_node := str(node.get("fallback_node", ""))
				if not fb_node.is_empty() and not nodes.has(fb_node):
					_add_error(errors, "BROKEN_REF", "node", nid, "fallback_node", "Unknown fallback_node '%s'" % fb_node)
			"ending":
				if str(node.get("ending_id", "")).is_empty():
					_add_error(errors, "MISSING_FIELD", "node", nid, "ending_id", "Ending node requires 'ending_id'")
				for eff_err in EffectExecutor.validate_effects(node.get("effects", []), refs):
					_add_error(errors, "INVALID_EFFECT", "node", nid, "effects", eff_err["message"])

	var auto_cycles := StoryGraph.find_automatic_cycles(nodes)
	for cyc in auto_cycles:
		_add_error(errors, "AUTO_NODE_CYCLE", "graph", str(cyc[0]), "nodes", "Infinite automatic-node cycle detected: %s" % " -> ".join(cyc))

	var unreachable := StoryGraph.find_unreachable_nodes(start_node, nodes, calls, puzzles)
	for u_id in unreachable:
		_add_warning(warnings, "UNREACHABLE_NODE", "node", u_id, "nodes", "Node '%s' is unreachable from start_node '%s'" % [u_id, start_node])


static func _build_refs(episode: Dictionary) -> Dictionary:
	return {
		"characters": episode.get("characters", {}) if typeof(episode.get("characters", {})) == TYPE_DICTIONARY else {},
		"evidence": episode.get("evidence", {}) if typeof(episode.get("evidence", {})) == TYPE_DICTIONARY else {},
		"chats": episode.get("chats", {}) if typeof(episode.get("chats", {})) == TYPE_DICTIONARY else {},
		"apps": episode.get("apps", {}) if typeof(episode.get("apps", {})) == TYPE_DICTIONARY else {},
		"achievements": episode.get("achievements", {}) if typeof(episode.get("achievements", {})) == TYPE_DICTIONARY else {},
		"nodes": episode.get("nodes", {}) if typeof(episode.get("nodes", {})) == TYPE_DICTIONARY else {},
	}


static func _compute_file_sha256(path: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	while file.get_position() < file.get_length():
		var chunk := file.get_buffer(65536)
		ctx.update(chunk)
	file.close()
	return ctx.finish().hex_encode().to_lower()
