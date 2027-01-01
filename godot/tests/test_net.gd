# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## A match of two machines: what is agreed before it, that both ends play the
## very match one simulation would play with the same commands, however bad
## the line is, and that nothing the other side sends or keeps back does any
## harm. Most of it runs over a way inside the program; the last tests use
## the real one, over 127.0.0.1.

const VERSION := "test"
## A guard against a test that never ends.
const MAX_FRAMES := 20000


## A person made of dice who holds a pad: he runs after the ball, more or
## less, and presses a button now and then.
class PadPuppet:
	extends RefCounted
	var dice := RandomNumberGenerator.new()
	var _buttons := 0
	var _wander := Vector2.ZERO
	var _frames_left := 0

	func _init(seed_value: int) -> void:
		dice.seed = seed_value

	func state(sim: MatchSim, input: HumanInput) -> int:
		if _frames_left <= 0:
			_frames_left = dice.randi_range(4, 30)
			var roll := dice.randf()
			_buttons = 0
			if roll < 0.25:
				_buttons = HumanInput.PASS
			elif roll < 0.4:
				_buttons = HumanInput.SHOOT
			elif roll < 0.45:
				_buttons = HumanInput.SWITCH
			if dice.randf() < 0.4:
				_buttons |= HumanInput.SPRINT
			var angle := dice.randf() * TAU
			_wander = Vector2(cos(angle), sin(angle)) * 0.5
		_frames_left -= 1
		var stick := _wander
		var id := sim.person_player(input.team, input.seat)
		if id >= 0:
			var to_ball := sim.ball.position - sim.players[id].position
			stick += Vector2(to_ball.x, to_ball.z).normalized()
		stick = stick.limit_length(1.0)
		return (roundi(stick.x * 127.0) + 128) | (roundi(stick.y * 127.0) + 128) << 8 \
				| _buttons << 16


## A way that keeps what is sent over it, to look at the packets.
class Tap:
	extends NetTransport
	var inner: NetTransport
	var sent: Array[PackedByteArray] = []

	func _init(way: NetTransport) -> void:
		inner = way

	func state() -> State:
		return inner.state()

	func reason() -> Reason:
		return inner.reason()

	func send(packet: PackedByteArray) -> void:
		sent.append(packet)
		inner.send(packet)

	func receive() -> Array[PackedByteArray]:
		return inner.receive()

	func close() -> void:
		inner.close()


## A way at whose other end somebody sends nothing but noise.
class Babble:
	extends NetTransport
	var dice := RandomNumberGenerator.new()
	var closed := false

	func _init(seed_value := 5) -> void:
		dice.seed = seed_value

	func state() -> State:
		return State.CLOSED if closed else State.OPEN

	func receive() -> Array[PackedByteArray]:
		var packets: Array[PackedByteArray] = []
		for i in 3:
			var packet := PackedByteArray()
			for j in dice.randi_range(0, 40):
				packet.append(dice.randi_range(0, 255))
			packets.append(packet)
		return packets

	func close() -> void:
		closed = true


## A match of ten seconds a half. `people` says for each person his machine
## and his team.
func _offer(people: Array = [[0, 0], [1, 1]], half_seconds := 10.0, seed_value := 5) -> NetOffer:
	var database := TeamDatabase.new()
	var offer := NetOffer.new()
	offer.teams = [database.teams[0], database.teams[1]]
	offer.seed_value = seed_value
	offer.half_seconds = half_seconds
	offer.ground = GroundDatabase.new().home_of(offer.teams[0])
	for person: Array in people:
		offer.machines.append(person[0])
		offer.sides.append(person[1])
	return offer


## Two sessions joined by a way inside the program, the host first. With
## `rough` the way is a bad line: late, out of order, twice, or not at all.
func _sessions(rough := false, lag := 0) -> Array[NetSession]:
	var ways := MemoryTransport.pair()
	var sessions: Array[NetSession] = []
	for end in 2:
		var way := LaggyTransport.new(ways[end], 77 + end)
		way.delay = lag
		if rough:
			way.jitter = 3
			way.loss = 0.2
			way.duplicates = 0.2
		sessions.append(NetSession.new(way, end == 0, VERSION))
	return sessions


## Lets two sessions greet, agree on a match and start it. Returns the
## frames that took, or -1 if they did not get there.
func _start(sessions: Array[NetSession], offer: NetOffer) -> int:
	for frame in 3000:
		for session in sessions:
			session.update()
		if sessions[0].state == NetSession.State.AGREEING and sessions[0].offer == null:
			sessions[0].propose(offer)
		for session in sessions:
			if session.state == NetSession.State.AGREEING and session.offer != null \
					and not session.ready:
				session.set_ready(true)
		if sessions[0].state == NetSession.State.PLAYING \
				and sessions[1].state == NetSession.State.PLAYING:
			return frame
	return -1


## The two ends of a match that has been agreed and started, each with its
## simulation, and a puppet for each person.
func _match(sessions: Array[NetSession], offer: NetOffer) -> Array[NetPlay]:
	var plays: Array[NetPlay] = []
	if _start(sessions, offer) >= 0:
		for session in sessions:
			plays.append(NetPlay.new(session, ["p1", "p2", "p3", "p4"]))
	return plays


func _puppets(plays: Array[NetPlay]) -> Array[Array]:
	var puppets: Array[Array] = [[], []]
	for end in 2:
		for person in plays[end].offer.people_at(end):
			puppets[end].append(PadPuppet.new(900 + end * 10 + person))
	return puppets


## One frame at one end: its people press what they press, and the ticks
## that can be played are played. Returns the checksum after each of them,
## and adds the pad states each was played with to `states_played`.
func _frame(play: NetPlay, puppets: Array, states_played: Array = []) -> PackedInt64Array:
	var sums := PackedInt64Array()
	var states := PackedInt32Array()
	var here := 0
	for input in play.people:
		if play.is_here(input):
			states.append((puppets[here] as PadPuppet).state(play.sim, input))
			here += 1
	play.update(states)
	while play.can_step():
		play.step()
		sums.append(NetChecksum.of(play.sim))
		states_played.append(play.last_states)
	return sums


## Plays a match at both ends until both have reached full time or a session
## is over. Returns for each end the checksum after every tick, and as a
## third entry the pad states the host played every tick with.
func _play(plays: Array[NetPlay], each_frame := Callable()) -> Array:
	var puppets := _puppets(plays)
	var sums: Array = [PackedInt64Array(), PackedInt64Array(), []]
	for frame in MAX_FRAMES:
		for end in 2:
			sums[end].append_array(_frame(plays[end], puppets[end], sums[2] if end == 0 else []))
		if each_frame.is_valid():
			each_frame.call(frame)
		var over := plays[0].session.state == NetSession.State.OVER \
				and plays[1].session.state == NetSession.State.OVER
		if over or (plays[0].session.finished and plays[1].session.finished):
			break
	return sums


func _key_event(physical_keycode: Key, pressed := true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.pressed = pressed
	return event


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_a_pad_state_steers_as_the_keys_do() -> void:
	ControlScheme.new().apply()
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.seed_value = 4
	setup.controls = ["p1", ""]
	var by_keys := setup.create_sim()
	var by_state := setup.create_sim()
	var keys := HumanInput.new("p1", 0)
	var pad := HumanInput.new("p1", 0)
	check(pad.read() == HumanInput.NEUTRAL, "nothing held down is the neutral state")
	var held: Array[Key] = [KEY_D, KEY_W, KEY_L, KEY_J]
	var same := true
	for step in 2 * held.size():
		_send(_key_event(held[step % held.size()], step < held.size()))
		for tick in 12:
			keys.apply(by_keys)
			pad.apply_state(by_state, pad.read())
			var a := by_keys.players[by_keys.human_player[0]].command
			var b := by_state.players[by_state.human_player[0]].command
			same = same and a.move.is_equal_approx(b.move) and a.sprint == b.sprint \
					and a.action == b.action and is_equal_approx(a.power, b.power)
			by_keys.tick()
			by_state.tick()
	check(same, "the state read from the keys gives the command the keys give")
	check(by_keys.passes[0] + by_keys.shots[0] > 0 and by_keys.passes == by_state.passes,
			"a kick charged and let go is the same kick: %s" % [by_keys.passes])
	var odd := HumanInput.new("", 0)
	for state: int in [0, -1, 0x7FFFFFFF, 255 | 255 << 8 | 255 << 16, 1 << 40]:
		odd.apply_state(by_state, state)
		var move := by_state.players[by_state.human_player[0]].command.move
		check(move.length() <= 1.0001, "any number at all steers within bounds (%d)" % state)


func test_an_offer_survives_the_way_as_text() -> void:
	var offer := _offer([[0, 0], [0, 0], [1, 1]], 45.0, 123456)
	offer.needs_winner = true
	offer.levels = [4, 0]
	offer.teams[1].unlimited = true
	offer.ground = offer.ground.copy("own", "Behind the quarry")
	offer.ground.wear = 0.25
	check(offer.problem() == "", "an offer of two teams and three people can be played")
	var bytes := offer.to_bytes()
	check(bytes.size() < NetOffer.MAX_BYTES and bytes.size() < NetSession.MAX_PACKET - 100,
			"its text fits a packet with room to spare (%d bytes)" % bytes.size())
	var read := NetOffer.from_bytes(bytes)
	check(read != null and read.problem() == "", "the text is an offer again")
	check(read.seed_value == 123456 and read.half_seconds == 45.0 and read.needs_winner
			and read.levels == [4, 0], "with its seed, its length and its rules")
	check(read.machines == offer.machines and read.sides == offer.sides
			and read.people_at(0) == 2 and read.people_at(1) == 1, "and its people")
	var same := read.teams[0].players.size() == MatchSim.TEAM_SIZE
	for team in 2:
		var sent := offer.teams[team].to_dict()
		sent["players"] = (sent["players"] as Array).slice(0, MatchSim.TEAM_SIZE)
		same = same and read.teams[team].to_dict() == sent
	check(same, "and of its teams the six who play, to the letter")
	check(read.ground.to_dict() == offer.ground.to_dict()
			and read.make_setup(1, ["p1"]).ground == read.ground,
			"both play at the ground of the offer, also at one the other side does not have")
	check(read.to_bytes() == bytes, "read and written again it is the same text")
	var host := read.make_setup(0, ["p1", "p2"])
	var other := read.make_setup(1, ["p1"])
	check(host.people(0) == PackedStringArray(["p1", "p2"])
			and host.people(1) == PackedStringArray(["net3"]),
			"the host plays it with his own controls and none for the other side")
	check(other.people(0) == PackedStringArray(["net1", "net2"])
			and other.people(1) == PackedStringArray(["p1"]), "and the other side likewise")
	var a := host.create_sim()
	var b := other.create_sim()
	check(NetChecksum.of(a) == NetChecksum.of(b) and a.people_count(0) == 2
			and b.people_count(1) == 1, "both make the same match of it")
	check(read.people_text(1).contains("you") and read.people_text(1).contains("the other side"),
			"who plays can be said in words: %s" % read.people_text(1))


func test_both_machines_play_in_the_formations_of_the_offer() -> void:
	for kind: Formation.Kind in Formation.Kind.values():
		var offer := _offer([[0, 0], [1, 1]], 4.0)
		offer.teams[0] = offer.teams[0].in_formation(kind)
		offer.teams[1] = offer.teams[1].in_formation(
				(kind + 1) % Formation.NAMES.size() as Formation.Kind)
		var plays := _match(_sessions(), offer)
		check(plays.size() == 2, "%s: the match starts" % Formation.NAMES[kind])
		if plays.size() < 2:
			continue
		for team in 2:
			var wanted := offer.teams[team]
			var what := "%s in %s" % [wanted.name, Formation.NAMES[wanted.formation]]
			for play in plays:
				check(play.setup.teams[team].formation == wanted.formation
						and play.sim.formations[team] == wanted.formation,
						"%s on both machines" % what)
				for slot in MatchSim.TEAM_SIZE:
					check(play.setup.teams[team].players[slot].to_dict()
							== wanted.players[slot].to_dict()
							and play.sim.players[team * MatchSim.TEAM_SIZE + slot].role
							== wanted.role_at(slot), "%s: man %d is the same one" % [what, slot])
		var sums := _play(plays)
		check(sums[0].size() > 400 and sums[0] == sums[1],
				"%s: tick for tick the same match (%d ticks)" % [Formation.NAMES[kind],
				sums[0].size()])


## Makes an offer one that cannot be played.
func _spoil(offer: NetOffer, how: String) -> void:
	match how:
		"no people":
			offer.machines.clear()
			offer.sides.clear()
		"nobody at one machine":
			offer.machines[1] = 0
		"a third machine":
			offer.machines[1] = 2
		"a third team":
			offer.sides[1] = 2
		"five in a team":
			offer.machines = PackedInt32Array([0, 0, 0, 0, 1])
			offer.sides = PackedInt32Array([0, 0, 0, 0, 0])
		"a half of a second":
			offer.half_seconds = 1.0
		"a half of a day":
			offer.half_seconds = 86400.0
		"a half of no length":
			offer.half_seconds = NAN
		"a seed below zero":
			offer.seed_value = -1
		"a level nobody plays at":
			offer.levels = [2, 9]
		"one team":
			offer.teams.pop_back()
		"a team of four":
			offer.teams[1].players.resize(4)
		"a name of a thousand letters":
			offer.teams[0].name = "x".repeat(1000)
		"a ground without a name":
			offer.ground.name = ""


func test_an_offer_that_makes_no_sense_is_not_taken() -> void:
	var good := _offer()
	for how: String in ["no people", "nobody at one machine", "a third machine", "a third team",
			"five in a team", "a half of a second", "a half of a day", "a half of no length",
			"a seed below zero", "a level nobody plays at", "one team", "a team of four",
			"a name of a thousand letters", "a ground without a name"]:
		var offer := NetOffer.from_bytes(good.to_bytes())
		_spoil(offer, how)
		check(offer.problem() != "", "%s: is a problem" % how)
		var session := NetSession.new(MemoryTransport.pair()[0], true, VERSION)
		check(not session.propose(offer) and session.offer == null, "%s: is not proposed" % how)

	var text := good.to_bytes().get_string_from_utf8()
	var texts := {
		"nothing": "", "no text": "\u0001\u0002", "a number": "12", "a list": "[1, 2]",
		"half a text": text.left(text.length() / 2), "no teams": "{\"seed\": 1}",
		"a seed that is a text": text.replace("\"seed\":5", "\"seed\":\"5\""),
		"a seed with a fraction": text.replace("\"seed\":5", "\"seed\":5.5"),
		"a half that is a list": text.replace("\"half\":10.0", "\"half\":[10]"),
		"people who are texts": text.replace("\"machines\":[0,1]", "\"machines\":[\"a\",\"b\"]"),
		"a list where a team belongs": text.replace("\"teams\":[{", "\"teams\":[[],{"),
		"a number for a name": text.replace("\"short_name\":\"", "\"short_name\":7,\"x\":\""),
		"a rating that is a list": text.replace("\"pace\":", "\"pace\":[1],\"y\":"),
		"a player who is a number": text.replace("\"players\":[{", "\"players\":[3,{"),
		"a formation that is a number":
				text.replace("\"formation\":\"", "\"formation\":3,\"x\":\""),
		"a ground that is a number": text.replace("\"ground\":{", "\"ground\":7,\"x\":{"),
		"no limit in words": text.replace("\"unlimited\":false", "\"unlimited\":\"no\""),
		"a hundred lists in each other": "[".repeat(100) + "]".repeat(100),
	}
	for name: String in texts:
		check(NetOffer.from_bytes(texts[name].to_utf8_buffer()) == null, "%s: is no offer" % name)
	check(text.contains("\"seed\":5") and text.contains("\"half\":10.0")
			and text.contains("\"machines\":[0,1]") and text.contains("\"pace\":")
			and text.contains("\"short_name\":\"") and text.contains("\"ground\":{")
			and text.contains("\"formation\":\"")
			and text.contains("\"unlimited\":false"), "the texts above were changed where they say")
	var broken := good.to_bytes()
	broken[broken.size() / 2] = 0xFF
	check(not NetOffer.is_text(broken) and NetOffer.from_bytes(broken) == null,
			"bytes that are no text are not read as one")
	for bytes: Array in [[0xC0, 0x80], [0xE0, 0x80, 0x80], [0xED, 0xA0, 0x80], [0xF5, 0x80, 0x80,
			0x80], [0xE2, 0x82], [0x80], [0x41, 0x00]]:
		check(not NetOffer.is_text(PackedByteArray(bytes)), "%s is no text" % [bytes])
	check(NetOffer.is_text("Bär · 東京 · 🙂".to_utf8_buffer()), "letters of all kinds are")
	var long := PackedByteArray()
	long.resize(NetOffer.MAX_BYTES + 1)
	long.fill(0x20)
	check(NetOffer.from_bytes(long) == null, "a text that is too long is not read at all")


func test_two_sides_agree_on_a_match_and_start_it() -> void:
	var sessions := _sessions()
	var host := sessions[0]
	var other := sessions[1]
	check(host.state == NetSession.State.GREETING and not host.is_connected_to_other(),
			"a session starts by greeting")
	for frame in 5:
		host.update()
		other.update()
	check(host.state == NetSession.State.AGREEING and other.state == NetSession.State.AGREEING
			and host.is_connected_to_other(), "both have heard of each other")
	check(other.offer == null and not other.ready, "there is no match yet")
	other.set_ready(true)
	check(not other.ready, "and nobody is ready for none")
	check(host.propose(_offer()), "the host proposes a match")
	check(not other.propose(_offer()), "the other side cannot")
	for frame in 5:
		host.update()
		other.update()
	check(other.offer != null and other.offer.to_bytes() == host.offer.to_bytes(),
			"it arrives as it was sent")
	other.set_ready(true)
	for frame in 5:
		host.update()
		other.update()
	check(host.other_ready and not other.other_ready and host.state == NetSession.State.AGREEING,
			"one side is ready and says so; the match waits for the other")
	check(host.propose(_offer([[0, 1], [1, 0]], 30.0)), "the host changes his mind")
	for frame in 5:
		host.update()
		other.update()
	check(not other.ready and not host.other_ready and other.offer.half_seconds == 30.0
			and other.offer.sides == PackedInt32Array([1, 0]),
			"then nobody is ready any more, and the other side sees the new match")
	host.set_ready(true)
	other.set_ready(true)
	var frames := 0
	while host.state != NetSession.State.PLAYING and frames < 200:
		host.update()
		other.update()
		frames += 1
	check(host.state == NetSession.State.PLAYING and other.state == NetSession.State.PLAYING,
			"with both ready the match starts")
	check(host.delay == other.delay and host.delay >= NetSession.MIN_DELAY,
			"with a delay both know (%d ticks)" % host.delay)
	check(not host.propose(_offer()), "and cannot be changed any more")


func test_another_version_of_the_game_is_told_so() -> void:
	var ways := MemoryTransport.pair()
	var host := NetSession.new(ways[0], true, "1.0.0")
	var other := NetSession.new(ways[1], false, "1.0.1")
	for frame in 10:
		host.update()
		other.update()
	check(host.end == NetSession.End.VERSION and other.end == NetSession.End.VERSION,
			"both learn that the other runs another version")
	check(host.state == NetSession.State.OVER and other.state == NetSession.State.OVER,
			"and that is the end of it")
	check(NetSession.text(host.end).contains("another version"), "said in plain words")
	ways = MemoryTransport.pair()
	var two: Array[NetSession] = [NetSession.new(ways[0], true, VERSION),
			NetSession.new(ways[1], true, VERSION)]
	for frame in 10:
		two[0].update()
		two[1].update()
	check(two[0].end == NetSession.End.NONSENSE and two[1].end == NetSession.End.NONSENSE,
			"two hosts have nothing to say to each other")
	for why: NetSession.End in [NetSession.End.LEFT, NetSession.End.LOST, NetSession.End.NOBODY,
			NetSession.End.REFUSED, NetSession.End.VERSION, NetSession.End.NONSENSE,
			NetSession.End.DISAGREE, NetSession.End.FAILED]:
		check(NetSession.text(why).length() > 20, "there are words for end %d" % why)
	check(NetSession.text(NetSession.End.DONE) == "", "and none are needed for a match played out")


func test_nobody_there_ends_the_wait() -> void:
	var ways := MemoryTransport.pair()
	var deaf := LaggyTransport.new(ways[1])
	deaf.loss = 1.0
	var other := NetSession.new(deaf, false, VERSION)
	var frames := 0
	while other.state != NetSession.State.OVER and frames < MAX_FRAMES:
		other.update()
		frames += 1
	check(other.end == NetSession.End.NOBODY, "who joins and gets no answer gives up")
	check(frames > 300 and frames <= NetSession.LOST_FRAMES + 2,
			"after ten seconds (%d frames)" % frames)
	var host := NetSession.new(ways[0], true, VERSION)
	for frame in 2 * NetSession.LOST_FRAMES:
		host.update()
	check(host.end == NetSession.End.LEFT, "a host hears that the way was closed")


func test_a_match_over_a_bad_line_is_the_match_of_one_simulation() -> void:
	var offer := _offer()
	var plays := _match(_sessions(true, 2), offer)
	check(plays.size() == 2, "the two sides find each other on a line that loses every fifth packet")
	if plays.size() < 2:
		return
	var apart := [0]
	var sums := _play(plays, func(_frame: int) -> void:
		apart[0] = maxi(apart[0], absi(plays[0].session.tick - plays[1].session.tick)))
	var host: PackedInt64Array = sums[0]
	var other: PackedInt64Array = sums[1]
	check(plays[0].sim.phase == MatchSim.Phase.FULL_TIME
			and plays[1].sim.phase == MatchSim.Phase.FULL_TIME, "both ends reach full time")
	check(plays[0].session.end == NetSession.End.NONE and plays[1].session.end
			== NetSession.End.NONE, "without a complaint")
	check(host.size() > 1200 and host == other,
			"tick for tick both ends are in the same state (%d ticks)" % host.size())
	check(plays[0].sim.score == plays[1].sim.score
			and NetChecksum.of(plays[0].sim) == NetChecksum.of(plays[1].sim),
			"and end with the same score and the same checksum")
	check(plays[0].session.stalled_frames > 0 and apart[0] <= plays[0].session.delay + 2,
			"a tick is only played when both sides' commands are there: the ends waited "
			+ "(%d and %d frames) and were never more than %d ticks apart" % [
			plays[0].session.stalled_frames, plays[1].session.stalled_frames, apart[0]])

	# One simulation, fed the commands the host played with.
	var alone := plays[0].offer.make_setup(0, ["p1"]).create_sim()
	var people: Array[HumanInput] = [HumanInput.new("", 0, 0), HumanInput.new("", 1, 0)]
	var states: Array = sums[2]
	var same := states.size() == host.size()
	for tick in states.size():
		for person in people.size():
			people[person].apply_state(alone, states[tick][person])
		alone.tick()
		same = same and NetChecksum.of(alone) == host[tick]
	check(same, "one simulation fed the same commands plays the same match, tick for tick")
	check(alone.score == plays[0].sim.score and alone.phase == MatchSim.Phase.FULL_TIME,
			"to the same end: %d : %d" % [alone.score[0], alone.score[1]])
	var busy := 0
	for entry: PackedInt32Array in states:
		if entry[0] != HumanInput.NEUTRAL and entry[1] != HumanInput.NEUTRAL:
			busy += 1
	check(busy > states.size() / 2, "and both people were at it all the while")
	print("    %d ticks, delay %d, waited %d and %d frames, %d : %d" % [host.size(),
			plays[0].session.delay, plays[0].session.stalled_frames,
			plays[1].session.stalled_frames, alone.score[0], alone.score[1]])


func test_three_people_at_two_machines_play_one_match() -> void:
	var plays := _match(_sessions(false, 1), _offer([[0, 0], [1, 0], [0, 1]], 6.0, 9))
	check(plays.size() == 2, "the match starts")
	if plays.size() < 2:
		return
	check(plays[0].sim.people_count(0) == 2 and plays[0].sim.people_count(1) == 1
			and plays[1].sim.people_count(0) == 2, "two share a team from different machines")
	check(plays[0].is_here(plays[0].people[0]) and not plays[0].is_here(plays[0].people[1])
			and plays[1].is_here(plays[1].people[1]) and plays[0].is_here(plays[0].people[2]),
			"each machine knows who sits at it")
	check(plays[0].person_on(0, 1) == plays[0].people[1] and plays[0].person_on(1, 0)
			== plays[0].people[2] and plays[0].person_on(1, 1) == null,
			"and who sits on which seat")
	var sums := _play(plays)
	check(sums[0].size() > 700 and sums[0] == sums[1], "tick for tick the same match (%d ticks)"
			% sums[0].size())
	for frame in 20:
		for play in plays:
			play.update()
	check(plays[0].session.finished and plays[1].session.finished
			and plays[0].session.other_finished, "which both know to be over")


func test_matches_that_drift_apart_are_stopped() -> void:
	var plays := _match(_sessions(false, 1), _offer())
	if plays.size() < 2:
		check(false, "the match starts")
		return
	var stopped_at := [-1]
	var sums := _play(plays, func(frame: int) -> void:
		if frame == 200:
			# One machine works out a coordinate a hair differently.
			plays[1].sim.ball.position.x += 0.00001
		if stopped_at[0] < 0 and plays[0].session.state == NetSession.State.OVER:
			stopped_at[0] = frame)
	check(plays[0].session.end == NetSession.End.DISAGREE
			and plays[1].session.end == NetSession.End.DISAGREE,
			"both ends stop and know why (%d, %d)" % [plays[0].session.end, plays[1].session.end])
	check(stopped_at[0] > 200 and stopped_at[0] < 200 + 3 * NetPlay.CHECK_EVERY,
			"within a second of the first difference (frame %d)" % stopped_at[0])
	check(sums[0].size() < 400 and not plays[0].can_step() and not plays[1].can_step(),
			"and no tick is played after that")
	check(NetSession.text(NetSession.End.DISAGREE).contains("no longer agree"),
			"the people are told in plain words")


func test_losing_the_other_side_ends_the_match() -> void:
	var sessions := _sessions(false, 1)
	var plays := _match(sessions, _offer())
	if plays.size() < 2:
		check(false, "the match starts")
		return
	var ticks_then := [0]
	_play(plays, func(frame: int) -> void:
		if frame == 150:
			# The cable is pulled: nothing gets through any more.
			(sessions[0].transport as LaggyTransport).cut = true
			(sessions[1].transport as LaggyTransport).cut = true
			ticks_then[0] = plays[0].session.tick)
	check(plays[0].session.end == NetSession.End.LOST and plays[1].session.end
			== NetSession.End.LOST, "both ends give the other one up")
	check(plays[0].session.tick - ticks_then[0] <= plays[0].session.delay + 1,
			"the match stood still meanwhile (%d ticks more)" % (plays[0].session.tick
			- ticks_then[0]))
	check(NetSession.text(NetSession.End.LOST) != "", "and there are words for it")

	plays = _match(_sessions(false, 1), _offer())
	_play(plays, func(frame: int) -> void:
		if frame == 100:
			plays[1].session.leave())
	check(plays[1].session.end == NetSession.End.LEFT and plays[0].session.end
			== NetSession.End.LEFT, "a side that leaves says so, and the other one hears it")
	check(plays[0].session.play_frames < 200, "at once (%d frames)" % plays[0].session.play_frames)


func test_a_pause_holds_both_sides_until_both_go_on() -> void:
	var plays := _match(_sessions(false, 2), _offer())
	if plays.size() < 2:
		check(false, "the match starts")
		return
	var puppets := _puppets(plays)
	var run := func(frames: int) -> void:
		for frame in frames:
			for end in 2:
				_frame(plays[end], puppets[end])
	run.call(120)
	check(plays[0].session.tick > 100 and plays[1].session.tick > 100, "the match is under way")
	plays[0].session.set_paused(true)
	run.call(30)
	var held: Array[int] = [plays[0].session.tick, plays[1].session.tick]
	check(plays[1].session.other_paused and not plays[1].session.paused,
			"the other side hears of the pause")
	run.call(200)
	check(plays[0].session.tick == held[0] and plays[1].session.tick == held[1],
			"and both stand still for as long as it lasts")
	check(plays[0].session.state == NetSession.State.PLAYING
			and plays[1].session.state == NetSession.State.PLAYING, "nobody is given up for it")
	plays[1].session.set_paused(true)
	run.call(10)
	plays[0].session.set_paused(false)
	run.call(60)
	check(plays[0].session.tick == held[0] and plays[0].session.other_paused,
			"if the other side holds the match too, it waits for that side as well")
	plays[1].session.set_paused(false)
	run.call(120)
	check(plays[0].session.tick > held[0] + 100 and plays[1].session.tick > held[1] + 100,
			"when both go on, the match goes on")
	var sums := _play(plays)
	check(plays[0].session.end == NetSession.End.NONE and sums[0].size() > 500
			and plays[0].session.finished and plays[1].session.finished, "and is played to its end")
	check(plays[0].sim.tick_count == plays[1].sim.tick_count
			and NetChecksum.of(plays[0].sim) == NetChecksum.of(plays[1].sim),
			"which is the same at both ends")


## A session that has got as far as `stage` (0 greeting, 1 agreeing, 2
## playing), and the session at the other end of its way.
func _at_stage(stage: int, hosting: bool) -> Array[NetSession]:
	var pair := MemoryTransport.pair()
	var session := NetSession.new(pair[0], hosting, VERSION)
	var partner := NetSession.new(pair[1], not hosting, VERSION)
	var both: Array[NetSession] = [session, partner]
	if not hosting:
		both.reverse()
	if stage == 1:
		for frame in 5:
			both[0].update()
			both[1].update()
	elif stage == 2:
		_start(both, _offer())
	return [session, partner]


func test_garbage_does_no_harm() -> void:
	# Packets of every kind, as two sessions really send them.
	var ways := MemoryTransport.pair()
	var taps: Array[Tap] = [Tap.new(ways[0]), Tap.new(ways[1])]
	var sessions: Array[NetSession] = [NetSession.new(taps[0], true, VERSION),
			NetSession.new(taps[1], false, VERSION)]
	var plays := _match(sessions, _offer())
	var puppets := _puppets(plays)
	for frame in 90:
		for end in 2:
			_frame(plays[end], puppets[end])
	sessions[1].leave()
	var kinds := {}
	var samples: Array[PackedByteArray] = []
	for tap in taps:
		for packet in tap.sent:
			if kinds.get(packet[0], 0) < 3:
				kinds[packet[0]] = kinds.get(packet[0], 0) + 1
				samples.append(packet)
	check(kinds.size() == 8, "the two sent packets of all eight kinds (%s)" % [kinds.keys()])

	# Each of them cut short, made longer and with bytes changed, given to
	# sessions at every stage.
	var dice := RandomNumberGenerator.new()
	dice.seed = 31
	var fed := 0
	var dropped := 0
	var bounded := true
	for stage in 3:
		for hosting: bool in [true, false]:
			var both := _at_stage(stage, hosting)
			var session := both[0]
			var partner := both[1]
			for sample in samples:
				var packets: Array[PackedByteArray] = [PackedByteArray()]
				for length in sample.size():
					packets.append(sample.slice(0, length))
				for extra in [1, 2, 7, 300]:
					var longer := sample.duplicate()
					for i in extra:
						longer.append(dice.randi_range(0, 255))
					packets.append(longer)
				for i in 40:
					var changed := sample.duplicate()
					for j in dice.randi_range(1, 4):
						changed[dice.randi_range(0, changed.size() - 1)] = dice.randi_range(0, 255)
					packets.append(changed)
				var huge := sample.duplicate()
				huge.resize(NetSession.MAX_PACKET + 1)
				packets.append(huge)
				for packet in packets:
					if session.state == NetSession.State.OVER:
						# It was told to stop, in so many words: on with another.
						both = _at_stage(stage, hosting)
						session = both[0]
						partner = both[1]
					fed += 1
					if not session._take(packet):
						dropped += 1
					bounded = bounded and session._remote.size() <= NetSession.WINDOW + 1 \
							and session._other_sums.size() <= 64 and session._local.size() <= 64
			# Whatever it was told, the session still runs or has ended.
			for frame in 30:
				session.update()
				partner.update()
			bounded = bounded and session.delay <= NetSession.MAX_DELAY \
					and session.tick <= 100 and session._acked < maxi(session._next_local, 1)
	check(fed > 5000 and dropped > fed / 2, "%d packets that are not right, %d of them dropped"
			% [fed, dropped])
	check(bounded, "and nothing in a session grows or runs away because of them")

	# A side that sends nothing but noise is given up.
	for hosting: bool in [true, false]:
		var noise := Babble.new()
		var session := NetSession.new(noise, hosting, VERSION)
		var frames := 0
		while session.state != NetSession.State.OVER and frames < MAX_FRAMES:
			session.update()
			frames += 1
		check(session.state == NetSession.State.OVER and frames <= NetSession.LOST_FRAMES + 2
				and session.garbage > 1000 and noise.closed,
				"noise alone ends the wait after ten seconds (end %d, %d packets dropped)" % [
				session.end, session.garbage])
	# And in the middle of a match as well.
	var noisy := _sessions(false, 1)
	plays = _match(noisy, _offer())
	_play(plays, func(frame: int) -> void:
		if frame == 100:
			noisy[0].transport = Babble.new())
	check(plays[0].session.end == NetSession.End.LOST and plays[0].session.garbage > 1000,
			"a match whose other side turns to noise ends, and says that the side is gone "
			+ "(end %d, %d packets dropped)" % [plays[0].session.end, plays[0].session.garbage])
	check(plays[0].session.tick < 100 + NetSession.WINDOW, "it does not go on meanwhile")


func test_the_delay_follows_the_line() -> void:
	check(NetSession.delay_for(-1) == NetSession.UNMEASURED_DELAY, "a line nobody measured")
	check(NetSession.delay_for(0) == NetSession.MIN_DELAY and NetSession.delay_for(1)
			== 1 + NetSession.MARGIN, "the best line there is")
	check(NetSession.delay_for(4) == 2 + NetSession.MARGIN and NetSession.delay_for(12)
			== 6 + NetSession.MARGIN, "half the way there and back, and a margin")
	check(NetSession.delay_for(1000) == NetSession.MAX_DELAY, "and never more than the most")
	# Frames a packet takes one way: none, 33 ms, 100 ms, and 100 ms on a
	# line that lets packets wait up to 50 ms more and loses one in fifty.
	for lag: int in [0, 2, 6, -6]:
		var sessions := _sessions(false, absi(lag))
		if lag < 0:
			for session in sessions:
				(session.transport as LaggyTransport).jitter = 3
				(session.transport as LaggyTransport).loss = 0.02
		var plays := _match(sessions, _offer([[0, 0], [1, 1]], 8.0))
		if plays.size() < 2:
			check(false, "the match starts at a lag of %d frames" % lag)
			continue
		var rtt := sessions[0].rtt_frames()
		_play(plays)
		var host := plays[0].session
		var other := plays[1].session
		check(rtt >= 2 * absi(lag) and rtt <= 2 * absi(lag) + 5,
				"lag %d: a ping takes %d frames there and back" % [lag, rtt])
		check(host.delay >= absi(lag) + NetSession.MARGIN and host.delay <= absi(lag)
				+ NetSession.MARGIN + 3 and other.delay == host.delay,
				"lag %d: the commands are sent %d ticks ahead" % [lag, host.delay])
		check(host.finished and other.finished and host.end == NetSession.End.NONE,
				"lag %d: the match is played out" % lag)
		var waited := float(host.stalled_frames + other.stalled_frames) \
				/ (host.play_frames + other.play_frames)
		check(waited < (0.01 if lag >= 0 else 0.1),
				"lag %d: and hardly ever waits (%.1f %% of the frames)" % [lag, waited * 100.0])
		print("    %3d ms one way%s: ping %d frames, delay %d ticks = %d ms, waited %.2f %%" % [
				roundi(absi(lag) * 1000.0 / 60.0), " (uneven)" if lag < 0 else "", rtt, host.delay,
				roundi(host.delay * 1000.0 / 60.0), waited * 100.0])


func test_a_checksum_tells_two_matches_apart() -> void:
	var a := MatchSim.new(3)
	var b := MatchSim.new(3)
	check(NetChecksum.of(a) == NetChecksum.of(b), "the same match has the same number")
	for tick in 200:
		a.tick()
		b.tick()
	check(NetChecksum.of(a) == NetChecksum.of(b), "also after a while")
	check(NetChecksum.of(a) != NetChecksum.of(MatchSim.new(3)), "which is not where it started")
	b.players[7].stamina -= 0.000001
	check(NetChecksum.of(a) != NetChecksum.of(b), "the least difference in a player shows")
	b = MatchSim.new(3)
	for tick in 200:
		b.tick()
	b.rng.randf()
	check(NetChecksum.of(a) != NetChecksum.of(b), "so does a throw of the dice")
	b = MatchSim.new(3)
	b.set_human(0, true)
	check(NetChecksum.of(MatchSim.new(3)) != NetChecksum.of(b), "and somebody sitting down")


## Lets sessions that talk over the real network run until `done` says so.
## ENet goes by the clock, so the frames here take a moment each.
func _run_real(sessions: Array[NetSession], done: Callable, frames := 3000) -> bool:
	for frame in frames:
		for session in sessions:
			session.update()
		if done.call():
			return true
		OS.delay_msec(1)
	return false


## A question for `_run_real`: are all these sessions at this stage?
func _all_are(sessions: Array[NetSession], stage: NetSession.State) -> Callable:
	return func() -> bool:
		for session in sessions:
			if session.state != stage:
				return false
		return true


func test_a_port_in_use_is_passed_over() -> void:
	# Another start each time: the tests may run twice at once on a machine.
	var start := randi()
	seed(start)
	var port := free_port()
	var taken := PacketPeerUDP.new()
	check(port > 0 and taken.bind(port, "127.0.0.1") == OK, "a port that is free opens")
	seed(start)
	check(free_port() != port, "and is not offered again while it is in use")
	taken.close()
	seed(start)
	check(free_port() == port, "but afterwards it is")
	randomize()


func test_a_name_that_would_spoil_the_screen_is_refused() -> void:
	for name: String in ["A\nB", "A\tB", "A\u202eB", "A\u2028B", "A\u0085B"]:
		for where in 4:
			var offer := _offer()
			if where == 0:
				offer.teams[0].name = name
			elif where == 1:
				offer.teams[1].short_name = name
			elif where == 2:
				offer.teams[1].players[2].name = name
			else:
				offer.ground = GroundData.from_dict(offer.ground.to_dict())
				offer.ground.name = name
			check(offer.problem() != "" and NetOffer.from_bytes(offer.to_bytes()) == null,
					"a sign that is no letter in a name (%d) is not taken" % where)
	var fine := _offer()
	fine.teams[0].name = "Şükrü's Größe – Ñandú 27"
	check(fine.problem() == "" and NetOffer.from_bytes(fine.to_bytes()) != null,
			"letters of any language are")


func test_a_flood_of_packets_is_cut_off() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	var port := free_port()
	var host := NetSession.new(EnetTransport.host(port, "127.0.0.1"), true, VERSION)
	var way := EnetTransport.join("127.0.0.1", port)
	var guest := NetSession.new(way, false, VERSION)
	check(_run_real([host, guest], _all_are([host, guest], NetSession.State.AGREEING)),
			"the two meet")
	var junk := PackedByteArray([7])
	var most := 0
	for frame in 2000:
		for i in 400:
			way.send(junk)
		way.flush()
		way.receive()
		var before := host.garbage
		host.update()
		most = maxi(most, host.garbage - before)
		if host.state == NetSession.State.OVER:
			break
		OS.delay_msec(1)
	check(host.state == NetSession.State.OVER and host.end == NetSession.End.LOST,
			"who floods the host is cut off")
	check(most > 0 and most <= EnetTransport.MOST_AT_ONCE,
			"and holds no frame for long (%d packets in one)" % most)
	guest.leave()


func test_two_programs_find_each_other_over_the_network() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	var port := free_port()
	var host := NetSession.new(EnetTransport.host(port, "127.0.0.1"), true, VERSION)
	var other := NetSession.new(EnetTransport.join("127.0.0.1", port), false, VERSION)
	var both: Array[NetSession] = [host, other]
	check(host.transport.state() == NetTransport.State.CONNECTING, "the host has opened its port")
	check(_run_real(both, _all_are(both, NetSession.State.AGREEING)),
			"the two greet over 127.0.0.1")
	host.propose(_offer([[0, 0], [1, 1]], 4.0))
	check(_run_real(both, func() -> bool: return other.offer != null), "the offer arrives")
	host.set_ready(true)
	other.set_ready(true)
	check(_run_real(both, _all_are(both, NetSession.State.PLAYING)), "and the match starts")
	if host.state != NetSession.State.PLAYING or other.state != NetSession.State.PLAYING:
		return
	var plays: Array[NetPlay] = [NetPlay.new(host), NetPlay.new(other)]
	var puppets := _puppets(plays)
	var sums: Array[PackedInt64Array] = [PackedInt64Array(), PackedInt64Array()]
	for frame in 4000:
		for end in 2:
			sums[end].append_array(_frame(plays[end], puppets[end]))
		if (host.finished and other.finished) or host.state == NetSession.State.OVER:
			break
		OS.delay_msec(1)
	check(host.finished and other.finished and host.end == NetSession.End.NONE,
			"a short match is played to its end over the network")
	check(sums[0].size() > 400 and sums[0] == sums[1],
			"tick for tick the same at both ends (%d ticks)" % sums[0].size())
	other.leave()
	check(_run_real([host], _all_are([host], NetSession.State.OVER)),
			"and when one goes, the other hears it")
	check(host.end == NetSession.End.DONE, "which after the match is no complaint")


func test_a_host_turns_a_second_comer_away() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	var port := free_port()
	var host := NetSession.new(EnetTransport.host(port, "127.0.0.1"), true, VERSION)
	var first := NetSession.new(EnetTransport.join("127.0.0.1", port), false, VERSION)
	check(_run_real([host, first], _all_are([host, first], NetSession.State.AGREEING)),
			"the first to come is welcome")
	var second := NetSession.new(EnetTransport.join("127.0.0.1", port), false, VERSION)
	check(_run_real([host, first, second], _all_are([second], NetSession.State.OVER)),
			"the second is not")
	check(second.end == NetSession.End.REFUSED, "and is told that he is refused (end %d)"
			% second.end)
	check(host.state == NetSession.State.AGREEING and first.state == NetSession.State.AGREEING,
			"which does not disturb the two")
	first.leave()
	check(_run_real([host], _all_are([host], NetSession.State.OVER))
			and host.end == NetSession.End.LEFT, "the host hears when the first one leaves")
	var nobody := EnetTransport.join("127.0.0.1", port)
	check(nobody.state() == NetTransport.State.CONNECTING, "who joins where nobody is waits")
	nobody.close()
	check(nobody.state() == NetTransport.State.CLOSED, "until he gives up")
