class_name TestEpisodeVerifier
extends RefCounted


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Valid minimal fixture passes
	var m1 := EpisodeParser.parse_json_file("res://tests/fixtures/valid_minimal_episode/manifest.json", "manifest")
	var e1 := EpisodeParser.parse_json_file("res://tests/fixtures/valid_minimal_episode/episode.json", "episode")
	if not m1.get("ok", false) or not e1.get("ok", false):
		failures.append("Valid minimal fixture failed to parse JSON")
		return failures
	var v1 := EpisodeVerifier.verify_package(m1["data"], e1["data"])
	if not v1.get("valid", false):
		failures.append("Valid minimal fixture rejected: %s" % str(v1.get("errors", [])))

	# 2. Second completely distinct fixture passes
	var m2 := EpisodeParser.parse_json_file("res://tests/fixtures/valid_alt_episode/manifest.json", "manifest")
	var e2 := EpisodeParser.parse_json_file("res://tests/fixtures/valid_alt_episode/episode.json", "episode")
	var v2 := EpisodeVerifier.verify_package(m2["data"], e2["data"])
	if not v2.get("valid", false):
		failures.append("Valid alternate fixture rejected: %s" % str(v2.get("errors", [])))

	# 3. Malformed JSON rejected with structured error
	var bad_json := EpisodeVerifier.verify_json_strings("{bad json", "{}")
	if bad_json.get("valid", true) or bad_json.get("errors", []).is_empty():
		failures.append("Malformed JSON was not rejected")

	# 4. Unsupported schema version rejected
	var bad_schema_m: Dictionary = m1["data"].duplicate(true)
	bad_schema_m["schema_version"] = "99.0"
	var v_schema := EpisodeVerifier.verify_package(bad_schema_m, e1["data"])
	if v_schema.get("valid", true):
		failures.append("Unsupported schema_version 99.0 was not rejected")

	# 5. Path traversal rejected
	var bad_path_m: Dictionary = m1["data"].duplicate(true)
	bad_path_m["media"] = [{"id": "bad", "path": "../../etc/passwd", "type": "image", "required": false}]
	var v_path := EpisodeVerifier.verify_package(bad_path_m, e1["data"])
	if v_path.get("valid", true):
		failures.append("Path traversal in media path was not rejected")

	# 6. Broken choice destination rejected
	var bad_dest_e: Dictionary = e1["data"].duplicate(true)
	bad_dest_e["nodes"]["n_choice_reply"]["choices"][0]["next_node"] = "missing_node_xyz"
	var v_dest := EpisodeVerifier.verify_package(m1["data"], bad_dest_e)
	if v_dest.get("valid", true):
		failures.append("Broken choice destination was not rejected")

	# 7. Automatic-node infinite cycle detected
	var cyc_e: Dictionary = e2["data"].duplicate(true)
	cyc_e["nodes"]["h_auto_a"] = {"type": "message_sequence", "events": [], "next_node": "h_auto_b"}
	cyc_e["nodes"]["h_auto_b"] = {"type": "message_sequence", "events": [], "next_node": "h_auto_a"}
	var v_cyc := EpisodeVerifier.verify_package(m2["data"], cyc_e)
	var found_cycle_err := false
	for err in v_cyc.get("errors", []):
		if str(err.get("code", "")) == "AUTO_NODE_CYCLE":
			found_cycle_err = true
			break
	if v_cyc.get("valid", true) or not found_cycle_err:
		failures.append("Automatic-node cycle was not detected with AUTO_NODE_CYCLE")

	return failures
