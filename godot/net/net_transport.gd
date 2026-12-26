# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetTransport
extends RefCounted
## The way to the other machine: packets of bytes that may arrive late, twice,
## in another order or not at all. The session copes with all of that, so a
## way has nothing to promise but that a packet which arrives is whole.

enum State { CONNECTING, OPEN, CLOSED }

## Why a way is closed, as far as it knows.
enum Reason { NONE, NOBODY, REFUSED, LEFT, LOST, FAILED }


func state() -> State:
	return State.CLOSED


func reason() -> Reason:
	return Reason.NONE


## Sends a packet on its way. Nothing says whether it arrives.
func send(_packet: PackedByteArray) -> void:
	pass


## The packets that have arrived since this was asked the last time. The
## session asks once in every frame.
func receive() -> Array[PackedByteArray]:
	return []


## Sends what has been handed over now, for a way that would wait otherwise.
func flush() -> void:
	pass


func close() -> void:
	pass
