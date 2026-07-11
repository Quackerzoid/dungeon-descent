extends RefCounted
class_name TestBase

var failures: Array[String] = []
var checks := 0

func assert_eq(a, b, msg := "") -> void:
	checks += 1
	if a != b:
		failures.append("%s: expected %s, got %s" % [msg, str(b), str(a)])

func assert_true(c: bool, msg := "") -> void:
	checks += 1
	if not c:
		failures.append("assert_true failed: " + msg)

# Subclasses implement methods named test_*
