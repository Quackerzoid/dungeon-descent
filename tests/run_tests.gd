extends SceneTree

func _init() -> void:
	# Load test_base first to register the TestBase class
	require("res://tests/test_base.gd")

	var total_fail := 0
	var total_checks := 0
	var dir := DirAccess.open("res://tests")
	var files = dir.get_files()

	# Sort files to process test_base.gd first
	files.sort()

	for f in files:
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_base.gd":
			var suite = load("res://tests/" + f).new()
			for m in suite.get_method_list():
				if m.name.begins_with("test_"):
					suite.call(m.name)
			total_checks += suite.checks
			for fail in suite.failures:
				push_error("[%s] %s" % [f, fail])
				total_fail += 1
	print("Checks: %d, Failures: %d" % [total_checks, total_fail])
	quit(1 if total_fail > 0 else 0)
