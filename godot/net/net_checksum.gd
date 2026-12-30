# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetChecksum
extends RefCounted
## A number that stands for everything a match is at one tick. Two machines
## that play the same match get the same number; if their matches have
## drifted apart, be it by the last bit of one coordinate, they do not.


## The number for the match as it stands.
static func of(sim: MatchSim) -> int:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(state_bytes(sim))
	return hashing.finish().decode_s64(0)


## What goes into the number: where the match stands, its dice, the ball,
## and of every player where he is, what he is doing and who steers him.
static func state_bytes(sim: MatchSim) -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_32(sim.tick_count)
	buffer.put_64(sim.rng.state)
	buffer.put_double(sim.clock)
	buffer.put_double(sim.phase_time)
	for value: int in [sim.phase, sim.half, sim.score[0], sim.score[1], sim.shootout_score[0],
			sim.shootout_score[1], sim.controller, sim.held_by, sim.pass_receiver,
			sim.restart_type, sim.restart_team, sim.restart_taker, int(sim.restart_ready),
			sim.last_touch_player, sim.advantage_team, sim.forfeited_by]:
		buffer.put_8(value)
	for team in 2:
		for seat in MatchSim.MAX_PEOPLE:
			buffer.put_8(sim.person_player(team, seat))
	_put(buffer, sim.ball.position)
	_put(buffer, sim.ball.velocity)
	_put(buffer, sim.ball.spin)
	for p in sim.players:
		_put(buffer, p.position)
		_put(buffer, p.velocity)
		_put(buffer, p.heading)
		buffer.put_double(p.stamina)
		buffer.put_double(p.dive_time)
		buffer.put_double(p.down_time)
		buffer.put_double(p.slide_time)
		buffer.put_double(p.pending_time)
		buffer.put_8(p.pending_action)
		buffer.put_8(p.yellow_cards)
		buffer.put_8(int(p.sent_off))
	return buffer.data_array


static func _put(buffer: StreamPeerBuffer, vector: Vector3) -> void:
	buffer.put_float(vector.x)
	buffer.put_float(vector.y)
	buffer.put_float(vector.z)
