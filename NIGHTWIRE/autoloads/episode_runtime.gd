extends Node
## Reusable data-driven story runtime executing validated NIGHTWIRE episode packages.
## Contains zero story-specific text, character names, or puzzle solutions.

var _manifest: Dictionary = {}
var _episode: Dictionary = {}
var _package_dir: String = ""
var _state: Dictionary = {}
var _active: bool = false
var _instant_mode: bool = false
var _sequence_running: bool = false
var _pending_call_id: String = ""
var _call_redials_used: int = 0
var _active_slot_id: String = "slot_0"
var _step_guard: int = 0

const MAX_AUTO_STEPS_PER_TICK := 128


func set_instant_mode(enabled: bool) -> void:
	_instant_mode = enabled


func is_episode_loaded() -> bool:
	return _active


func get_state_snapshot() -> Dictionary:
	return _state.duplicate(true)


func get_characters() -> Dictionary:
	return _episode.get("characters", {}).duplicate(true)


func get_chats() -> Dictionary:
	return _episode.get("chats", {}).duplicate(true)


func get_evidence_definitions() -> Dictionary:
	return _episode.get("evidence", {}).duplicate(true)


func get_apps_definitions() -> Dictionary:
	return _episode.get("apps", {}).duplicate(true)


func get_achievements_definitions() -> Dictionary:
	return _episode.get("achievements", {}).duplicate(true)


func get_manifest() -> Dictionary:
	return _manifest.duplicate(true)


func get_package_dir() -> String:
	return _package_dir


func get_calls() -> Dictionary:
	return _episode.get("calls", {}).duplicate(true)


func resolve_character_display_name(character_id: String) -> String:
	var chars: Dictionary = _episode.get("characters", {})
	if not chars.has(character_id):
		return character_id
	var ch: Dictionary = chars[character_id]
	var hidden := str(ch.get("hidden_name", ""))
	var rev_cond := str(ch.get("reveal_condition", ""))
	if not hidden.is_empty() and not rev_cond.is_empty():
		var eval_res := ConditionEvaluator.evaluate(rev_cond, _state)
		if eval_res.get("ok", false) and eval_res.get("value", false):
			return hidden
	return str(ch.get("display_name", character_id))


func get_visible_chats() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var chats: Dictionary = _episode.get("chats", {})
	var unlocked: Array = _state.get("unlocked_chats", [])
	var histories: Dictionary = _state.get("chat_histories", {})
	var unreads: Dictionary = _state.get("unread_counts", {})
	for cid_var in chats.keys():
		var cid := str(cid_var)
		var ch: Dictionary = chats[cid_var]
		if bool(ch.get("initially_unlocked", false)) or unlocked.has(cid):
			var entry := ch.duplicate(true)
			entry["id"] = cid
			entry["messages"] = histories.get(cid, []).duplicate(true)
			entry["unread_count"] = int(unreads.get(cid, 0))
			result.append(entry)
	return result


func get_available_choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var current_id := str(_state.get("current_node", ""))
	var nodes: Dictionary = _episode.get("nodes", {})
	if not nodes.has(current_id):
		return out
	var node: Dictionary = nodes[current_id]
	if str(node.get("type", "")) != "choice_prompt":
		return out
	for ch in node.get("choices", []):
		if typeof(ch) != TYPE_DICTIONARY:
			continue
		var cond := str(ch.get("condition", ""))
		var eval_res := ConditionEvaluator.evaluate(cond, _state)
		if eval_res.get("ok", false) and eval_res.get("value", false):
			out.append(ch.duplicate(true))
	return out


func get_current_choice_chat_id() -> String:
	var current_id := str(_state.get("current_node", ""))
	var nodes: Dictionary = _episode.get("nodes", {})
	if not nodes.has(current_id):
		return ""
	var node: Dictionary = nodes[current_id]
	if str(node.get("type", "")) != "choice_prompt":
		return ""
	return str(node.get("chat_id", ""))


func start_episode(manifest: Dictionary, episode: Dictionary, package_dir: String = "", slot_id: String = "slot_0", saved_state: Dictionary = {}) -> Dictionary:
	var ep_id := str(episode.get("episode_id", ""))
	var version := str(episode.get("version", ""))
	EventBus.episode_load_started.emit(ep_id, version)

	var verify := EpisodeVerifier.verify_package(manifest, episode, package_dir)
	if not verify.get("valid", false):
		var first_err: String = "Episode validation failed"
		var errs: Array = verify.get("errors", [])
		if not errs.is_empty():
			first_err = str(errs[0].get("message", first_err))
		AppLogger.error("EpisodeRuntime", "Verification failed for %s: %s" % [ep_id, first_err], first_err)
		EventBus.episode_load_failed.emit(ep_id, first_err)
		return {"ok": false, "errors": errs}

	_manifest = manifest.duplicate(true)
	_episode = episode.duplicate(true)
	_package_dir = package_dir
	_active_slot_id = slot_id
	_pending_call_id = ""
	_call_redials_used = 0
	_sequence_running = false

	if not saved_state.is_empty():
		_state = saved_state.duplicate(true)
		_state["episode_version"] = version
	else:
		_state = _create_initial_state(episode)

	_active = true
	EventBus.episode_ready.emit(ep_id, version, _manifest)
	EventBus.runtime_updated.emit(get_state_snapshot())

	if saved_state.is_empty():
		await _execute_current_node()
	else:
		_emit_blocking_prompt_if_needed()

	return {"ok": true}


func submit_choice(choice_id: String) -> Dictionary:
	if not _active or _sequence_running:
		return {"ok": false, "error": "Runtime not ready for choice"}
	var current_id := str(_state.get("current_node", ""))
	var node: Dictionary = _episode.get("nodes", {}).get(current_id, {})
	if str(node.get("type", "")) != "choice_prompt":
		return {"ok": false, "error": "Current node '%s' is not a choice_prompt" % current_id}

	var matched: Dictionary = {}
	for ch in get_available_choices():
		if str(ch.get("id", "")) == choice_id:
			matched = ch
			break
	if matched.is_empty():
		return {"ok": false, "error": "Choice '%s' is unavailable or invalid" % choice_id}

	var chat_id := str(node.get("chat_id", ""))
	var choice_text := str(matched.get("text", ""))
	if not bool(matched.get("silent", false)) and not choice_text.is_empty():
		_append_message(chat_id, {
			"sender_id": "player",
			"message_type": "text",
			"text": choice_text,
			"timestamp": _format_now_time(),
		}, false)

	var history: Array = _state.get("choice_history", [])
	history.append({
		"node_id": current_id,
		"choice_id": choice_id,
	})
	_state["choice_history"] = history

	var next_override := _apply_effects_and_emit(matched.get("effects", []))
	var next_node := next_override if not next_override.is_empty() else str(matched.get("next_node", ""))
	_state["current_node"] = next_node
	_persist_progress()
	EventBus.runtime_updated.emit(get_state_snapshot())

	await _execute_current_node()
	return {"ok": true}


func accept_call() -> Dictionary:
	if not _active or _pending_call_id.is_empty():
		return {"ok": false, "error": "No pending call"}
	var call_obj: Dictionary = _episode.get("calls", {}).get(_pending_call_id, {})
	EventBus.call_state_changed.emit(_pending_call_id, "active", call_obj)
	var on_accept := str(call_obj.get("on_accept_node", ""))
	if not on_accept.is_empty():
		_state["current_node"] = on_accept
		_pending_call_id = ""
		_persist_progress()
		await _execute_current_node()
	return {"ok": true}


func decline_call() -> Dictionary:
	if not _active or _pending_call_id.is_empty():
		return {"ok": false, "error": "No pending call"}
	var call_id := _pending_call_id
	var call_obj: Dictionary = _episode.get("calls", {}).get(call_id, {})
	var max_redials := int(call_obj.get("max_redials", 0))
	var redial_delay := float(call_obj.get("redial_delay_sec", 8.0))

	EventBus.call_state_changed.emit(call_id, "declined", call_obj)

	if _call_redials_used < max_redials:
		_call_redials_used += 1
		if _instant_mode:
			EventBus.call_state_changed.emit(call_id, "ringing", call_obj)
		else:
			await get_tree().create_timer(redial_delay).timeout
			if _active and _pending_call_id == call_id:
				EventBus.call_state_changed.emit(call_id, "ringing", call_obj)
		return {"ok": true, "redial_scheduled": true, "attempt": _call_redials_used}

	_pending_call_id = ""
	var on_max_decline := str(call_obj.get("on_max_decline_node", call_obj.get("on_decline_node", "")))
	if not on_max_decline.is_empty():
		_state["current_node"] = on_max_decline
		_persist_progress()
		await _execute_current_node()
	return {"ok": true, "redial_scheduled": false}


func complete_call() -> Dictionary:
	if not _active or _pending_call_id.is_empty():
		return {"ok": false, "error": "No active call"}
	var call_id := _pending_call_id
	var call_obj: Dictionary = _episode.get("calls", {}).get(call_id, {})
	_pending_call_id = ""

	var call_log: Array = _state.get("call_log", [])
	call_log.append({"call_id": call_id, "status": "completed"})
	_state["call_log"] = call_log

	EventBus.call_state_changed.emit(call_id, "ended", call_obj)
	var current_node: Dictionary = _episode.get("nodes", {}).get(str(_state.get("current_node", "")), {})
	var next_node := str(call_obj.get("on_complete_node", current_node.get("next_node", "")))
	if not next_node.is_empty():
		_state["current_node"] = next_node
		_persist_progress()
		await _execute_current_node()
	return {"ok": true}


func submit_puzzle_attempt(puzzle_id: String, submission: Variant) -> Dictionary:
	if not _active:
		return {"ok": false, "error": "No active episode"}
	var puzzles: Dictionary = _episode.get("puzzles", {})
	if not puzzles.has(puzzle_id):
		return {"ok": false, "error": "Unknown puzzle '%s'" % puzzle_id}
	var puzzle: Dictionary = puzzles[puzzle_id]
	var eval_res := MinigameRegistry.evaluate_submission(puzzle, submission)
	var solved := bool(eval_res.get("solved", false))

	var puzzle_states: Dictionary = _state.get("puzzles", {})
	var entry: Dictionary = puzzle_states.get(puzzle_id, {"attempts": 0, "solved": false})
	entry["attempts"] = int(entry.get("attempts", 0)) + 1
	if solved:
		entry["solved"] = true
	puzzle_states[puzzle_id] = entry
	_state["puzzles"] = puzzle_states

	EventBus.puzzle_completed.emit(puzzle_id, solved)

	if solved:
		var override := _apply_effects_and_emit(puzzle.get("on_solve_effects", []))
		var next_node := override if not override.is_empty() else str(puzzle.get("on_solve_node", ""))
		if not next_node.is_empty():
			_state["current_node"] = next_node
			_persist_progress()
			await _execute_current_node()
	else:
		var fail_node := str(puzzle.get("on_fail_node", ""))
		if not fail_node.is_empty():
			_state["current_node"] = fail_node
			_persist_progress()
			await _execute_current_node()
		else:
			_persist_progress()

	return eval_res


func mark_chat_read(chat_id: String) -> void:
	var unreads: Dictionary = _state.get("unread_counts", {})
	unreads[chat_id] = 0
	_state["unread_counts"] = unreads
	_persist_progress()
	EventBus.runtime_updated.emit(get_state_snapshot())


func toggle_gallery_bookmark(character_id: String, gallery_id: String) -> bool:
	var bookmarks: Dictionary = _state.get("bookmarked_gallery", {})
	var arr: Array = bookmarks.get(character_id, [])
	var is_now_bookmarked := false
	if arr.has(gallery_id):
		arr.erase(gallery_id)
		is_now_bookmarked = false
	else:
		arr.append(gallery_id)
		is_now_bookmarked = true
	bookmarks[character_id] = arr
	_state["bookmarked_gallery"] = bookmarks
	_persist_progress()
	EventBus.runtime_updated.emit(get_state_snapshot())
	return is_now_bookmarked


func replay_from_choice_history(manifest: Dictionary, episode: Dictionary, choice_history: Array, puzzle_solutions: Dictionary = {}) -> Dictionary:
	var prev_instant := _instant_mode
	set_instant_mode(true)
	var start_res := await start_episode(manifest, episode, "", "replay_temp", {})
	if not start_res.get("ok", false):
		set_instant_mode(prev_instant)
		return start_res

	for item in choice_history:
		if not _active:
			break
		var cur_node_id := str(_state.get("current_node", ""))
		var cur_node: Dictionary = _episode.get("nodes", {}).get(cur_node_id, {})
		var ntype := str(cur_node.get("type", ""))
		if ntype == "puzzle_gate":
			var pid := str(cur_node.get("puzzle_id", ""))
			if puzzle_solutions.has(pid):
				await submit_puzzle_attempt(pid, puzzle_solutions[pid])
		var ch_id := str(item.get("choice_id", item)) if typeof(item) == TYPE_DICTIONARY else str(item)
		var res := await submit_choice(ch_id)
		if not res.get("ok", false):
			set_instant_mode(prev_instant)
			return {"ok": false, "error": "Replay diverged at '%s': %s" % [ch_id, str(res.get("error", ""))]}

	set_instant_mode(prev_instant)
	return {"ok": true, "state": get_state_snapshot()}


func _create_initial_state(episode: Dictionary) -> Dictionary:
	var unlocked_chats: Array = []
	var chats: Dictionary = episode.get("chats", {})
	for cid in chats.keys():
		if bool(chats[cid].get("initially_unlocked", false)):
			unlocked_chats.append(str(cid))

	var unlocked_apps: Array = []
	var apps: Dictionary = episode.get("apps", {})
	for aid in apps.keys():
		if bool(apps[aid].get("initially_unlocked", false)):
			unlocked_apps.append(str(aid))

	var trust_init: Dictionary = {}
	var chars: Dictionary = episode.get("characters", {})
	for char_id in chars.keys():
		trust_init[str(char_id)] = float(chars[char_id].get("initial_trust", 0))

	return {
		"episode_id": str(episode.get("episode_id", "")),
		"episode_version": str(episode.get("version", "")),
		"current_node": str(episode.get("start_node", "")),
		"flags": {},
		"variables": {},
		"trust": trust_init,
		"evidence": [],
		"objectives_done": [],
		"achievements": [],
		"puzzles": {},
		"choice_history": [],
		"unlocked_profiles": [],
		"unlocked_gallery": {},
		"bookmarked_gallery": {},
		"unlocked_chats": unlocked_chats,
		"unlocked_apps": unlocked_apps,
		"chat_histories": {},
		"unread_counts": {},
		"call_log": [],
		"completed": false,
		"ending_id": "",
	}


func _execute_current_node() -> void:
	_step_guard = 0
	while _active:
		_step_guard += 1
		if _step_guard > MAX_AUTO_STEPS_PER_TICK:
			AppLogger.error("EpisodeRuntime", "Auto-step guard triggered at node '%s'" % str(_state.get("current_node", "")), "Story execution paused safely.")
			break

		var node_id := str(_state.get("current_node", ""))
		var nodes: Dictionary = _episode.get("nodes", {})
		if not nodes.has(node_id):
			AppLogger.error("EpisodeRuntime", "Missing destination node '%s'" % node_id, "Story node missing.")
			break

		var node: Dictionary = nodes[node_id]
		var ntype := str(node.get("type", ""))
		match ntype:
			"message_sequence":
				_sequence_running = true
				var next_override := await _run_message_sequence(node)
				_sequence_running = false
				var next_node := next_override if not next_override.is_empty() else str(node.get("next_node", ""))
				if next_node.is_empty():
					_persist_progress()
					break
				_state["current_node"] = next_node
				_persist_progress()
				EventBus.runtime_updated.emit(get_state_snapshot())

			"branch":
				var chosen_node := ""
				var next_override := ""
				for br in node.get("branches", []):
					if typeof(br) != TYPE_DICTIONARY:
						continue
					var cond_res := ConditionEvaluator.evaluate(str(br.get("condition", "")), _state)
					if cond_res.get("ok", false) and cond_res.get("value", false):
						next_override = _apply_effects_and_emit(br.get("effects", []))
						chosen_node = next_override if not next_override.is_empty() else str(br.get("next_node", ""))
						break
				if chosen_node.is_empty():
					chosen_node = str(node.get("fallback_node", ""))
				if chosen_node.is_empty():
					break
				_state["current_node"] = chosen_node
				_persist_progress()
				EventBus.runtime_updated.emit(get_state_snapshot())

			"choice_prompt":
				EventBus.choices_available.emit(str(node.get("chat_id", "")), get_available_choices())
				break

			"call_event":
				var cid := str(node.get("call_id", ""))
				_pending_call_id = cid
				_call_redials_used = 0
				var call_obj: Dictionary = _episode.get("calls", {}).get(cid, {})
				EventBus.call_state_changed.emit(cid, "ringing", call_obj)
				break

			"puzzle_gate":
				var pid := str(node.get("puzzle_id", ""))
				var p_obj: Dictionary = _episode.get("puzzles", {}).get(pid, {})
				EventBus.puzzle_requested.emit(pid, p_obj.duplicate(true))
				break

			"ending":
				_apply_effects_and_emit(node.get("effects", []))
				_state["completed"] = true
				_state["ending_id"] = str(node.get("ending_id", ""))
				_persist_progress()
				EventBus.runtime_updated.emit(get_state_snapshot())
				EventBus.episode_completed.emit(_state["ending_id"], node.duplicate(true))
				break

			_:
				AppLogger.error("EpisodeRuntime", "Unsupported node type '%s'" % ntype)
				break


func _run_message_sequence(node: Dictionary) -> String:
	var override := ""
	for ev in node.get("events", []):
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		var cond := str(ev.get("condition", ""))
		var eval_res := ConditionEvaluator.evaluate(cond, _state)
		if not eval_res.get("ok", false) or not eval_res.get("value", false):
			continue

		var delay_sec := float(ev.get("delay_sec", 0.0))
		if delay_sec > 0.0 and not _instant_mode:
			await get_tree().create_timer(delay_sec).timeout
			if not _active:
				return ""

		var chat_id := str(ev.get("chat_id", ""))
		var sender_id := str(ev.get("sender_id", ""))
		var typing_sec := float(ev.get("typing_sec", 0.0))
		if typing_sec > 0.0 and not _instant_mode and sender_id != "player" and not sender_id.is_empty():
			EventBus.typing_state_changed.emit(chat_id, sender_id, true)
			await get_tree().create_timer(typing_sec).timeout
			EventBus.typing_state_changed.emit(chat_id, sender_id, false)
			if not _active:
				return ""

		var msg := {
			"sender_id": sender_id,
			"message_type": str(ev.get("message_type", "text")),
			"text": str(ev.get("text", "")),
			"media_id": str(ev.get("media_id", "")),
			"timestamp": _format_now_time(),
		}
		_append_message(chat_id, msg, sender_id != "player")

		var eff_override := _apply_effects_and_emit(ev.get("effects", []))
		if not eff_override.is_empty():
			override = eff_override
	return override


func _append_message(chat_id: String, msg: Dictionary, increment_unread: bool) -> void:
	var unlocked: Array = _state.get("unlocked_chats", [])
	if not unlocked.has(chat_id):
		unlocked.append(chat_id)
		_state["unlocked_chats"] = unlocked

	var histories: Dictionary = _state.get("chat_histories", {})
	var list: Array = histories.get(chat_id, [])
	list.append(msg)
	histories[chat_id] = list
	_state["chat_histories"] = histories

	if increment_unread:
		var unreads: Dictionary = _state.get("unread_counts", {})
		unreads[chat_id] = int(unreads.get(chat_id, 0)) + 1
		_state["unread_counts"] = unreads

	EventBus.message_delivered.emit(chat_id, msg)


func _apply_effects_and_emit(effects: Variant) -> String:
	if typeof(effects) != TYPE_ARRAY or effects.is_empty():
		return ""
	var out := EffectExecutor.apply_effects(effects, _state)
	for ev_id in out.get("evidence_added", []):
		var ev_def: Dictionary = _episode.get("evidence", {}).get(ev_id, {})
		EventBus.evidence_unlocked.emit(ev_id, ev_def.duplicate(true))
	for obj_id in out.get("objectives_completed", []):
		EventBus.objective_completed.emit(obj_id)
	for ach_id in out.get("achievements_awarded", []):
		var ach_def: Dictionary = _episode.get("achievements", {}).get(ach_id, {})
		EventBus.achievement_awarded.emit(ach_id, ach_def.duplicate(true))
	for award in out.get("currency_awards", []):
		SaveManager.add_currency(str(award["currency"]), int(award["amount"]))
	for notif in out.get("notifications", []):
		EventBus.notification_pushed.emit(notif)
	return str(out.get("next_node_override", ""))


func _emit_blocking_prompt_if_needed() -> void:
	var node_id := str(_state.get("current_node", ""))
	var node: Dictionary = _episode.get("nodes", {}).get(node_id, {})
	var ntype := str(node.get("type", ""))
	if ntype == "choice_prompt":
		EventBus.choices_available.emit(str(node.get("chat_id", "")), get_available_choices())
	elif ntype == "call_event":
		var cid := str(node.get("call_id", ""))
		_pending_call_id = cid
		EventBus.call_state_changed.emit(cid, "ringing", _episode.get("calls", {}).get(cid, {}))
	elif ntype == "puzzle_gate":
		var pid := str(node.get("puzzle_id", ""))
		EventBus.puzzle_requested.emit(pid, _episode.get("puzzles", {}).get(pid, {}).duplicate(true))


func _persist_progress() -> void:
	if _active_slot_id == "replay_temp":
		return
	var ep_id := str(_state.get("episode_id", ""))
	if not ep_id.is_empty() and SaveManager:
		SaveManager.save_episode_state(ep_id, _active_slot_id, _state)


func _format_now_time() -> String:
	var dt := Time.get_time_dict_from_system()
	var hour := int(dt.get("hour", 12))
	var minute := int(dt.get("minute", 0))
	var ampm := "AM" if hour < 12 else "PM"
	var h12 := hour % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, minute, ampm]
