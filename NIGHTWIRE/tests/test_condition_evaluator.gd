class_name TestConditionEvaluator
extends RefCounted


static func run() -> Array[String]:
	var failures: Array[String] = []
	var state := {
		"flags": {"knows_maya_name": true},
		"evidence": ["ev_locker_tag"],
		"trust": {"maya": 2},
		"choice_history": [{"node_id": "n1", "choice_id": "ch_help"}],
		"puzzles": {"pz_keypad": {"solved": true}},
		"objectives_done": ["obj_1"],
		"variables": {"attempts": 3},
	}

	var should_pass := [
		"flag(\"knows_maya_name\")",
		"has_evidence(\"ev_locker_tag\") AND trust(\"maya\") >= 2",
		"NOT flag(\"missing\") AND (choice(\"ch_help\") OR puzzle_solved(\"other\"))",
		"puzzle_solved(\"pz_keypad\") AND objective_done(\"obj_1\")",
		"var(\"attempts\") == 3",
	]
	for expr in should_pass:
		var res := ConditionEvaluator.evaluate(expr, state)
		if not res.get("ok", false) or not res.get("value", false):
			failures.append("Expected true for '%s', got %s" % [expr, str(res)])

	var should_fail_eval := [
		"flag(\"missing\")",
		"trust(\"maya\") > 5",
		"NOT has_evidence(\"ev_locker_tag\")",
	]
	for expr in should_fail_eval:
		var res := ConditionEvaluator.evaluate(expr, state)
		if not res.get("ok", false) or res.get("value", true):
			failures.append("Expected false for '%s', got %s" % [expr, str(res)])

	var invalid_exprs := [
		"unknown_fn(\"x\")",
		"flag(\"unterminated)",
		"trust(\"maya\") >=",
	]
	for expr in invalid_exprs:
		var v := ConditionEvaluator.validate_expression(expr)
		if v.get("ok", true):
			failures.append("Expected validation error for '%s'" % expr)

	return failures
