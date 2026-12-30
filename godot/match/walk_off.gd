# SPDX-License-Identifier: GPL-2.0-or-later
class_name WalkOff
extends RefCounted
## The way off the pitch of a player who has been sent off. In the simulation
## he is behind the far fence at once; what is seen is a `walker`, who takes
## it in, leaves by the gate in the corner and walks round to that place.

## Seconds he stands there before he goes.
const DISBELIEF := 2.0
## Metres per second on the pitch, where the others wait for him to be gone,
## and outside.
const HURRIED := 3.8
const WALK := 2.8
const GAINS := 4.0
const BEHIND_FENCE := 0.45
## The gate opens when he is this near.
const GATE_DISTANCE := 5.0

var walker := PlayerSim.new()

var _way := PackedVector3Array()
var _gone := 0.0
var _whole := 0.0
var _speed := 0.0
var _waits := DISBELIEF
var _half_width := 10.0
var _uses_gate := true
var _believes := false


## `down` is how long he will still be on the ground.
func _init(p: PlayerSim, from: Vector3, heading: Vector3, pitch: Pitch, down := 0.0) -> void:
	walker.id = p.id
	walker.team = p.team
	walker.role = p.role
	walker.position = from
	walker.heading = heading
	walker.down_time = down
	_half_width = pitch.half_width
	_uses_gate = pitch.fenced
	var line := PackedVector3Array([from])
	if _uses_gate:
		var inside := -(pitch.half_width + 1.4)
		line.append(Vector3(lerpf(from.x, MatchEntrance.GATE.x, 0.35), 0.0, inside))
		line.append(Vector3(MatchEntrance.GATE.x + 0.4, 0.0, inside))
		line.append(MatchEntrance.GATE)
		# Close by the fence, where nothing stands.
		var outside := -(pitch.half_width + pitch.run_off + BEHIND_FENCE)
		line.append(Vector3(MatchEntrance.GATE.x + 0.4, 0.0, outside))
		line.append(Vector3(p.position.x - 1.0, 0.0, outside))
	line.append(p.position)
	_way = MatchEntrance.rounded(line)
	for i in range(1, _way.size()):
		_whole += _way[i].distance_to(_way[i - 1])


func is_done() -> bool:
	return _gone >= _whole


## How far the gate is open for him, from 0 to 1.
func gate_open() -> float:
	if not _uses_gate:
		return 0.0
	return smoothstep(GATE_DISTANCE, GATE_DISTANCE - 2.0,
			walker.position.distance_to(MatchEntrance.GATE))


## True once, when he is on his feet and understands what has happened.
func understands() -> bool:
	if _believes or walker.down_time > 0.0:
		return false
	_believes = true
	return true


func step(delta: float) -> void:
	if walker.down_time > 0.0:
		walker.step(delta)
		return
	_waits -= delta
	if _waits > 0.0:
		return
	var on_pitch := walker.position.z > -_half_width
	var wanted := minf(HURRIED if on_pitch else WALK, sqrt(2.0 * GAINS * (_whole - _gone)) + 0.05)
	_speed = move_toward(_speed, wanted, GAINS * delta)
	_gone = minf(_gone + _speed * delta, _whole)
	var rest := _gone
	var along := Vector3(0.0, 0.0, 1.0)
	walker.position = _way[-1]
	for i in range(1, _way.size()):
		var piece := _way[i].distance_to(_way[i - 1])
		if rest < piece:
			walker.position = _way[i - 1].lerp(_way[i], rest / piece)
			along = (_way[i] - _way[i - 1]) / piece
			break
		rest -= piece
	walker.velocity = along * _speed if not is_done() else Vector3.ZERO
	walker.turn_towards(along, 5.0 * delta)
