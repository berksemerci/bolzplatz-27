# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase

const DT := 1.0 / 60.0


func test_sprint_builds_up_to_top_speed() -> void:
	var p := PlayerSim.new()
	p.command.move = Vector3(1.0, 0.0, 0.0)
	p.command.sprint = true
	var top := p.attributes.top_speed()
	var time_to_10_m := -1.0
	var fastest := 0.0
	for i in 240:
		p.step(DT)
		fastest = maxf(fastest, p.velocity.length())
		if time_to_10_m < 0.0 and p.position.x >= 10.0:
			time_to_10_m = (i + 1) * DT
	check(fastest <= top + 1e-3, "never faster than top speed (%.2f of %.2f)" % [fastest, top])
	check(fastest >= top * 0.9, "gets close to top speed (%.2f of %.2f)" % [fastest, top])
	check_between(time_to_10_m, 1.7, 2.8, "seconds for the first 10 metres")
	check_near(p.velocity.z, 0.0, 1e-4, "runs straight")


func test_stopping_takes_distance() -> void:
	var p := PlayerSim.new()
	p.command.move = Vector3(1.0, 0.0, 0.0)
	p.command.sprint = true
	for i in 240:
		p.step(DT)
	var start := p.position.x
	p.command.move = Vector3.ZERO
	p.command.sprint = false
	var ticks := 0
	while p.velocity.length() > 0.01 and ticks < 600:
		p.step(DT)
		ticks += 1
	check_between(p.position.x - start, 1.5, 5.0, "braking distance from a sprint")
	check_between(ticks * DT, 0.5, 1.3, "braking time from a sprint")


func test_turning_at_speed_is_not_instant() -> void:
	var p := PlayerSim.new()
	p.command.move = Vector3(1.0, 0.0, 0.0)
	for i in 180:
		p.step(DT)
	p.command.move = Vector3(0.0, 0.0, 1.0)
	for i in 6:
		p.step(DT)
	check(p.velocity.x > 2.0, "still carries speed in the old direction after 0.1 s")
	for i in 90:
		p.step(DT)
	check(absf(p.velocity.x) < 0.1 and p.velocity.z > 3.0, "has turned after 1.6 s")
	check(p.heading.z > 0.99, "faces the new direction")


func test_sprinting_costs_stamina_and_rest_restores_it() -> void:
	var p := PlayerSim.new()
	p.command.move = Vector3(1.0, 0.0, 0.0)
	p.command.sprint = true
	for i in 600:
		p.step(DT)
	var tired := p.stamina
	check_between(tired, 0.4, 0.8, "stamina after ten seconds of sprinting")
	p.command.move = Vector3.ZERO
	p.command.sprint = false
	for i in 600:
		p.step(DT)
	check(p.stamina > tired + 0.15, "ten seconds of standing restore stamina")


func test_exhausted_player_cannot_sprint() -> void:
	var p := PlayerSim.new()
	p.stamina = 0.0
	p.command.move = Vector3(1.0, 0.0, 0.0)
	p.command.sprint = true
	var fastest := 0.0
	for i in 600:
		p.step(DT)
		fastest = maxf(fastest, p.velocity.length())
	# While he jogs he recovers just enough for a stride or two of more.
	check(fastest <= p.speed_limit(false) * 1.1,
			"an exhausted player only jogs (%.2f of %.2f m/s)" % [fastest, p.speed_limit(false)])
