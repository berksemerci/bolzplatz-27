# SPDX-License-Identifier: GPL-2.0-or-later
class_name MemoryTransport
extends NetTransport
## A way between two ends in one program, for the tests: what one end sends
## is there for the other at once.

var _inbox: Array[PackedByteArray] = []
var _other: WeakRef
var _open := true


## The two ends of a way.
static func pair() -> Array[MemoryTransport]:
	var ends: Array[MemoryTransport] = [MemoryTransport.new(), MemoryTransport.new()]
	ends[0]._other = weakref(ends[1])
	ends[1]._other = weakref(ends[0])
	return ends


func state() -> State:
	var other := _other.get_ref() as MemoryTransport
	return State.OPEN if _open and other != null and other._open else State.CLOSED


func reason() -> Reason:
	return Reason.NONE if _open else Reason.LEFT


func send(packet: PackedByteArray) -> void:
	var other := _other.get_ref() as MemoryTransport
	if _open and other != null and other._open:
		other._inbox.append(packet.duplicate())


func receive() -> Array[PackedByteArray]:
	var arrived := _inbox
	_inbox = []
	return arrived


## Closes the way for both ends, as when one of them goes.
func close() -> void:
	var other := _other.get_ref() as MemoryTransport
	if other != null:
		other._open = false
	_open = false
