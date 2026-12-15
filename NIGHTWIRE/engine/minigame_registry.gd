class_name MinigameRegistry
extends RefCounted
## Data-driven registry for reusable puzzle/minigame evaluation.
## Puzzle answers and layouts live strictly in episode data, never hardcoded here.


static func is_supported(minigame_type: String) -> bool:
	return EpisodeSchema.MINIGAME_TYPES.has(minigame_type)


static func evaluate_submission(puzzle: Dictionary, submission: Variant) -> Dictionary:
	var mtype := str(puzzle.get("minigame_type", ""))
	var config: Dictionary = puzzle.get("config", {})
	match mtype:
		"code_decryptor":
			var expected := str(config.get("code", ""))
			var actual := str(submission)
			var solved: bool = not expected.is_empty() and actual == expected
			return {"ok": true, "solved": solved, "feedback": "Decrypted" if solved else "Incorrect code"}

		"clue_matching":
			var expected_pairs: Dictionary = config.get("pairs", {})
			if typeof(submission) != TYPE_DICTIONARY:
				return {"ok": false, "solved": false, "feedback": "Submission must map clues"}
			var solved: bool = expected_pairs.size() > 0 and submission.size() == expected_pairs.size()
			if solved:
				for k in expected_pairs.keys():
					if str(submission.get(k, "")) != str(expected_pairs[k]):
						solved = false
						break
			return {"ok": true, "solved": solved, "feedback": "Matches confirmed" if solved else "Pairs do not match"}

		"evidence_ordering":
			var expected_order: Array = config.get("expected_order", [])
			if typeof(submission) != TYPE_ARRAY:
				return {"ok": false, "solved": false, "feedback": "Submission must be an ordered list"}
			var solved: bool = expected_order.size() > 0 and submission == expected_order
			return {"ok": true, "solved": solved, "feedback": "Sequence verified" if solved else "Incorrect order"}

		"sequence_pattern":
			var expected_seq: Array = config.get("solution", [])
			if typeof(submission) != TYPE_ARRAY:
				return {"ok": false, "solved": false, "feedback": "Submission must be a sequence array"}
			var solved: bool = expected_seq.size() > 0 and submission == expected_seq
			return {"ok": true, "solved": solved, "feedback": "Pattern accepted" if solved else "Pattern mismatch"}

		"timed_decision":
			var valid_options: Array = config.get("winning_options", [])
			var chosen := str(submission)
			var solved: bool = valid_options.has(chosen)
			return {"ok": true, "solved": solved, "feedback": "Decision recorded"}

		"branching_investigation":
			var required_steps: Array = config.get("required_findings", [])
			if typeof(submission) != TYPE_ARRAY:
				return {"ok": false, "solved": false, "feedback": "Submission must list findings"}
			var solved: bool = true
			for req in required_steps:
				if not submission.has(req):
					solved = false
					break
			return {"ok": true, "solved": solved, "feedback": "Investigation complete" if solved else "Missing findings"}

		_:
			return {"ok": false, "solved": false, "feedback": "Unsupported minigame type '%s'" % mtype}
