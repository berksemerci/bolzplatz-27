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
## ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT. A proposed match does not fit into
## one datagram. Without this, ENet would send its pieces so that they have to
## arrive, and hold back everything after them until they have.
const _NOTHING_WAITS := 8

## The most events that are taken in one frame; what is left waits for the
## next one. The game itself sends one to three packets per frame.
const MOST_AT_ONCE := 200
## Whoever still sends more than that after so many frames in a row is not
## playing but flooding, and is cut off.
const MOST_CROWDED := 30

## The ENetConnection, or null.
var _host: Object
## The ENetPacketPeer of the other machine, or null as long as a host waits.
var _peer: Object
var _state := State.CLOSED
var _reason := Reason.NONE
var _was_open := false
var _inbox: Array[PackedByteArray] = []
## Frames in a row in which there was more to take than fits into one.
var _crowded := 0
## The question for the address of a host that was given by name, and the
## port to set out for once it is answered; -1 if there is no such question.
var _lookup := -1
var _port := 0


## True if this build of the game can reach another machine at all.
static func available() -> bool:
	return not OS.has_feature("web") and ClassDB.class_exists(&"ENetConnection") \
			and ClassDB.can_instantiate(&"ENetConnection")


## Opens `port` and waits for the other machine. `bind_address` is "*" for
## every address of this machine, or one of them. If the port cannot be
## opened the way comes back closed, with Reason.FAILED.
static func host(port: int, bind_address := "*") -> EnetTransport:
	var way := EnetTransport.new()
	if available() and _is_free(port, bind_address):
		var connection: Object = ClassDB.instantiate(&"ENetConnection")
		# Room for more than one, so that a second comer can be told no.
		if connection.call(&"create_host_bound", bind_address, port, 4, 1) == OK:
			way._host = connection
			way._state = State.CONNECTING
			return way
	way._shut(Reason.FAILED)
	return way


## Sets out for the machine that waits at this address and port. The
## address is a number, as in "192.168.1.20", or a name, which is looked up
## first without holding the game.
static func join(address: String, port: int) -> EnetTransport:
	var way := EnetTransport.new()
	if available():
		var connection: Object = ClassDB.instantiate(&"ENetConnection")
		if connection.call(&"create_host", 1, 1) == OK:
			way._host = connection
			way._state = State.CONNECTING
			way._port = port
			if address.is_valid_ip_address():
				way._set_out(address)
			else:
				way._lookup = IP.resolve_hostname_queue_item(address)
				if way._lookup == IP.RESOLVER_INVALID_ID:
					way._lookup = -1
					way._shut(Reason.NOBODY)
			return way
	way._shut(Reason.FAILED)
	return way


## True if the port can be opened at this address. Asked before ENet is,
## which logs an error for a port that is in use.
static func _is_free(port: int, bind_address: String) -> bool:
	var probe := PacketPeerUDP.new()
	var free := probe.bind(port, bind_address) == OK
	probe.close()
	return free


func state() -> State:
	return _state


func reason() -> Reason:
	return _reason


func send(packet: PackedByteArray) -> void:
	if _state == State.OPEN:
		_peer.call(&"send", 0, packet, _NOTHING_WAITS)


func receive() -> Array[PackedByteArray]:
	if _lookup >= 0:
		_look_up()
	var taken := 0
	while _host != null and _lookup < 0:
		if taken == MOST_AT_ONCE:
			_crowded += 1
			if _crowded > MOST_CROWDED:
				_shut(Reason.LOST)
			break
		taken += 1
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
	if taken < MOST_AT_ONCE:
		_crowded = 0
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


## Asks whether the name of the host has been looked up, and sets out for
## the address it stands for. A name nobody knows is a host nobody is at.
func _look_up() -> void:
	var status := IP.get_resolve_item_status(_lookup)
	if status == IP.RESOLVER_STATUS_WAITING:
		return
	var address := ""
	if status == IP.RESOLVER_STATUS_DONE:
		address = IP.get_resolve_item_address(_lookup)
	IP.erase_resolve_item(_lookup)
	_lookup = -1
	if address.is_valid_ip_address():
		_set_out(address)
	else:
		_shut(Reason.NOBODY)


func _set_out(address: String) -> void:
	_peer = _host.call(&"connect_to_host", address, _port, 1)
	if _peer == null:
		_shut(Reason.FAILED)


func _shut(why: Reason) -> void:
	if _lookup >= 0:
		IP.erase_resolve_item(_lookup)
		_lookup = -1
	if _host != null:
		_host.call(&"destroy")
	_host = null
	_peer = null
	_state = State.CLOSED
	if _reason == Reason.NONE:
		_reason = why
