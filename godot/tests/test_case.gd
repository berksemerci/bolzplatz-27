# SPDX-License-Identifier: GPL-2.0-or-later
class_name TestCase
extends RefCounted
## Base class for the headless tests. Methods whose name starts with
## "test_" are run by tests/run_tests.gd.

var failures: Array[String] = []
var checks := 0
var current_test := ""


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append("%s: %s" % [current_test, message])


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
			"%s (got %.4f, expected %.4f +- %.4f)" % [message, actual, expected, tolerance])


func check_between(actual: float, low: float, high: float, message: String) -> void:
	check(actual >= low and actual <= high,
			"%s (got %.4f, expected %.4f to %.4f)" % [message, actual, low, high])
