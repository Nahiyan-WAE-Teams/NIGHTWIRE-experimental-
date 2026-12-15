extends Node
## Runs all NIGHTWIRE engine unit tests and reports PASS/FAIL counts.
## Intended to be run via Godot 4 (`godot --headless --path NIGHTWIRE --scene res://tests/test_runner.tscn`).


func _ready() -> void:
	var all_failures: Array[String] = []

	all_failures.append_array(TestEpisodeVerifier.run())
	all_failures.append_array(TestConditionEvaluator.run())
	all_failures.append_array(await TestEpisodeRuntime.run(EpisodeRuntime))
	all_failures.append_array(TestSaveManager.run(SaveManager))
	all_failures.append_array(await TestPhase5UiFlow.run(self))

	if all_failures.is_empty():
		print("[NIGHTWIRE TESTS] ALL PASSED")
		get_tree().quit(0)
	else:
		for f in all_failures:
			push_error("[NIGHTWIRE TEST FAIL] %s" % f)
		get_tree().quit(1)
