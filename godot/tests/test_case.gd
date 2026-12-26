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


## A UDP port that can be opened on this machine. A port picked blindly can be
## in use, or be one of those Windows keeps to itself, so it is tried first.
func free_port() -> int:
	for attempt in 100:
		var port := 49152 + randi() % 16000
		var probe := PacketPeerUDP.new()
		var opened := probe.bind(port, "127.0.0.1") == OK
		probe.close()
		if opened:
			return port
	return 0
