class_name EffectExecutor
extends RefCounted
## Validates and executes data-driven episode state effects deterministically.


static func validate_effects(effects: Variant, refs: Dictionary = {}) -> Array[Dictionary]:
	var errors: Array[Dictionary] = []
	if typeof(effects) != TYPE_ARRAY:
		errors.append({"index": -1, "field": "effects", "message": "effects must be an array"})
		return errors

	var characters: Dictionary = refs.get("characters", {})
	var evidence: Dictionary = refs.get("evidence", {})
	var chats: Dictionary = refs.get("chats", {})
	var apps: Dictionary = refs.get("apps", {})
	var achievements: Dictionary = refs.get("achievements", {})
	var nodes: Dictionary = refs.get("nodes", {})

	for i in effects.size():
		var item: Variant = effects[i]
		if typeof(item) != TYPE_DICTIONARY:
			errors.append({"index": i, "field": "effects[%d]" % i, "message": "Effect entry must be an object"})
			continue
		var op: String = str(item.get("op", ""))
		if not EpisodeSchema.EFFECT_OPS.has(op):
			errors.append({"index": i, "field": "op", "message": "Unsupported effect op '%s'" % op})
			continue
		match op:
			"set_flag", "clear_flag":
				if not EpisodeSchema.is_valid_id(item.get("flag", "")):
					errors.append({"index": i, "field": "flag", "message": "%s requires valid 'flag' ID" % op})
			"add_evidence", "remove_evidence":
				var ev_id := str(item.get("evidence_id", ""))
				if not EpisodeSchema.is_valid_id(ev_id):
					errors.append({"index": i, "field": "evidence_id", "message": "%s requires valid 'evidence_id'" % op})
				elif not evidence.is_empty() and not evidence.has(ev_id):
					errors.append({"index": i, "field": "evidence_id", "message": "Unknown evidence_id '%s'" % ev_id})
			"modify_trust":
				var cid := str(item.get("character_id", ""))
				if not EpisodeSchema.is_valid_id(cid):
					errors.append({"index": i, "field": "character_id", "message": "modify_trust requires valid 'character_id'"})
				elif not characters.is_empty() and not characters.has(cid):
					errors.append({"index": i, "field": "character_id", "message": "Unknown character_id '%s'" % cid})
				if not (typeof(item.get("delta", null)) in [TYPE_INT, TYPE_FLOAT]):
					errors.append({"index": i, "field": "delta", "message": "modify_trust requires numeric 'delta'"})
			"set_var":
				if not EpisodeSchema.is_valid_id(item.get("name", "")):
					errors.append({"index": i, "field": "name", "message": "set_var requires valid 'name'"})
				if not item.has("value"):
					errors.append({"index": i, "field": "value", "message": "set_var requires 'value'"})
			"unlock_profile":
				var cid := str(item.get("character_id", ""))
				if not characters.is_empty() and not characters.has(cid):
					errors.append({"index": i, "field": "character_id", "message": "Unknown character_id '%s'" % cid})
			"unlock_gallery":
				var cid := str(item.get("character_id", ""))
				var gid := str(item.get("gallery_id", ""))
				if not characters.is_empty() and not characters.has(cid):
					errors.append({"index": i, "field": "character_id", "message": "Unknown character_id '%s'" % cid})
				elif not EpisodeSchema.is_valid_id(gid):
					errors.append({"index": i, "field": "gallery_id", "message": "unlock_gallery requires valid 'gallery_id'"})
			"unlock_chat":
				var ch_id := str(item.get("chat_id", ""))
				if not chats.is_empty() and not chats.has(ch_id):
					errors.append({"index": i, "field": "chat_id", "message": "Unknown chat_id '%s'" % ch_id})
			"unlock_app":
				var app_id := str(item.get("app_id", ""))
				if not apps.is_empty() and not apps.has(app_id):
					errors.append({"index": i, "field": "app_id", "message": "Unknown app_id '%s'" % app_id})
			"complete_objective":
				if not EpisodeSchema.is_valid_id(item.get("objective_id", "")):
					errors.append({"index": i, "field": "objective_id", "message": "complete_objective requires valid 'objective_id'"})
			"award_achievement":
				var ach_id := str(item.get("achievement_id", ""))
				if not achievements.is_empty() and not achievements.has(ach_id):
					errors.append({"index": i, "field": "achievement_id", "message": "Unknown achievement_id '%s'" % ach_id})
			"award_currency":
				var currency := str(item.get("currency", ""))
				if currency != "coins" and currency != "gems":
					errors.append({"index": i, "field": "currency", "message": "currency must be 'coins' or 'gems'"})
				if not (typeof(item.get("amount", null)) in [TYPE_INT, TYPE_FLOAT]):
					errors.append({"index": i, "field": "amount", "message": "award_currency requires numeric 'amount'"})
			"push_notification":
				if str(item.get("title", "")).is_empty():
					errors.append({"index": i, "field": "title", "message": "push_notification requires 'title'"})
			"goto_node":
				var nid := str(item.get("node_id", ""))
				if not nodes.is_empty() and not nodes.has(nid):
					errors.append({"index": i, "field": "node_id", "message": "Unknown goto_node target '%s'" % nid})
	return errors


static func apply_effects(effects: Array, state: Dictionary) -> Dictionary:
	var result := {
		"notifications": [],
		"evidence_added": [],
		"objectives_completed": [],
		"achievements_awarded": [],
		"currency_awards": [],
		"next_node_override": "",
	}
	var flags: Dictionary = state.get("flags", {})
	var evidence_list: Array = state.get("evidence", [])
	var trust_dict: Dictionary = state.get("trust", {})
	var vars_dict: Dictionary = state.get("variables", {})
	var unlocked_profiles: Array = state.get("unlocked_profiles", [])
	var unlocked_gallery: Dictionary = state.get("unlocked_gallery", {})
	var unlocked_chats: Array = state.get("unlocked_chats", [])
	var unlocked_apps: Array = state.get("unlocked_apps", [])
	var objectives_done: Array = state.get("objectives_done", [])
	var achievements: Array = state.get("achievements", [])

	for item in effects:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var op: String = str(item.get("op", ""))
		match op:
			"set_flag":
				flags[str(item["flag"])] = true
			"clear_flag":
				flags.erase(str(item["flag"]))
			"add_evidence":
				var ev_id := str(item["evidence_id"])
				if not evidence_list.has(ev_id):
					evidence_list.append(ev_id)
					result["evidence_added"].append(ev_id)
			"remove_evidence":
				evidence_list.erase(str(item["evidence_id"]))
			"modify_trust":
				var cid := str(item["character_id"])
				var cur := float(trust_dict.get(cid, 0))
				trust_dict[cid] = cur + float(item["delta"])
			"set_var":
				vars_dict[str(item["name"])] = item["value"]
			"unlock_profile":
				var cid := str(item["character_id"])
				if not unlocked_profiles.has(cid):
					unlocked_profiles.append(cid)
			"unlock_gallery":
				var cid := str(item["character_id"])
				var gid := str(item["gallery_id"])
				var arr: Array = unlocked_gallery.get(cid, [])
				if not arr.has(gid):
					arr.append(gid)
				unlocked_gallery[cid] = arr
			"unlock_chat":
				var ch_id := str(item["chat_id"])
				if not unlocked_chats.has(ch_id):
					unlocked_chats.append(ch_id)
			"unlock_app":
				var app_id := str(item["app_id"])
				if not unlocked_apps.has(app_id):
					unlocked_apps.append(app_id)
			"complete_objective":
				var obj_id := str(item["objective_id"])
				if not objectives_done.has(obj_id):
					objectives_done.append(obj_id)
					result["objectives_completed"].append(obj_id)
			"award_achievement":
				var ach_id := str(item["achievement_id"])
				if not achievements.has(ach_id):
					achievements.append(ach_id)
					result["achievements_awarded"].append(ach_id)
			"award_currency":
				result["currency_awards"].append({
					"currency": str(item["currency"]),
					"amount": int(item["amount"]),
				})
			"push_notification":
				result["notifications"].append({
					"title": str(item.get("title", "")),
					"body": str(item.get("body", "")),
					"chat_id": str(item.get("chat_id", "")),
					"character_id": str(item.get("character_id", "")),
				})
			"goto_node":
				result["next_node_override"] = str(item.get("node_id", ""))

	state["flags"] = flags
	state["evidence"] = evidence_list
	state["trust"] = trust_dict
	state["variables"] = vars_dict
	state["unlocked_profiles"] = unlocked_profiles
	state["unlocked_gallery"] = unlocked_gallery
	state["unlocked_chats"] = unlocked_chats
	state["unlocked_apps"] = unlocked_apps
	state["objectives_done"] = objectives_done
	state["achievements"] = achievements
	return result
