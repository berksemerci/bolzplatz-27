# SPDX-License-Identifier: GPL-2.0-or-later
class_name EnetTransport
extends NetTransport
## The way over the network: UDP by way of the ENet that comes with the
## engine, straight from one machine to the other. One side opens a port and
## waits, the other one joins by address and port. There is no server in
## between and nothing is sent to anybody else.
##
## ENet is reached by name and not by its type: where the engine is built
## without it, as for the Web, a script that names its classes would not
## load, and the menu that leads here with it.

## The port a host opens if nobody says another one.
const DEFAULT_PORT := 27270

## The kinds of event ENetConnection.service() reports.
const _ERROR := -1
const _NOTHING := 0
const _CONNECTED := 1
const _DISCONNECTED := 2
const _RECEIVED := 3
## What a side says when it disconnects the other.
const _REFUSED := 1
const _GOODBYE := 2

## The ENetConnection, or null.
var _host: Object
## The ENetPacketPeer of the other machine, or null as long as a host waits.
var _peer: Object
var _state := State.CLOSED
var _reason := Reason.NONE
var _was_open := false
var _inbox: Array[PackedByteArray] = []


## True if this build of the game can reach another machine at all.
static func available() -> bool:
	return not OS.has_feature("web") and ClassDB.class_exists(&"ENetConnection") \
			and ClassDB.can_instantiate(&"ENetConnection")


## Opens `port` and waits for the other machine. `bind_address` is "*" for
## every address of this machine, or one of them. If the port cannot be
## opened the way comes back closed, with Reason.FAILED.
static func host(port: int, bind_address := "*") -> EnetTransport:
	var way := EnetTransport.new()
	if available():
		way._host = ClassDB.instantiate(&"ENetConnection")
		# Room for more than one, so that a second comer can be told no.
		if way._host.call(&"create_host_bound", bind_address, port, 4, 1) == OK:
			way._state = State.CONNECTING
			return way
	way._shut(Reason.FAILED)
	return way


## Sets out for the machine that waits at this address and port.
static func join(address: String, port: int) -> EnetTransport:
	var way := EnetTransport.new()
	if available():
		way._host = ClassDB.instantiate(&"ENetConnection")
		if way._host.call(&"create_host", 1, 1) == OK:
			way._peer = way._host.call(&"connect_to_host", address, port, 1)
			if way._peer != null:
				way._state = State.CONNECTING
				return way
	way._shut(Reason.FAILED)
	return way


func state() -> State:
	return _state


func reason() -> Reason:
	return _reason


func send(packet: PackedByteArray) -> void:
	if _state == State.OPEN:
		_peer.call(&"send", 0, packet, 0)


func receive() -> Array[PackedByteArray]:
	while _host != null:
		var event: Array = _host.call(&"service", 0)
		var kind: int = event[0]
		if kind == _ERROR:
			_shut(Reason.FAILED)
		if kind == _ERROR or kind == _NOTHING:
			break
		var peer: Object = event[1]
		if kind == _CONNECTED:
			if _peer == null or peer == _peer:
				_peer = peer
				_state = State.OPEN
				_was_open = true
			else:
				peer.call(&"peer_disconnect", _REFUSED)
		elif kind == _DISCONNECTED and peer == _peer:
			if int(event[2]) == _REFUSED:
				_shut(Reason.REFUSED)
			elif int(event[2]) == _GOODBYE:
				_shut(Reason.LEFT)
			else:
				_shut(Reason.LOST if _was_open else Reason.NOBODY)
		elif kind == _RECEIVED:
			var packet: PackedByteArray = peer.call(&"get_packet")
			if peer == _peer:
				_inbox.append(packet)
	var arrived := _inbox
	_inbox = []
	return arrived


func flush() -> void:
	if _host != null:
		_host.call(&"flush")


func close() -> void:
	if _state == State.OPEN:
		_peer.call(&"peer_disconnect", _GOODBYE)
		_host.call(&"flush")
	_shut(Reason.NONE)


func _shut(why: Reason) -> void:
	if _host != null:
		_host.call(&"destroy")
	_host = null
	_peer = null
	_state = State.CLOSED
	if _reason == Reason.NONE:
		_reason = why
