class_name TestEpisodeRuntime
extends RefCounted


static func run(runtime: Node) -> Array[String]:
	var failures: Array[String] = []
	runtime.set_instant_mode(true)

	var m1: Dictionary = EpisodeParser.parse_json_file("res://tests/fixtures/valid_minimal_episode/manifest.json", "manifest")["data"]
	var e1: Dictionary = EpisodeParser.parse_json_file("res://tests/fixtures/valid_minimal_episode/episode.json", "episode")["data"]

	# Branch 1: Help -> Accept voice call -> Evidence -> Video call -> Solve keypad -> ending_signal_restored
	await runtime.start_episode(m1, e1, "", "test_slot_a", {})
	await runtime.submit_choice("ch_help")
	await runtime.accept_call()
	await runtime.complete_call()

	var avail: Array[Dictionary] = runtime.get_available_choices()
	if avail.size() != 2:
		failures.append("Expected 2 available choices at evidence gate, got %d" % avail.size())

	await runtime.submit_choice("ch_use_tag")
	await runtime.accept_call()
	await runtime.complete_call()
	await runtime.submit_puzzle_attempt("pz_keypad", "4719")

	var snap: Dictionary = runtime.get_state_snapshot()
	if not bool(snap.get("completed", false)) or str(snap.get("ending_id", "")) != "ending_signal_restored":
		failures.append("Expected ending_signal_restored, got %s" % str(snap.get("ending_id", "")))

	# Branch 2: Second independent episode fixture runs cleanly with different cast & clue_matching puzzle
	var m2: Dictionary = EpisodeParser.parse_json_file("res://tests/fixtures/valid_alt_episode/manifest.json", "manifest")["data"]
	var e2: Dictionary = EpisodeParser.parse_json_file("res://tests/fixtures/valid_alt_episode/episode.json", "episode")["data"]
	await runtime.start_episode(m2, e2, "", "test_slot_b", {})
	await runtime.submit_puzzle_attempt("pz_manifest_match", {"crate_a": "pier_2", "crate_b": "pier_9"})
	var snap2: Dictionary = runtime.get_state_snapshot()
	if str(snap2.get("ending_id", "")) != "harbor_cleared":
		failures.append("Expected harbor_cleared on alt fixture, got %s" % str(snap2.get("ending_id", "")))

	return failures
