# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase

const DT := 1.0 / 60.0


func test_pass_speed_agrees_with_the_ball_model() -> void:
	var pitch := Pitch.new()
	pitch.half_length = 200.0
	pitch.rebuild_colliders()
	for distance: float in [6.0, 14.0, 24.0]:
		var speed := Kicks.ground_pass_speed(distance, 5.0, pitch.surface, 0.5)
		var ball := Ball.new()
		ball.place(Vector3(-100.0, 0.0, 0.0))
		ball.velocity = Vector3(speed, 0.5 + 0.03 * speed, 0.0)
		ball.spin = Ball.rolling_spin(Vector3(speed, 0.0, 0.0)) * 0.5
		var arrival := -1.0
		for i in 1200:
			ball.step(DT, pitch)
			if ball.position.x >= -100.0 + distance:
				arrival = ball.velocity.length()
				break
		check_between(arrival, 3.5, 6.5,
				"arrival speed of a %.0f m pass kicked at %.1f m/s" % [distance, speed])


func test_longer_passes_need_more_speed() -> void:
	var surface := Surface.grass()
	var short := Kicks.ground_pass_speed(5.0, 5.0, surface, 0.5)
	var long := Kicks.ground_pass_speed(25.0, 5.0, surface, 0.5)
	check(long > short + 3.0, "25 m needs clearly more than 5 m (%.1f against %.1f)" % [long, short])


func test_shot_passes_through_its_target() -> void:
	var pitch := Pitch.new()
	var from := Vector3(0.0, Ball.RADIUS, 0.0)
	var target := Vector3(15.0, 1.5, 2.0)
	var ball := Ball.new()
	ball.position = from
	ball.velocity = Kicks.velocity_through(from, target, 24.0)
	ball.grounded = false
	var previous := ball.position
	for i in 240:
		previous = ball.position
		ball.step(DT, pitch)
		if ball.position.x >= target.x:
			break
	var t := inverse_lerp(previous.x, ball.position.x, target.x)
	var at_target := previous.lerp(ball.position, t)
	check_near(at_target.y, target.y, 0.35, "height at the target")
	check_near(at_target.z, target.z, 0.15, "sideways position at the target")


func test_distance_to_segment() -> void:
	var a := Vector3(0.0, 0.0, 0.0)
	var b := Vector3(10.0, 0.0, 0.0)
	check_near(Kicks.distance_to_segment(Vector3(5.0, 0.0, 2.0), a, b), 2.0, 1e-5, "beside it")
	check_near(Kicks.distance_to_segment(Vector3(13.0, 0.0, 4.0), a, b), 5.0, 1e-5, "past the end")
