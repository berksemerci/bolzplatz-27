# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Runs every test_*.gd file in this folder without opening a window:
##
##   godot --headless --path godot --script res://tests/run_tests.gd
##
## Pass a name after "--" to run only the files containing it:
##
##   godot --headless --path godot --script res://tests/run_tests.gd -- ball

func _init() -> void:
	var only := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		only = args[0]
	var files: Array[String] = []
	for file in DirAccess.get_files_at("res://tests"):
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			if only == "" or file.contains(only):
				files.append(file)
	files.sort()
	var total_checks := 0
	var total_tests := 0
	var failures: Array[String] = []
	for file in files:
		var script: GDScript = load("res://tests/" + file)
		if script == null:
			failures.append("%s: could not be loaded" % file)
			continue
		for method in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.current_test = "%s.%s" % [file.get_basename(), method_name]
			var started := Time.get_ticks_msec()
			test.call(method_name)
			# A script error ends a test early without failing a check.
			if test.checks == 0:
				test.failures.append("%s: made no checks" % test.current_test)
			total_tests += 1
			total_checks += test.checks
			failures.append_array(test.failures)
			var status := "ok  " if test.failures.is_empty() else "FAIL"
			print("%s %s (%d ms)" % [status, test.current_test, Time.get_ticks_msec() - started])
	print("")
	for failure in failures:
		print("FAILED  " + failure)
	print("%d tests, %d checks, %d failures" % [total_tests, total_checks, failures.size()])
	quit(1 if not failures.is_empty() or total_tests == 0 else 0)
