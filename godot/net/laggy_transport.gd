# SPDX-License-Identifier: GPL-2.0-or-later
class_name LaggyTransport
extends NetTransport
## A way that treats what is sent as a bad network does: it holds packets
## back, lets some overtake others, sends some twice and loses some. It lies
## over another way and is there for the tests and for trying out how a
## match feels with a slow line.
##
## Its clock is the frame: it counts how often it is asked for what has
## arrived, which the session does once in every sixtieth of a second.

## Frames every packet is held back.
var delay := 0
## Up to this many frames more, drawn for every packet, so that packets
## overtake each other.
var jitter := 0
## How likely a packet is lost, from 0 to 1.
var loss := 0.0
## How likely a packet is sent twice.
var duplicates := 0.0
## True for a line that has been cut: nothing gets through any more in
## either direction, not even the news that one end has gone.
var cut := false

var _inner: NetTransport
var _dice := RandomNumberGenerator.new()
var _frame := 0
## The packets on their way: for each the frame it is let go in, and itself.
var _held: Array[Array] = []
var _closed := false


func _init(way: NetTransport, seed_value := 1) -> void:
	_inner = way
	_dice.seed = seed_value


func state() -> State:
	if cut:
		return State.CLOSED if _closed else State.OPEN
	return _inner.state()


func reason() -> Reason:
	return _inner.reason()


func send(packet: PackedByteArray) -> void:
	if cut or _dice.randf() < loss:
		return
	_hold(packet)
	if _dice.randf() < duplicates:
		_hold(packet)


func receive() -> Array[PackedByteArray]:
	_frame += 1
	var waiting: Array[Array] = []
	for entry in _held:
		if entry[0] <= _frame:
			_inner.send(entry[1])
		else:
			waiting.append(entry)
	_held = waiting
	var arrived := _inner.receive()
	if cut:
		arrived.clear()
	return arrived


func flush() -> void:
	_inner.flush()


## What is on its way still arrives, unless the line has been cut.
func close() -> void:
	_closed = true
	if cut:
		return
	for entry in _held:
		_inner.send(entry[1])
	_held.clear()
	_inner.close()


func _hold(packet: PackedByteArray) -> void:
	var wait := delay + (_dice.randi_range(0, jitter) if jitter > 0 else 0)
	if wait <= 0:
		_inner.send(packet)
	else:
		_held.append([_frame + wait, packet])
