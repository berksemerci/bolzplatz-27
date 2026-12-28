# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetSession
extends RefCounted
## One end of a match of two machines. Both ends run the same simulation and
## send each other nothing but what their people hold down, tick by tick: a
## tick is played only when the commands of both sides for it are there.
##
## A session goes through three stages. It greets the other side and makes
## sure both run the same game. Then the two agree on the match: the host
## proposes one (a NetOffer), both say when they are ready, and the host
## starts it. Then they play: what the people at this machine hold down now
## is sent for the tick `delay` ticks from now, so that it has arrived when
## that tick is due; every packet repeats the ticks the other side has not
## confirmed, so a packet may get lost. Every so many ticks the two compare
## a number that stands for the whole match (NetChecksum). If the numbers
## differ, the match stops and says so.
##
## Call `update` once in every sixtieth of a second, whatever the stage, and
## during the match play a tick with the commands of `step` for as long as
## `can_step` says so.
##
## The other side is not trusted. Every packet is checked for its size and
## for the sense of what it says before anything is done with it; what does
## not pass is dropped and counted in `garbage`. Nothing that arrives is run,
## loaded or written to a file. A side that says nothing of use is given up
## after LOST_FRAMES, so nothing it sends or keeps back holds the game for
## ever.

enum State { GREETING, AGREEING, PLAYING, OVER }

## How a session ended.
enum End { NONE, DONE, LEFT, LOST, NOBODY, REFUSED, VERSION, NONSENSE, DISAGREE, FAILED }

## What the packets of this game begin with, after their kind.
const MAGIC := 0x425A3237
## Counted up whenever the packets or the way they are used change.
const PROTOCOL := 2
## No packet is longer than this; a longer one is dropped unread.
const MAX_PACKET := 16384
## The fewest and the most ticks a command is sent ahead.
const MIN_DELAY := 2
const MAX_DELAY := 15
## Ticks of room on top of the time a packet takes, for packets that are
## late and for the two machines not counting their frames in step.
const MARGIN := 2
## The delay for a line nobody has measured.
const UNMEASURED_DELAY := 4
## Frames between two greetings, two offers or answers, and two pings.
const HELLO_EVERY := 15
const OFFER_EVERY := 20
const PING_EVERY := 10
## Pings that have to come back before a match starts.
const MIN_PINGS := 3
## Frames after which a side that does not answer, or sends nothing of use,
## is given up: ten seconds.
const LOST_FRAMES := 600
## The most ticks one packet carries, and how far ahead of the tick that is
## played next a tick may lie to be kept.
const MAX_RUN := 60
const WINDOW := 600
## Bytes of one person's pad state, see HumanInput.read().
const PAD_BYTES := 3
## Checksums a packet repeats.
const SENT_SUMS := 8

const _HELLO := 1
const _OFFER := 2
const _ANSWER := 3
const _START := 4
const _INPUT := 5
const _BYE := 6
const _PING := 7
const _PONG := 8

var transport: NetTransport
## True for the side that opened the port and proposes the match.
var hosting := false
## The version of the game: both sides have to have the same.
var version := ""
var state := State.GREETING
var end := End.NONE
## The match as it stands: what the host proposes, or what has arrived from
## him. Null until there is one.
var offer: NetOffer
## Whether this side and the other one have said they are ready for it.
var ready := false
var other_ready := false
## Ticks a command is sent ahead in this match.
var delay := 0
## The tick that is played next.
var tick := 0
## Whether this side and the other one hold the match. It goes on when
## neither does.
var paused := false
var other_paused := false
## Whether the match has reached its end here and at the other side.
var finished := false
var other_finished := false
## Frames in a row in which no tick could be played because the commands of
## the other side were not there.
var waiting := 0
## Figures: frames of play, frames among them without a tick, packets
## dropped because they made no sense.
var play_frames := 0
var stalled_frames := 0
var garbage := 0

var _frame := 0
var _quiet := 0
var _open_frames := 0
var _hello_sent := -HELLO_EVERY
var _told := -OFFER_EVERY
var _revision := 0
var _offer_bytes := PackedByteArray()
var _rtts: Array[int] = []
var _start_heard := false
## For each machine how many people sit at it.
var _pads: Array[int] = [0, 0]
## The pad states of this side and of the other one, by tick.
var _local := {}
var _remote := {}
var _next_local := 0
## The last tick up to which every command of the other side is here, and
## the last one the other side has confirmed to have from this one.
var _have := -1
var _acked := -1
var _other_frame := -1
var _steps := 0
var _sums := {}
var _other_sums := {}


func _init(way: NetTransport, is_host: bool, game_version := Ui.version()) -> void:
	transport = way
	hosting = is_host
	version = game_version.left(32)


## What to tell the people about the way a session ended, or "" for an end
## that needs no words.
static func text(why: End) -> String:
	match why:
		End.LEFT:
			return "The other side has left the match."
		End.LOST:
			return "The other side cannot be reached any more."
		End.NOBODY:
			return "Nobody answers at that address and port."
		End.REFUSED:
			return "Refused: the host is already playing with somebody else."
		End.VERSION:
			return "The other side runs another version of the game."
		End.NONSENSE:
			return "The other side sent something this game cannot use."
		End.DISAGREE:
			return "The two sides no longer agree on the match, so it cannot go on."
		End.FAILED:
			return "The connection could not be opened. The port may be in use."
	return ""


## Ticks to send commands ahead on a line on which a ping takes `rtt` frames
## there and back, or a negative number if nobody knows.
static func delay_for(rtt: int) -> int:
	if rtt < 0:
		return UNMEASURED_DELAY
	return clampi(ceili(rtt / 2.0) + MARGIN, MIN_DELAY, MAX_DELAY)


## Frames a ping takes there and back at the moment, or -1 before the first
## has come back.
func rtt_frames() -> int:
	if _rtts.is_empty():
		return -1
	var sorted := _rtts.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


## True as soon as the other side has answered.
func is_connected_to_other() -> bool:
	return state == State.AGREEING or state == State.PLAYING


## The host proposes this match. Whoever was ready has to say so again.
## Returns false, and changes nothing, for a match that cannot be played.
func propose(new_offer: NetOffer) -> bool:
	if not hosting or state == State.PLAYING or state == State.OVER \
			or new_offer.problem() != "":
		return false
	var bytes := new_offer.to_bytes()
	var read := NetOffer.from_bytes(bytes)
	if read == null:
		return false
	offer = read
	_offer_bytes = bytes
	_revision = _revision % 0xFFFF + 1
	ready = false
	other_ready = false
	if state == State.AGREEING:
		_send_offer()
	return true


## Says whether this side is ready to play the match as it stands.
func set_ready(is_ready: bool) -> void:
	if state != State.AGREEING or offer == null:
		return
	ready = is_ready
	if hosting:
		_send_offer()
	else:
		_send_answer()


## Holds the match, or lets it go on as far as this side is concerned.
func set_paused(is_paused: bool) -> void:
	paused = is_paused


## Says that the match has reached its end at this side.
func finish() -> void:
	finished = true


## Says goodbye and closes the way.
func leave() -> void:
	if state == State.OVER:
		return
	_bye(End.DONE if finished else End.LEFT)
	_finish(End.DONE if finished else End.LEFT)


## Call once per frame. `pads` are the pad states of the people at this
## machine, in their order; they matter during the match only.
func update(pads := PackedInt32Array()) -> void:
	if state == State.OVER:
		return
	_frame += 1
	_quiet += 1
	for packet in transport.receive():
		if state != State.OVER and not _take(packet):
			garbage += 1
	if state == State.OVER:
		return
	if transport.state() == NetTransport.State.CLOSED:
		_finish(_end_of(transport.reason()))
		return
	match state:
		State.GREETING:
			_greet()
		State.AGREEING:
			_agree()
		State.PLAYING:
			_play(pads)
	transport.flush()


## True if the next tick can be played now.
func can_step() -> bool:
	return state == State.PLAYING and not finished and _steps > 0 and _is_complete(tick)


## The pad states of everybody for the tick that is played next, in the
## order of the offer, and on to the tick after it.
func step() -> PackedInt32Array:
	var states := PackedInt32Array()
	var here := 0 if hosting else 1
	var taken: Array[int] = [0, 0]
	for person in offer.machines.size():
		var machine := offer.machines[person]
		var pad := HumanInput.NEUTRAL
		if tick >= delay:
			var bytes: PackedByteArray = _local[tick] if machine == here else _remote[tick]
			var at := taken[machine] * PAD_BYTES
			pad = bytes[at] | bytes[at + 1] << 8 | (bytes[at + 2] & 0x0F) << 16
		taken[machine] += 1
		states.append(pad)
	_remote.erase(tick)
	tick += 1
	_steps -= 1
	_forget()
	return states


## Tells the session the checksum of the match after `at_tick` ticks, to be
## compared with what the other side has for the same tick.
func report(at_tick: int, sum: int) -> void:
	_sums[at_tick] = sum
	if _other_sums.has(at_tick) and _other_sums[at_tick] != sum:
		_disagree()
		return
	for known: int in _sums.keys():
		if known < at_tick - WINDOW:
			_sums.erase(known)
	for known: int in _other_sums.keys():
		if known <= at_tick:
			_other_sums.erase(known)


func _greet() -> void:
	if transport.state() == NetTransport.State.OPEN:
		_open_frames += 1
		if _frame - _hello_sent >= HELLO_EVERY:
			_send_hello()
	if not hosting and _frame > LOST_FRAMES:
		_finish(End.NOBODY)
	elif _open_frames > LOST_FRAMES:
		# Somebody is there who does not speak the language of this game.
		_finish(End.NONSENSE)


func _agree() -> void:
	if _frame % PING_EVERY == 0:
		var ping := _packet(_PING)
		ping.put_u32(_frame)
		transport.send(ping.data_array)
	if hosting:
		if offer != null and _frame - _told >= OFFER_EVERY:
			_send_offer()
		if offer != null and ready and other_ready and _rtts.size() >= MIN_PINGS:
			delay = delay_for(rtt_frames())
			_begin()
			_send_start()
	elif _frame - _told >= OFFER_EVERY:
		_send_answer()
	if _quiet > LOST_FRAMES:
		_finish(End.LOST)


func _play(pads: PackedInt32Array) -> void:
	if hosting and not _start_heard and _frame % PING_EVERY == 0:
		_send_start()
	var held := paused or other_paused or finished
	if not held:
		# What is held down now belongs to the tick `delay` ticks from the one
		# that is played next. After a frame without a tick there is nothing
		# new to say, after one with two ticks the same holds for both.
		while _next_local <= tick + delay:
			_local[_next_local] = _pack(pads)
			_next_local += 1
	_send_input()
	_steps = 0
	if not held:
		play_frames += 1
		if _is_complete(tick):
			# With more of the other side's commands in hand than the margin
			# explains, this side has fallen behind and makes up for it.
			_steps = 2 if _have - tick > MARGIN + 1 else 1
			waiting = 0
		else:
			waiting += 1
			stalled_frames += 1
	if _quiet > LOST_FRAMES or waiting > LOST_FRAMES:
		_finish(End.DONE if finished else End.LOST)


## True if the commands of both sides for a tick are here.
func _is_complete(at_tick: int) -> bool:
	return at_tick < delay or (_local.has(at_tick) and _remote.has(at_tick))


func _begin() -> void:
	state = State.PLAYING
	_pads = [offer.people_at(0), offer.people_at(1)]
	tick = 0
	_next_local = delay
	_have = delay - 1
	_acked = delay - 1
	_local.clear()
	_remote.clear()
	_sums.clear()
	_other_sums.clear()
	_quiet = 0
	waiting = 0


## The pad states of the people here as the bytes that are sent.
func _pack(pads: PackedInt32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	for person in _pads[0 if hosting else 1]:
		var pad := pads[person] if person < pads.size() else HumanInput.NEUTRAL
		bytes.append(pad & 0xFF)
		bytes.append((pad >> 8) & 0xFF)
		bytes.append((pad >> 16) & 0x0F)
	return bytes


## Drops the commands of this side that have been played and confirmed.
func _forget() -> void:
	for known: int in _local.keys():
		if known < tick and known <= _acked:
			_local.erase(known)


func _disagree() -> void:
	_bye(End.DISAGREE)
	_finish(End.DISAGREE)


func _finish(why: End) -> void:
	if state == State.OVER:
		return
	state = State.OVER
	end = why
	transport.flush()
	transport.close()


func _end_of(reason: NetTransport.Reason) -> End:
	match reason:
		NetTransport.Reason.REFUSED:
			return End.REFUSED
		NetTransport.Reason.FAILED:
			return End.FAILED
		NetTransport.Reason.NOBODY:
			return End.NOBODY
		NetTransport.Reason.LOST:
			return End.DONE if finished else End.LOST
	if finished:
		return End.DONE
	return End.NOBODY if state == State.GREETING and not hosting else End.LEFT


func _packet(kind: int) -> StreamPeerBuffer:
	var data := StreamPeerBuffer.new()
	data.put_u8(kind)
	return data


func _send_hello() -> void:
	_hello_sent = _frame
	var data := _packet(_HELLO)
	data.put_u32(MAGIC)
	data.put_u16(PROTOCOL)
	data.put_u8(1 if hosting else 0)
	var name := version.to_ascii_buffer()
	data.put_u8(name.size())
	data.put_data(name)
	transport.send(data.data_array)


func _send_offer() -> void:
	_told = _frame
	var data := _packet(_OFFER)
	data.put_u16(_revision)
	data.put_u8(1 if ready else 0)
	data.put_u16(_offer_bytes.size())
	data.put_data(_offer_bytes)
	transport.send(data.data_array)


func _send_answer() -> void:
	_told = _frame
	var data := _packet(_ANSWER)
	data.put_u16(_revision)
	data.put_u8(1 if ready else 0)
	transport.send(data.data_array)


func _send_start() -> void:
	var data := _packet(_START)
	data.put_u16(_revision)
	data.put_u8(delay)
	transport.send(data.data_array)


func _send_input() -> void:
	var data := _packet(_INPUT)
	data.put_u32(_frame)
	data.put_u8((1 if paused else 0) | (2 if finished else 0))
	data.put_32(_have)
	var first := _acked + 1
	var count := clampi(_next_local - first, 0, MAX_RUN)
	data.put_u32(first)
	data.put_u8(count)
	for at_tick in range(first, first + count):
		data.put_data(_local[at_tick])
	var ticks := _sums.keys()
	ticks.sort()
	ticks = ticks.slice(-SENT_SUMS)
	data.put_u8(ticks.size())
	for at_tick: int in ticks:
		data.put_u32(at_tick)
		data.put_64(_sums[at_tick])
	transport.send(data.data_array)


## Says why this side goes, a few times over in case a packet gets lost.
func _bye(why: End) -> void:
	var data := _packet(_BYE)
	data.put_u8(why)
	for i in 3:
		transport.send(data.data_array)


## Reads a packet. False for one that makes no sense, which changes nothing.
func _take(packet: PackedByteArray) -> bool:
	if packet.is_empty() or packet.size() > MAX_PACKET:
		return false
	var data := StreamPeerBuffer.new()
	data.data_array = packet
	var kind := data.get_u8()
	var good := false
	if kind == _HELLO:
		good = _take_hello(data)
	elif kind == _BYE:
		good = _take_bye(data)
	elif state == State.GREETING:
		# Nothing else counts before the other side has shown what it is.
		good = false
	elif kind == _OFFER:
		good = _take_offer(data)
	elif kind == _ANSWER:
		good = _take_answer(data)
	elif kind == _START:
		good = _take_start(data)
	elif kind == _INPUT:
		good = _take_input(data)
	elif kind == _PING or kind == _PONG:
		good = _take_ping(data, kind)
	if good:
		_quiet = 0
	return good


func _take_hello(data: StreamPeerBuffer) -> bool:
	if data.get_size() < 9 or data.get_u32() != MAGIC:
		return false
	var protocol := data.get_u16()
	var other_hosts := data.get_u8()
	var length := data.get_u8()
	if other_hosts > 1 or length > 32 or data.get_size() != 9 + length:
		return false
	var name := PackedByteArray()
	if length > 0:
		name = data.get_data(length)[1]
	for byte in name:
		if byte < 32 or byte > 126:
			return false
	if protocol != PROTOCOL or name.get_string_from_ascii() != version:
		_bye(End.VERSION)
		_finish(End.VERSION)
	elif (other_hosts == 1) == hosting:
		# Two hosts, or two that join: there is nobody to propose a match.
		_bye(End.NONSENSE)
		_finish(End.NONSENSE)
	elif state == State.GREETING:
		state = State.AGREEING
		_send_hello()
	elif state == State.AGREEING and _frame - _hello_sent >= HELLO_EVERY:
		# The other side is still greeting: it has not heard this one.
		_send_hello()
	return true


func _take_bye(data: StreamPeerBuffer) -> bool:
	if data.get_size() != 2:
		return false
	var why := data.get_u8()
	if why == End.VERSION or why == End.REFUSED or why == End.DISAGREE:
		_finish(why as End)
	elif why == End.NONSENSE:
		_finish(End.NONSENSE)
	else:
		_finish(End.DONE if finished else End.LEFT)
	return true


func _take_offer(data: StreamPeerBuffer) -> bool:
	if hosting or data.get_size() < 6:
		return false
	var revision := data.get_u16()
	var host_ready := data.get_u8()
	var length := data.get_u16()
	if revision == 0 or host_ready > 1 or data.get_size() != 6 + length:
		return false
	if state != State.AGREEING:
		return true
	if revision == _revision:
		other_ready = host_ready == 1
		return true
	if (revision - _revision) & 0xFFFF >= 0x8000:
		# An older offer that was overtaken on the way.
		return true
	var read: NetOffer = null
	if length > 0:
		read = NetOffer.from_bytes(data.get_data(length)[1])
	if read == null:
		_bye(End.NONSENSE)
		_finish(End.NONSENSE)
		return true
	offer = read
	_revision = revision
	ready = false
	other_ready = host_ready == 1
	_send_answer()
	return true


func _take_answer(data: StreamPeerBuffer) -> bool:
	if not hosting or data.get_size() != 4:
		return false
	var revision := data.get_u16()
	var is_ready := data.get_u8()
	if is_ready > 1:
		return false
	if state == State.AGREEING and revision == _revision:
		other_ready = is_ready == 1
	return true


func _take_start(data: StreamPeerBuffer) -> bool:
	if hosting or data.get_size() != 4:
		return false
	var revision := data.get_u16()
	var wanted := data.get_u8()
	if wanted < MIN_DELAY or wanted > MAX_DELAY:
		return false
	if state == State.AGREEING and offer != null and revision == _revision:
		delay = wanted
		_begin()
	return true


func _take_ping(data: StreamPeerBuffer, kind: int) -> bool:
	if data.get_size() != 5:
		return false
	var stamp := data.get_u32()
	if kind == _PING:
		var pong := _packet(_PONG)
		pong.put_u32(stamp)
		transport.send(pong.data_array)
	elif stamp <= _frame and _frame - stamp < LOST_FRAMES:
		_rtts.append(_frame - stamp)
		if _rtts.size() > 9:
			_rtts.pop_front()
	return true


func _take_input(data: StreamPeerBuffer) -> bool:
	if state != State.PLAYING or data.get_size() < 16:
		return false
	var frame := data.get_u32()
	var flags := data.get_u8()
	var confirmed := data.get_32()
	var first := data.get_u32()
	var count := data.get_u8()
	var run := _pads[1 if hosting else 0] * PAD_BYTES
	if flags > 3 or count > MAX_RUN or data.get_size() < 16 + count * run:
		return false
	var runs := PackedByteArray()
	if count > 0:
		runs = data.get_data(count * run)[1]
	var sums := data.get_u8()
	if sums > SENT_SUMS or data.get_size() != 16 + count * run + sums * 12:
		return false
	for i in count:
		var at_tick := first + i
		if at_tick >= delay and at_tick > _have and at_tick <= tick + WINDOW \
				and not _remote.has(at_tick):
			_remote[at_tick] = runs.slice(i * run, (i + 1) * run)
	while _remote.has(_have + 1):
		_have += 1
	for i in sums:
		var at_tick := data.get_u32()
		var sum := data.get_64()
		if _sums.has(at_tick):
			if _sums[at_tick] != sum:
				_disagree()
				return true
		elif at_tick >= tick and at_tick <= tick + WINDOW and _other_sums.size() < 64:
			_other_sums[at_tick] = sum
	if frame > _other_frame:
		_other_frame = frame
		other_paused = flags & 1 != 0
		other_finished = flags & 2 != 0
	_acked = clampi(confirmed, _acked, _next_local - 1)
	_forget()
	_start_heard = true
	return true
