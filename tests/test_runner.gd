extends Node

const TEST_SUITES: Array[String] = [
	"res://tests/midi_test.gd",
	"res://tests/particle_test.gd",
]


func _ready() -> void:
	var exit_code := run_tests()
	get_tree().quit(exit_code)


func run_tests() -> int:
	var total_passed := 0
	var total_failed := 0

	for suite_path in TEST_SUITES:
		var script := load(suite_path)
		if script == null:
			push_error("Failed to load test suite: %s" % suite_path)
			total_failed += 1
			continue

		var suite = script.new()
		print("=== Running %s ===" % suite_path)
		var methods: Array[String] = []
		for method_info in suite.get_method_list():
			var method_name: String = method_info.name
			if method_name.begins_with("test_"):
				methods.append(method_name)

		for method_name in methods:
			suite.reset_failures()
			suite.call(method_name)
			if suite.failures.is_empty():
				total_passed += 1
				print("  [PASS] %s" % method_name)
			else:
				total_failed += 1
				print("  [FAIL] %s" % method_name)
				for failure in suite.failures:
					printerr("    - %s" % failure)

	print("=== Summary: %d passed, %d failed ===" % [total_passed, total_failed])
	return 0 if total_failed == 0 else 1
