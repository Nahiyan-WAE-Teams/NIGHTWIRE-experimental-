class_name TestSaveManager
extends RefCounted


static func run(save_mgr: Node) -> Array[String]:
	var failures: Array[String] = []
	var test_root := "user://test_saves_isolated"
	save_mgr.set_save_root(test_root)

	var state_v1 := {
		"episode_id": "ep_test",
		"episode_version": "1.0.0",
		"current_node": "n_old",
		"flags": {"clue_found": true},
		"trust": {"char_a": 3},
		"evidence": ["ev_1"],
		"choice_history": [{"node_id": "n1", "choice_id": "c1"}],
	}

	var save_res: Dictionary = save_mgr.save_episode_state("ep_test", "slot_0", state_v1)
	if not save_res.get("ok", false):
		failures.append("Failed to save episode state")
		return failures

	# Write second save so .bak is populated, then corrupt primary file
	state_v1["trust"]["char_a"] = 4
	save_mgr.save_episode_state("ep_test", "slot_0", state_v1)

	var primary_path := test_root.path_join("episodes").path_join("ep_test").path_join("slot_0.json")
	var corrupt := FileAccess.open(primary_path, FileAccess.WRITE)
	if corrupt != null:
		corrupt.store_string("{CORRUPTED_SAVE_DATA")
		corrupt.close()

	var loaded: Dictionary = save_mgr.load_episode_state("ep_test", "slot_0")
	if not loaded.get("ok", false) or not bool(loaded.get("recovered_from_backup", false)):
		failures.append("Backup recovery did not trigger on corrupted primary save")

	# Episode update preserves progress using migration_aliases
	var updated_episode := {
		"episode_id": "ep_test",
		"version": "1.1.0",
		"start_node": "n_start",
		"migration_aliases": {
			"nodes": {"n_old": "n_new"}
		},
		"nodes": {
			"n_start": {"type": "ending", "ending_id": "e1"},
			"n_new": {"type": "ending", "ending_id": "e2"},
		},
	}
	var migrated_load: Dictionary = save_mgr.load_episode_state("ep_test", "slot_0", updated_episode)
	var m_state: Dictionary = migrated_load.get("state", {})
	if str(m_state.get("current_node", "")) != "n_new" or not bool(m_state.get("flags", {}).get("clue_found", false)):
		failures.append("Episode update did not preserve/migrate state properly")

	save_mgr.set_save_root(SaveManager.DEFAULT_SAVE_ROOT)
	return failures
