# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The functions the simulation works out itself so that a match is the same
## on every machine: that they are right, and that nothing in `sim/` goes
## round them.

const CLOSE := 1e-12
## Calls whose last digits depend on the machine.
const FORBIDDEN := "(?<![\\w.])(sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|exp|log|pow" \
		+ "|ease|smoothstep|lerp_angle|rotate_toward|randfn)\\(|\\*\\*" \
		+ "|\\.(rotated|angle_to|signed_angle_to|slerp|randfn|angle|angle_to_point)\\(" \
		+ "|from_angle|\\b(Basis|Quaternion|Transform3D|Transform2D)\\b"


func test_the_functions_are_right() -> void:
	var worst := {}
	for i in 4001:
		var x := (i - 2000) * 0.005
		var pairs := {
			"sine": [SameMath.sine(x), sin(x)], "cosine": [SameMath.cosine(x), cos(x)],
			"exponential": [SameMath.exponential(x) / exp(x), 1.0],
			"logarithm": [SameMath.logarithm(exp(x)), x],
			"angle": [SameMath.angle_of(sin(x) * 3.0, cos(x) * 3.0), atan2(sin(x), cos(x))]}
		if absf(cos(x)) > 0.1:
			pairs["tangent"] = [SameMath.tangent(x), tan(x)]
		for name: String in pairs:
			var off := absf(pairs[name][0] - pairs[name][1])
			worst[name] = maxf(worst.get(name, 0.0), off)
	for name: String in worst:
		check(worst[name] < CLOSE, "%s: right to twelve places (off by %s)" % [name, worst[name]])
	check(SameMath.angle_of(0.0, 0.0) == 0.0 and SameMath.angle_of(0.0, -1.0) == PI
			and SameMath.angle_of(1.0, 0.0) == PI * 0.5, "the angles of the axes")
	check(SameMath.exponential(0.0) == 1.0 and SameMath.logarithm(1.0) == 0.0,
			"nothing changes nothing")


func test_directions_turn_as_the_engine_turns_them() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var off := 0.0
	for i in 500:
		var a := Vector3(dice.randf_range(-1.0, 1.0), 0.0, dice.randf_range(-1.0, 1.0))
		var b := Vector3(dice.randf_range(-1.0, 1.0), 0.0, dice.randf_range(-1.0, 1.0))
		var angle := dice.randf_range(-3.0, 3.0)
		off = maxf(off, SameMath.turned(a, angle).distance_to(a.rotated(Vector3.UP, angle)))
		off = maxf(off, absf(SameMath.angle_between(a, b) - a.angle_to(b)))
		var most := absf(angle)
		var full := a.signed_angle_to(b, Vector3.UP)
		var towards := a.normalized().rotated(Vector3.UP, clampf(full, -most, most))
		off = maxf(off, SameMath.turned_towards(a.normalized(), b, most).distance_to(towards))
	check(off < 1e-5, "the same turns and angles but for rounding (off by %s)" % off)


func test_the_dice_follow_the_bell_curve() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var count := 20000
	var sum := 0.0
	var squares := 0.0
	var inside := 0
	var far := 0
	for i in count:
		var drawn := SameMath.bell(dice, 2.0, 0.5)
		sum += drawn
		squares += (drawn - 2.0) * (drawn - 2.0)
		inside += int(absf(drawn - 2.0) < 0.5)
		far += int(absf(drawn - 2.0) > 1.0)
	check(absf(sum / count - 2.0) < 0.015, "around the mean (%.3f)" % (sum / count))
	check(absf(sqrt(squares / count) - 0.5) < 0.01,
			"as wide as it should be (%.3f)" % sqrt(squares / count))
	check(absf(inside / float(count) - 0.683) < 0.015 and absf(far / float(count) - 0.0455) < 0.007,
			"and of that shape (%.3f within one, %.4f beyond two)" % [inside / float(count),
			far / float(count)])


func test_nothing_in_the_simulation_goes_round_them() -> void:
	var forbidden := RegEx.create_from_string(FORBIDDEN)
	var found: Array[String] = []
	var read := 0
	for file in DirAccess.get_files_at("res://sim"):
		if not file.ends_with(".gd"):
			continue
		read += 1
		var lines := FileAccess.get_file_as_string("res://sim/" + file).split("\n")
		for number in lines.size():
			var code := lines[number].get_slice("#", 0)
			if forbidden.search(code) != null:
				found.append("%s:%d %s" % [file, number + 1, code.strip_edges()])
	check(read >= 10 and found.is_empty(),
			"no call in sim/ whose last digit depends on the machine: %s" % [found])
	for bad: String in ["\tvar x := sin(1.0)", "a.rotated(Vector3.UP, 1.0)", "rng.randfn(0.0, 1.0)",
			"\treturn 2.0 ** 3.0", "Basis(a, b)"]:
		check(forbidden.search(bad) != null, "the search finds: %s" % bad.strip_edges())
	for good: String in ["SameMath.sine(1.0)", "_marks(sim, chaser)", "expect(1)", "p.position"]:
		check(forbidden.search(good) == null, "and leaves alone: %s" % good)
