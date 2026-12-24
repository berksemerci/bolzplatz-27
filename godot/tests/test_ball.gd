# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase

const DT := 1.0 / 60.0


func _run(ball: Ball, pitch: Pitch, seconds: float) -> void:
	for i in roundi(seconds / DT):
		ball.step(DT, pitch)


func test_drop_bounces_lower_each_time_and_comes_to_rest() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	ball.position = Vector3(0.0, 2.0 + Ball.RADIUS, 0.0)
	ball.grounded = false
	var peaks: Array[float] = []
	var previous_vy := 0.0
	for i in 600:
		ball.step(DT, pitch)
		if previous_vy > 0.0 and ball.velocity.y <= 0.0:
			peaks.append(ball.position.y - Ball.RADIUS)
		previous_vy = ball.velocity.y
	check(peaks.size() >= 3, "the ball should bounce at least three times")
	if peaks.size() >= 2:
		# Restitution 0.6 keeps 36 % of the height, a little less with drag.
		check_between(peaks[0], 0.62, 0.74, "height of the first rebound from 2 m")
		check(peaks[1] < peaks[0], "the second rebound is lower than the first")
	check_near(ball.position.y, Ball.RADIUS, 1e-4, "the ball ends on the ground")
	check(ball.velocity == Vector3.ZERO, "the ball ends at rest")


func test_rolling_ball_slows_down_and_stops() -> void:
	var pitch := Pitch.new()
	pitch.half_length = 200.0
	pitch.rebuild_colliders()
	var ball := Ball.new()
	ball.place(Vector3(-100.0, 0.0, 0.0))
	ball.velocity = Vector3(10.0, 0.0, 0.0)
	ball.spin = Ball.rolling_spin(ball.velocity)
	_run(ball, pitch, 40.0)
	check(ball.velocity == Vector3.ZERO, "a rolling ball stops")
	check_between(ball.position.x + 100.0, 15.0, 40.0, "roll distance from 10 m/s on grass")
	check_near(ball.position.z, 0.0, 1e-3, "a ball without side spin rolls straight")


func test_sliding_ball_starts_to_roll() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	ball.place(Vector3(-15.0, 0.0, 0.0))
	ball.velocity = Vector3(10.0, 0.0, 0.0)
	_run(ball, pitch, 1.0)
	var slip := ball.velocity.x + Ball.RADIUS * ball.spin.z
	check_near(slip, 0.0, 0.05, "after one second the ball rolls without slipping")
	# A hollow sphere keeps 60 % of its speed when it goes from sliding to rolling.
	check_between(ball.velocity.x, 4.6, 6.0, "speed after the sliding phase")


func test_air_drag_slows_a_shot() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	ball.position = Vector3(-15.0, 50.0, 0.0)
	ball.velocity = Vector3(30.0, 0.0, 0.0)
	ball.grounded = false
	_run(ball, pitch, 1.0)
	check_between(ball.velocity.x, 20.3, 21.8, "horizontal speed of a 30 m/s shot after one second")


func test_spin_bends_the_flight() -> void:
	var pitch := Pitch.new()
	var straight := Ball.new()
	var curled := Ball.new()
	var dipping := Ball.new()
	for ball: Ball in [straight, curled, dipping]:
		ball.position = Vector3(-10.0, 5.0, 0.0)
		ball.velocity = Vector3(20.0, 0.0, 0.0)
		ball.grounded = false
	curled.spin = Vector3(0.0, 30.0, 0.0)
	dipping.spin = Vector3(0.0, 0.0, -40.0)
	_run(straight, pitch, 0.5)
	_run(curled, pitch, 0.5)
	_run(dipping, pitch, 0.5)
	check_near(straight.position.z, 0.0, 1e-4, "no spin, no curve")
	check(curled.position.z < -0.3, "side spin curves the ball (z = %.3f)" % curled.position.z)
	check(dipping.position.y < straight.position.y - 0.3,
			"top spin makes the ball dip (%.3f against %.3f)"
			% [dipping.position.y, straight.position.y])


func test_post_stops_a_fast_ball() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	var post_z := pitch.goal_half_width + pitch.post_radius
	ball.position = Vector3(18.0, 1.0, post_z)
	ball.velocity = Vector3(35.0, 0.0, 0.0)
	ball.grounded = false
	_run(ball, pitch, 0.2)
	check(ball.last_hit_tag == &"post", "the ball hits the post (hit %s)" % ball.last_hit_tag)
	check(ball.velocity.x < 0.0, "the ball comes back off the post")


func test_net_keeps_the_ball_in_the_goal() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	ball.position = Vector3(15.0, 0.5, 0.5)
	ball.velocity = Vector3(30.0, 3.0, 1.0)
	ball.grounded = false
	_run(ball, pitch, 3.0)
	check(pitch.goal_side(ball.position, Ball.RADIUS) == 1,
			"the ball stays inside the goal (at %s)" % ball.position)
	check(ball.position.x < pitch.half_length + pitch.goal_depth + 0.01,
			"the ball does not go through the back net")


func test_fence_keeps_the_ball_in() -> void:
	var pitch := Pitch.new()
	var ball := Ball.new()
	ball.position = Vector3(0.0, 1.0, 0.0)
	ball.velocity = Vector3(12.0, 3.0, 38.0)
	ball.grounded = false
	var limit_x := pitch.half_length + pitch.run_off
	var limit_z := pitch.half_width + pitch.run_off
	var escaped := false
	for i in 600:
		ball.step(DT, pitch)
		if absf(ball.position.x) > limit_x or absf(ball.position.z) > limit_z:
			escaped = true
	check(not escaped, "a ball below the top of the fence never leaves the cage")


func test_energy_never_grows() -> void:
	var pitch := Pitch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	for trial in 20:
		var ball := Ball.new()
		ball.position = Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.11, 3.0),
				rng.randf_range(-9.0, 9.0))
		ball.velocity = Vector3(rng.randf_range(-30.0, 30.0), rng.randf_range(-5.0, 12.0),
				rng.randf_range(-30.0, 30.0))
		ball.spin = Vector3(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0),
				rng.randf_range(-60.0, 60.0))
		ball.grounded = false
		var lowest := ball.total_energy()
		var worst_gain := 0.0
		for i in 600:
			ball.step(DT, pitch)
			var energy := ball.total_energy()
			worst_gain = maxf(worst_gain, energy - lowest)
			lowest = minf(lowest, energy)
			if is_nan(energy):
				worst_gain = INF
				break
		check(worst_gain < 0.3, "trial %d: energy grew by %.3f J" % [trial, worst_gain])


func test_same_start_gives_same_result() -> void:
	var pitch := Pitch.new()
	var first := Ball.new()
	var second := Ball.new()
	for ball: Ball in [first, second]:
		ball.position = Vector3(3.0, 1.2, -4.0)
		ball.velocity = Vector3(17.0, 6.0, 9.0)
		ball.spin = Vector3(12.0, -25.0, 8.0)
		ball.grounded = false
	_run(first, pitch, 5.0)
	_run(second, pitch, 5.0)
	check(first.position == second.position and first.velocity == second.velocity,
			"two balls with the same start end in the same place")


func test_coarse_prediction_stays_close() -> void:
	var pitch := Pitch.new()
	var fine := Ball.new()
	var coarse := Ball.new()
	for ball: Ball in [fine, coarse]:
		ball.position = Vector3(-12.0, 0.3, 2.0)
		ball.velocity = Vector3(18.0, 7.0, -3.0)
		ball.grounded = false
	for i in 90:
		fine.step(DT, pitch)
	for i in 30:
		coarse.step(3.0 * DT, pitch, [], 0.3)
	check(fine.position.distance_to(coarse.position) < 0.5,
			"prediction with coarse steps is within half a metre after 1.5 s (off by %.3f)"
			% fine.position.distance_to(coarse.position))
