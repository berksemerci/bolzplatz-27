# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The sounds are made in code, and a test cannot listen. These tests check
## what can be measured: that every sound is there, how long and how loud it
## is, that the loops close, that the bank comes out the same every time and
## where the energy of the whistle lies; and that a match with sound plays
## the sounds it should and stays the match it would be without.

## How long each sound may be, in seconds: (at least, at most).
const LENGTHS: Dictionary[StringName, Vector2] = {
	SoundBank.KICK_SOFT: Vector2(0.05, 0.3), SoundBank.KICK_MEDIUM: Vector2(0.05, 0.35),
	SoundBank.KICK_HARD: Vector2(0.08, 0.4), SoundBank.BOUNCE: Vector2(0.05, 0.3),
	SoundBank.BALL_BODY: Vector2(0.05, 0.3), SoundBank.POST: Vector2(0.4, 1.2),
	SoundBank.BIN: Vector2(0.4, 1.0),
	SoundBank.TIMBER: Vector2(0.2, 0.5),
	SoundBank.FENCE: Vector2(0.4, 1.0), SoundBank.NET: Vector2(0.3, 0.8),
	SoundBank.CATCH: Vector2(0.05, 0.3), SoundBank.PARRY: Vector2(0.05, 0.3),
	SoundBank.TACKLE: Vector2(0.1, 0.4), SoundBank.SLIDE: Vector2(0.4, 0.8),
	SoundBank.FALL: Vector2(0.25, 0.6), SoundBank.WHISTLE_SHORT: Vector2(0.12, 0.35),
	SoundBank.WHISTLE_LONG: Vector2(0.5, 1.0), SoundBank.WHISTLE_DOUBLE: Vector2(0.9, 1.5),
	SoundBank.WHISTLE_TRIPLE: Vector2(1.4, 2.4), SoundBank.TRAFFIC_LOOP: Vector2(4.0, 10.0),
	SoundBank.WIND_LOOP: Vector2(4.0, 10.0), SoundBank.RAIN_LOOP: Vector2(4.0, 10.0),
	SoundBank.CROWD_LOOP: Vector2(4.0, 10.0),
	SoundBank.CROWD_CHEER: Vector2(2.0, 4.5), SoundBank.CROWD_OOH: Vector2(1.0, 2.5),
	SoundBank.CROWD_APPLAUSE: Vector2(1.5, 3.0), SoundBank.BIRD_CHIRP: Vector2(0.2, 1.2),
	SoundBank.BIRD_TRILL: Vector2(0.2, 1.2), SoundBank.BIRD_CALL: Vector2(0.2, 1.2),
	SoundBank.UI_MOVE: Vector2(0.04, 0.3), SoundBank.UI_CONFIRM: Vector2(0.1, 0.7),
	SoundBank.UI_BACK: Vector2(0.1, 0.7)}
## Building all sounds has to take well under a second on a player's machine.
## The test allows more, for a slow machine that is busy with other things.
const BUILD_MSEC_ALLOWED := 1500


# --- measuring ------------------------------------------------------------------

func _peak(buf: PackedFloat32Array) -> float:
	var peak := 0.0
	for value in buf:
		peak = maxf(peak, absf(value))
	return peak


## Average level (root mean square) of the samples from `from` up to `to`.
func _rms(buf: PackedFloat32Array, from := 0, to := -1) -> float:
	if to < 0:
		to = buf.size()
	var squares := 0.0
	for i in range(from, to):
		squares += buf[i] * buf[i]
	return sqrt(squares / maxi(1, to - from))


## Average level of the loudest stretch of `seconds` in the sound.
func _loudest_rms(buf: PackedFloat32Array, rate: int, seconds: float) -> float:
	var window := mini(buf.size(), int(seconds * rate))
	var squares := 0.0
	var most := 0.0
	for i in buf.size():
		squares += buf[i] * buf[i]
		if i >= window:
			squares -= buf[i - window] * buf[i - window]
		most = maxf(most, squares)
	return sqrt(most / window)


## The frequency between `from_hz` and `to_hz`, in steps of `step_hz`, at which
## the samples have the most energy (Goertzel's algorithm, one frequency at a
## time).
func _strongest_hz(buf: PackedFloat32Array, rate: int, from_hz: float, to_hz: float,
		step_hz: float) -> float:
	var strongest := 0.0
	var most := -1.0
	var hz := from_hz
	while hz <= to_hz:
		var k := 2.0 * cos(TAU * hz / rate)
		var s1 := 0.0
		var s2 := 0.0
		for value in buf:
			var s0 := value + k * s1 - s2
			s2 = s1
			s1 = s0
		var power := s1 * s1 + s2 * s2 - k * s1 * s2
		if power > most:
			most = power
			strongest = hz
		hz += step_hz
	return strongest


## How many times a second the loudness of `buf` swells, between 15 and 120
## times: the strongest frequency of its level, taken over each millisecond.
func _swells_per_second(buf: PackedFloat32Array, rate: int) -> float:
	var stretch := rate / 1000
	var levels := PackedFloat32Array()
	var mean := 0.0
	for i in range(0, buf.size() - stretch, stretch):
		levels.append(_rms(buf, i, i + stretch))
		mean += levels[-1]
	mean /= levels.size()
	for i in levels.size():
		levels[i] -= mean
	return _strongest_hz(levels, 1000, 15.0, 120.0, 1.0)


# --- the sounds -----------------------------------------------------------------

func test_every_sound_is_there() -> void:
	var bank := SoundBank.shared()
	check(SoundBank.SOUNDS.size() >= 25, "the bank lists its sounds")
	for sound in SoundBank.SOUNDS:
		check(SoundBank.SOUNDS.count(sound) == 1, "%s is listed once" % sound)
		check(bank.has(sound), "%s exists" % sound)
		var wav := bank.stream(sound)
		check(wav != null, "%s has a stream" % sound)
		if wav == null:
			continue
		check(wav.format == AudioStreamWAV.FORMAT_16_BITS and not wav.stereo,
				"%s is 16 bits, mono" % sound)
		check(wav.data.size() >= 200, "%s has samples" % sound)
		check(bank.samples(sound).size() * 2 == wav.data.size(), "%s can be read back" % sound)
	check(not bank.has(&"no_such_sound") and bank.stream(&"no_such_sound") == null,
			"a sound that does not exist is null")


func test_nobody_waits_for_the_sounds() -> void:
	var started := Time.get_ticks_usec()
	var bank := SoundBank.new()
	var begun := Time.get_ticks_usec() - started
	var second := SoundBank.new()
	if OS.has_feature("threads"):
		check(not bank.is_ready() and begun < 50000,
				"a bank is there before its sounds are (%d us)" % begun)
	check(bank.stream(SoundBank.UI_MOVE) != null and bank.is_ready(),
			"whoever asks for a sound gets it, and then all are there")
	check(second.samples(SoundBank.KICK_HARD) == bank.samples(SoundBank.KICK_HARD),
			"a second bank at the same time makes the same sounds")
	second = SoundBank.new()
	second = null
	check(true, "a bank that is dropped at work ends in peace")
	SoundBank.shared()
	SoundBank.close()
	check(SoundBank.shared().stream(SoundBank.NET) != null, "after an end there is a new beginning")


func test_lengths_are_sensible() -> void:
	var bank := SoundBank.shared()
	for sound in SoundBank.SOUNDS:
		check(LENGTHS.has(sound), "the test knows how long %s may be" % sound)
		if LENGTHS.has(sound):
			check_between(bank.stream(sound).get_length(), LENGTHS[sound].x, LENGTHS[sound].y,
					"length of %s in seconds" % sound)


func test_no_sound_clips_and_none_is_silent() -> void:
	var bank := SoundBank.shared()
	for sound in SoundBank.SOUNDS:
		var buf := bank.samples(sound)
		check_between(_peak(buf), 0.2, 0.95, "loudest sample of %s" % sound)
		check(_rms(buf) > 0.03, "%s is not silent (level %.4f)" % [sound, _rms(buf)])


func test_no_sound_is_ten_times_as_loud_as_another() -> void:
	var bank := SoundBank.shared()
	var quietest := INF
	var loudest := 0.0
	for sound in SoundBank.SOUNDS:
		var level := _loudest_rms(bank.samples(sound), bank.stream(sound).mix_rate, 0.1)
		quietest = minf(quietest, level)
		loudest = maxf(loudest, level)
	check(loudest < quietest * 10.0, "the loudest tenth of a second of any sound (%.3f) is less " \
			% loudest + "than ten times that of any other (%.3f)" % quietest)


func test_single_sounds_start_and_end_in_silence() -> void:
	var bank := SoundBank.shared()
	for sound in SoundBank.SOUNDS:
		if SoundBank.LOOPS.has(sound):
			continue
		var wav := bank.stream(sound)
		var buf := bank.samples(sound)
		check(wav.loop_mode == AudioStreamWAV.LOOP_DISABLED, "%s does not loop" % sound)
		check(absf(buf[0]) < 0.02, "%s starts without a click (%.4f)" % [sound, buf[0]])
		check(absf(buf[-1]) < 0.02, "%s ends without a click (%.4f)" % [sound, buf[-1]])


func test_loops_close_without_a_click() -> void:
	var bank := SoundBank.shared()
	check(SoundBank.LOOPS.size() >= 2, "there are loops")
	for sound in SoundBank.LOOPS:
		var wav := bank.stream(sound)
		var buf := bank.samples(sound)
		var count := buf.size()
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s is flagged as a loop" % sound)
		check(wav.loop_begin == 0 and wav.loop_end == count,
				"%s loops over all its samples" % sound)
		# From the last sample back to the first is a step like any other in the sound.
		var largest_step := 0.0
		var average_step := 0.0
		for i in range(1, count):
			var step := absf(buf[i] - buf[i - 1])
			largest_step = maxf(largest_step, step)
			average_step += step / (count - 1)
		var seam := absf(buf[0] - buf[count - 1])
		check(seam <= largest_step, "%s: the seam (%.4f) is no larger than the largest step " \
				% [sound, seam] + "inside (%.4f)" % largest_step)
		check(seam <= average_step * 3.0, "%s: the seam (%.4f) is like an average step (%.4f)" \
				% [sound, seam, average_step])
		# It goes on as loud as it is everywhere: no fade towards the seam.
		var edge := wav.mix_rate / 4
		var level := _rms(buf)
		check(_rms(buf, 0, edge) > level * 0.3, "%s does not fade in" % sound)
		check(_rms(buf, count - edge, count) > level * 0.3, "%s does not fade out" % sound)


func test_the_bank_is_the_same_every_time() -> void:
	var first := SoundBank.new()
	var second := SoundBank.new()
	var shared := SoundBank.shared()
	for sound in SoundBank.SOUNDS:
		check(first.stream(sound).data == second.stream(sound).data,
				"%s is the same in two banks" % sound)
		check(first.stream(sound).data == shared.stream(sound).data,
				"%s is the same in the shared bank" % sound)
	check(first.stream(SoundBank.KICK_SOFT).data != first.stream(SoundBank.KICK_HARD).data,
			"different sounds differ")


func test_the_bank_is_built_quickly() -> void:
	var fastest := INF
	for i in 2:
		var started := Time.get_ticks_msec()
		SoundBank.new()
		fastest = minf(fastest, Time.get_ticks_msec() - started)
	check(fastest < BUILD_MSEC_ALLOWED, "all sounds are built in %d ms (allowed: %d)"
			% [fastest, BUILD_MSEC_ALLOWED])


func test_the_whistle_is_shrill_and_trills() -> void:
	var bank := SoundBank.shared()
	var rate := bank.stream(SoundBank.WHISTLE_LONG).mix_rate
	var buf := bank.samples(SoundBank.WHISTLE_LONG)
	var middle := buf.slice(buf.size() / 2 - 2048, buf.size() / 2 + 2048)
	var strongest := _strongest_hz(middle, rate, 200.0, 8000.0, 25.0)
	check_between(strongest, 2000.0, 3500.0, "strongest frequency of the whistle in Hz")
	# Not a pure tone: the second-strongest tone is some hundred Hz away.
	var lowest := SoundBank.WHISTLE_TONES[0]
	var second := _strongest_hz(middle, rate, lowest + 150.0, 3500.0, 25.0)
	check(second - strongest > 100.0, "the whistle has more than one tone (%d and %d Hz)"
			% [strongest, second])
	var steady := buf.slice(rate / 10, buf.size() - rate / 10)
	check_between(_swells_per_second(steady, rate), 36.0, 50.0, "trills per second")
	for sound: StringName in [SoundBank.WHISTLE_SHORT, SoundBank.WHISTLE_DOUBLE,
			SoundBank.WHISTLE_TRIPLE]:
		var other := bank.samples(sound)
		check_between(_strongest_hz(other.slice(1000, 5096), rate, 1000.0, 5000.0, 50.0),
				2000.0, 3500.0, "strongest frequency of %s in Hz" % sound)


func test_blasts_of_the_whistles_can_be_counted() -> void:
	var bank := SoundBank.shared()
	var expected: Dictionary[StringName, int] = {SoundBank.WHISTLE_SHORT: 1,
			SoundBank.WHISTLE_LONG: 1, SoundBank.WHISTLE_DOUBLE: 2, SoundBank.WHISTLE_TRIPLE: 3}
	for sound in expected:
		var buf := bank.samples(sound)
		var rate := bank.stream(sound).mix_rate
		var stretch := rate / 50
		var blasts := 0
		var blowing := false
		for i in range(0, buf.size() - stretch, stretch):
			var loud := _rms(buf, i, i + stretch) > 0.02
			if loud and not blowing:
				blasts += 1
			blowing = loud
		check(blasts == expected[sound], "%s has %d blasts (counted %d)"
				% [sound, expected[sound], blasts])


func test_a_harder_kick_is_longer_louder_and_lower() -> void:
	var bank := SoundBank.shared()
	var rate := bank.stream(SoundBank.KICK_SOFT).mix_rate
	var soft := bank.samples(SoundBank.KICK_SOFT)
	var medium := bank.samples(SoundBank.KICK_MEDIUM)
	var hard := bank.samples(SoundBank.KICK_HARD)
	check(soft.size() < medium.size() and medium.size() < hard.size(), "a harder kick is longer")
	check(_rms(soft) < _rms(medium) and _rms(medium) < _rms(hard), "a harder kick is louder")
	var soft_hz := _strongest_hz(soft, rate, 40.0, 600.0, 5.0)
	var hard_hz := _strongest_hz(hard, rate, 40.0, 600.0, 5.0)
	check(hard_hz < soft_hz, "a harder kick is lower (%d Hz against %d Hz)" % [hard_hz, soft_hz])
	check(hard_hz < 400.0, "a kick is a thump, not a click (%d Hz)" % hard_hz)


# --- buses ----------------------------------------------------------------------

func test_the_buses_are_laid_out() -> void:
	check(AudioServer.bus_count == AudioSettings.BUSES.size(), "the layout has six buses")
	for i in AudioSettings.BUSES.size():
		var bus := AudioSettings.BUSES[i]
		check(AudioServer.get_bus_index(bus) == i, "bus %d is %s" % [i, bus])
		if i > 0 and AudioServer.get_bus_index(bus) == i:
			check(AudioServer.get_bus_send(i) == AudioSettings.MASTER, "%s goes to Master" % bus)
	check(AudioServer.get_bus_effect_count(0) >= 1
			and AudioServer.get_bus_effect(0, 0) is AudioEffectHardLimiter
			and AudioServer.is_bus_effect_enabled(0, 0), "Master has a limiter")


func test_the_volume_of_a_bus_can_be_set_and_read() -> void:
	var bus := AudioSettings.CROWD
	var index := AudioServer.get_bus_index(bus)
	check(index >= 0, "the crowd has a bus")
	if index < 0:
		return
	var before := AudioServer.get_bus_volume_db(index)
	check_near(AudioSettings.get_volume(bus), 1.0, 1e-4, "a bus starts at full volume")
	AudioSettings.set_volume(bus, 0.5)
	check_near(AudioSettings.get_volume(bus), 0.5, 1e-4, "half volume is read back")
	check_near(AudioServer.get_bus_volume_db(index), -6.02, 0.01, "half volume in decibels")
	AudioSettings.set_volume(bus, 0.0)
	check_near(AudioSettings.get_volume(bus), 0.0, 1e-6, "no volume is read back as none")
	check_near(AudioServer.get_bus_volume_db(index), AudioSettings.SILENT_DB, 1e-4,
			"no volume is a finite number of decibels")
	AudioSettings.set_volume(bus, 3.0)
	check_near(AudioSettings.get_volume(bus), 1.0, 1e-4, "more than full is full")
	check(not AudioSettings.is_muted(bus), "a bus is not muted to begin with")
	AudioSettings.set_volume(bus, 0.7)
	AudioSettings.set_muted(bus, true)
	check(AudioSettings.is_muted(bus) and AudioServer.is_bus_mute(index), "a bus can be muted")
	check_near(AudioSettings.get_volume(bus), 0.7, 1e-4, "a muted bus keeps its volume")
	AudioSettings.set_muted(bus, false)
	check(not AudioSettings.is_muted(bus), "and heard again")
	AudioSettings.set_volume(&"No such bus", 0.5)
	AudioSettings.set_muted(&"No such bus", true)
	check(AudioSettings.get_volume(&"No such bus") == 0.0
			and not AudioSettings.is_muted(&"No such bus"), "a bus that does not exist is silent")
	AudioServer.set_bus_volume_db(index, before)


# --- the match --------------------------------------------------------------------

## An audio node without birds, whose sounds come at random.
func _quiet_audio() -> MatchAudio:
	var audio := MatchAudio.new()
	audio.daytime = false
	return audio


func _total_started(audio: MatchAudio) -> int:
	var total := 0
	for sound in audio.started:
		total += audio.started[sound]
	return total


func _ball_moves(sim: MatchSim, speed: float) -> void:
	sim.ball.position = Vector3(3.0, 0.3, -2.0)
	sim.ball.velocity = Vector3(speed, 0.0, 0.0)


func test_every_event_makes_its_sound() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	sim.players[6].slide_speed = 6.0
	var free_kick := MatchSim.Restart.FREE_KICK
	var penalty := MatchSim.Restart.PENALTY
	# Each entry: the event, the speed of the ball after it, the sound it makes.
	var cases: Array[Array] = [
		[{"type": &"pass", "player": 3, "receiver": 4}, 8.0, SoundBank.KICK_SOFT],
		[{"type": &"pass", "player": 3, "receiver": -1}, 14.0, SoundBank.KICK_MEDIUM],
		[{"type": &"shot", "player": 3}, 25.0, SoundBank.KICK_HARD],
		[{"type": &"shot", "player": 3, "penalty": true}, 22.0, SoundBank.KICK_HARD],
		[{"type": &"clearance", "player": 1}, 19.0, SoundBank.KICK_HARD],
		[{"type": &"slide_tackle", "player": 6, "from": 3}, 7.0, SoundBank.KICK_SOFT],
		[{"type": &"release", "player": 0}, 19.0, SoundBank.KICK_HARD],
		[{"type": &"tackle", "player": 6, "from": 3}, 4.0, SoundBank.TACKLE],
		[{"type": &"beaten", "player": 6, "by": 3}, 4.0, SoundBank.TACKLE],
		[{"type": &"deflection", "player": 2}, 9.0, SoundBank.BALL_BODY],
		[{"type": &"block", "player": 2}, 12.0, SoundBank.BALL_BODY],
		[{"type": &"hit", "tag": &"post"}, 15.0, SoundBank.POST],
		[{"type": &"hit", "tag": &"crossbar"}, 15.0, SoundBank.POST],
		[{"type": &"hit", "tag": &"bin"}, 15.0, SoundBank.BIN],
		[{"type": &"hit", "tag": &"fence"}, 12.0, SoundBank.FENCE],
		[{"type": &"hit", "tag": &"body"}, 6.0, SoundBank.BALL_BODY],
		[{"type": &"catch", "player": 5}, 0.0, SoundBank.CATCH],
		[{"type": &"parry", "player": 5}, 10.0, SoundBank.PARRY],
		[{"type": &"keeper_beaten", "player": 5}, 20.0, &""],
		[{"type": &"slide", "player": 6}, 3.0, SoundBank.SLIDE],
		[{"type": &"knock_down", "player": 3, "by": 6}, 3.0, SoundBank.FALL],
		[{"type": &"no_foul", "player": 6, "victim": 3, "play_on": true}, 3.0, &""],
		[{"type": &"advantage", "team": 0, "player": 6}, 3.0, &""],
		[{"type": &"foul", "team": 1, "player": 6, "restart": free_kick, "called_back": false},
				0.0, SoundBank.WHISTLE_SHORT],
		[{"type": &"foul", "team": 1, "player": 6, "restart": penalty, "called_back": true},
				0.0, SoundBank.WHISTLE_LONG],
		[{"type": &"card", "player": 6, "team": 1, "red": false, "second_yellow": false},
				0.0, &""],
		[{"type": &"card", "player": 6, "team": 1, "red": true, "second_yellow": true},
				0.0, SoundBank.CROWD_OOH],
		[{"type": &"goal", "team": 0, "player": 3, "own_goal": false}, 9.0, SoundBank.CROWD_CHEER],
		[{"type": &"goal", "team": 0, "player": 7, "own_goal": true}, 9.0, SoundBank.CROWD_OOH],
		[{"type": &"out", "restart": MatchSim.Restart.KICK_IN, "team": 0}, 5.0,
				SoundBank.WHISTLE_SHORT],
		[{"type": &"restart", "restart": MatchSim.Restart.KICK_OFF, "team": 0}, 0.0, &""],
		[{"type": &"half_time"}, 0.0, SoundBank.WHISTLE_DOUBLE],
		[{"type": &"extra_time"}, 0.0, SoundBank.WHISTLE_DOUBLE],
		[{"type": &"shootout"}, 0.0, SoundBank.WHISTLE_DOUBLE],
		[{"type": &"shootout_kick", "team": 0, "player": 3, "scored": true}, 0.0,
				SoundBank.CROWD_CHEER],
		[{"type": &"shootout_kick", "team": 1, "player": 8, "scored": false}, 0.0,
				SoundBank.CROWD_OOH],
		[{"type": &"full_time"}, 0.0, SoundBank.WHISTLE_TRIPLE],
		[{"type": &"an_event_of_the_future", "player": 1}, 5.0, &""],
	]
	var handled := 0
	for case in cases:
		var event: Dictionary = case[0]
		var sound: StringName = case[2]
		_ball_moves(sim, case[1])
		var total := _total_started(audio)
		var before := audio.started_count(sound)
		audio.handle_event(event, sim)
		# Three seconds on: whatever was to start a little later has started.
		audio.update(sim, 3.0)
		if sound == &"":
			check(_total_started(audio) == total, "%s makes no sound" % event["type"])
		else:
			check(audio.started_count(sound) == before + 1,
					"%s plays %s" % [event["type"], sound])
		handled += 1
	check(handled == cases.size(), "all %d events were handled" % cases.size())
	check(audio.started_count(SoundBank.WHISTLE_LONG) == 3,
			"the whistle for a penalty and for each of the two goals")
	check(audio.started_count(SoundBank.CROWD_APPLAUSE) == 4,
			"applause at every break and at full time")
	audio.free()


func test_the_keeper_throws_quietly_and_kicks_loudly() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	_ball_moves(sim, 12.0)
	sim.pass_receiver = 2
	audio.handle_event({"type": &"release", "player": 0}, sim)
	check(audio.started_count(SoundBank.CATCH) == 1 and _total_started(audio) == 1,
			"a throw is hands on the ball")
	audio.free()


func test_a_kick_sounds_by_the_speed_of_the_ball() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	var expected: Dictionary[float, StringName] = {
		6.0: SoundBank.KICK_SOFT, 9.0: SoundBank.KICK_SOFT, 12.0: SoundBank.KICK_MEDIUM,
		16.0: SoundBank.KICK_MEDIUM, 20.0: SoundBank.KICK_HARD, 30.0: SoundBank.KICK_HARD}
	for speed in expected:
		_ball_moves(sim, speed)
		var before := audio.started_count(expected[speed])
		audio.handle_event({"type": &"pass", "player": 3, "receiver": 4}, sim)
		audio.update(sim, 0.5)
		check(audio.started_count(expected[speed]) == before + 1,
				"a kick at %d m/s is %s" % [speed, expected[speed]])
	audio.free()


func test_a_sound_does_not_start_twice_in_the_same_instant() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	_ball_moves(sim, 8.0)
	var kick := {"type": &"pass", "player": 3, "receiver": 4}
	audio.handle_event(kick, sim)
	audio.handle_event(kick, sim)
	check(audio.started_count(SoundBank.KICK_SOFT) == 1, "two kicks in one tick are one sound")
	audio.update(sim, MatchSim.DT)
	audio.handle_event(kick, sim)
	check(audio.started_count(SoundBank.KICK_SOFT) == 1, "and so is one a tick later")
	audio.update(sim, 0.2)
	audio.handle_event(kick, sim)
	check(audio.started_count(SoundBank.KICK_SOFT) == 2, "a fifth of a second later it is another")
	audio.free()


func test_only_so_many_sounds_play_at_once() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	sim.players[6].slide_speed = 6.0
	var at_once: Array[Dictionary] = [
		{"type": &"pass", "player": 3, "receiver": 4}, {"type": &"tackle", "player": 6, "from": 3},
		{"type": &"block", "player": 2}, {"type": &"hit", "tag": &"post"},
		{"type": &"hit", "tag": &"fence"}, {"type": &"catch", "player": 5},
		{"type": &"parry", "player": 5}, {"type": &"slide", "player": 6},
		{"type": &"knock_down", "player": 3, "by": 6}]
	_ball_moves(sim, 8.0)
	for event in at_once:
		audio.handle_event(event, sim)
	check(audio.playing_count() == at_once.size(), "nine different sounds play together")
	# More of them at other speeds, which are other kick sounds, and louder ones.
	for speed: float in [14.0, 26.0]:
		_ball_moves(sim, speed)
		for event in at_once:
			audio.handle_event(event, sim)
	check(audio.playing_count() == MatchAudio.PITCH_VOICES,
			"no more than %d sounds play on the pitch" % MatchAudio.PITCH_VOICES)
	check(_total_started(audio) >= MatchAudio.PITCH_VOICES, "as many were started")
	audio.update(sim, 5.0)
	check(audio.playing_count() == 0, "five seconds later all of them are over")
	audio.free()


func test_a_bounce_and_the_net_are_heard_without_an_event() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	sim.ball.position = Vector3(0.0, 3.0, 0.0)
	sim.ball.velocity = Vector3.ZERO
	audio.update(sim, MatchSim.DT)
	for i in 3 * MatchSim.TICK_RATE:
		sim.ball.step(MatchSim.DT, sim.pitch)
		audio.update(sim, MatchSim.DT)
	check(sim.ball.bounce_count >= 3, "a ball dropped from three metres bounces")
	check(audio.started_count(SoundBank.BOUNCE) == sim.ball.bounce_count,
			"every bounce is heard (%d of %d)" % [audio.started_count(SoundBank.BOUNCE),
			sim.ball.bounce_count])
	check(audio.started_count(SoundBank.NET) == 0, "and nothing else")

	sim.ball.position = Vector3(sim.pitch.half_length + 0.4, 0.8, 0.0)
	sim.ball.velocity = Vector3(12.0, 0.0, 0.0)
	audio.update(sim, MatchSim.DT)
	for i in MatchSim.TICK_RATE / 2:
		sim.ball.step(MatchSim.DT, sim.pitch)
		audio.update(sim, MatchSim.DT)
	check(sim.ball.last_hit_tag == &"net", "a ball shot into the goal hits the net")
	check(audio.started_count(SoundBank.NET) == 1, "the net swishes once")
	audio.free()


func test_a_new_match_does_not_replay_the_old_one() -> void:
	var audio := _quiet_audio()
	var old := MatchSim.new(3)
	audio.update(old, MatchSim.DT)
	var next := MatchSim.new(4)
	next.ball.bounce_count = 5
	next.ball.hit_count = 7
	next.ball.last_hit_tag = &"net"
	next.ball.velocity = Vector3(10.0, -5.0, 0.0)
	audio.update(next, MatchSim.DT)
	check(_total_started(audio) == 0, "what the ball did before makes no sound")
	audio.free()


func test_the_crowd_gets_louder_near_a_goal_and_calms_down() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	sim.phase = MatchSim.Phase.IN_PLAY
	sim.ball.position = Vector3(0.0, Ball.RADIUS, 0.0)
	for i in 120:
		audio.update(sim, MatchSim.DT)
	check_near(audio.excitement, 0.0, 1e-6, "the crowd is calm with the ball in midfield")
	var calm_db := audio._crowd.volume_db
	sim.ball.position = Vector3(sim.pitch.half_length - 2.0, Ball.RADIUS, 1.0)
	for i in 120:
		audio.update(sim, MatchSim.DT)
	check(audio.excitement > 0.4, "it is worked up with the ball in front of goal (%.2f)"
			% audio.excitement)
	check(audio._crowd.volume_db > calm_db + 3.0, "and louder (%.1f dB against %.1f dB)"
			% [audio._crowd.volume_db, calm_db])
	sim.ball.position = Vector3(0.0, Ball.RADIUS, 0.0)
	for i in 60:
		audio.update(sim, MatchSim.DT)
	check(audio.excitement > 0.05, "it calms down slowly")
	for i in 240:
		audio.update(sim, MatchSim.DT)
	check_near(audio.excitement, 0.0, 1e-6, "and is calm again after five seconds")
	check_near(audio._crowd.volume_db, calm_db, 1e-4, "and as quiet as before")
	audio.handle_event({"type": &"goal", "team": 0, "player": 3, "own_goal": false}, sim)
	check_near(audio.excitement, 1.0, 1e-6, "a goal is as worked up as it gets")
	audio.free()


func test_a_near_miss_and_a_great_save_get_a_reaction() -> void:
	var sim := MatchSim.new(3)
	var audio := _quiet_audio()
	var goal_kick := {"type": &"out", "restart": MatchSim.Restart.GOAL_KICK, "team": 1}
	# A ball that rolls out next to the goal without a shot: nothing.
	sim.ball.position = Vector3(sim.pitch.half_length + 0.2, 0.5, sim.pitch.goal_half_width + 0.5)
	audio.handle_event(goal_kick, sim)
	audio.update(sim, 3.0)
	check(audio.started_count(SoundBank.CROWD_OOH) == 0, "no shot, no reaction")
	# A shot just past the post.
	_ball_moves(sim, 24.0)
	audio.handle_event({"type": &"shot", "player": 3}, sim)
	audio.update(sim, 0.5)
	sim.ball.position = Vector3(sim.pitch.half_length + 0.2, 0.5, sim.pitch.goal_half_width + 0.5)
	audio.handle_event(goal_kick, sim)
	audio.update(sim, 3.0)
	check(audio.started_count(SoundBank.CROWD_OOH) == 1, "a shot just past the post: ooh")
	# A shot far wide.
	_ball_moves(sim, 24.0)
	audio.handle_event({"type": &"shot", "player": 3}, sim)
	audio.update(sim, 0.5)
	sim.ball.position = Vector3(sim.pitch.half_length + 0.2, 0.5, sim.pitch.half_width - 1.0)
	audio.handle_event(goal_kick, sim)
	audio.update(sim, 3.0)
	check(audio.started_count(SoundBank.CROWD_OOH) == 1, "a shot far wide: nothing")
	# A hard shot that the goalkeeper parries, and one that he holds.
	_ball_moves(sim, 24.0)
	audio.handle_event({"type": &"shot", "player": 3}, sim)
	audio.update(sim, 0.3)
	audio.handle_event({"type": &"parry", "player": 5}, sim)
	audio.update(sim, 3.0)
	check(audio.started_count(SoundBank.CROWD_OOH) == 2, "a hard shot parried: ooh")
	_ball_moves(sim, 24.0)
	audio.handle_event({"type": &"shot", "player": 3}, sim)
	audio.update(sim, 0.3)
	sim.ball.velocity = Vector3.ZERO
	audio.handle_event({"type": &"catch", "player": 5}, sim)
	audio.update(sim, 3.0)
	check(audio.started_count(SoundBank.CROWD_APPLAUSE) == 1, "a hard shot held: applause")
	audio.free()


func test_the_referee_whistles_for_the_kick_off() -> void:
	var sim := MatchSim.new(1)
	var audio := _quiet_audio()
	var whistled_at := -1
	var kicked_at := -1
	for i in 8 * MatchSim.TICK_RATE:
		sim.tick()
		for event in sim.events:
			audio.handle_event(event, sim)
		audio.update(sim, MatchSim.DT)
		if whistled_at < 0 and audio.started_count(SoundBank.WHISTLE_SHORT) > 0:
			whistled_at = i
		if kicked_at < 0 and sim.phase == MatchSim.Phase.IN_PLAY:
			kicked_at = i
	check(whistled_at >= 0, "the referee whistles")
	check(kicked_at > whistled_at, "and then the ball is kicked (tick %d after tick %d)"
			% [kicked_at, whistled_at])
	audio.free()


func test_a_match_with_sound_is_the_same_match() -> void:
	var sim := MatchSim.new(7)
	var silent := MatchSim.new(7)
	sim.half_seconds = 20.0
	silent.half_seconds = 20.0
	var audio := MatchAudio.new()
	var most := 0
	var ticks := 0
	while sim.phase != MatchSim.Phase.FULL_TIME and ticks < 20000:
		ticks += 1
		sim.tick()
		silent.tick()
		for event in sim.events:
			audio.handle_event(event, sim)
		audio.update(sim, MatchSim.DT)
		most = maxi(most, audio.playing_count())
	check(sim.phase == MatchSim.Phase.FULL_TIME, "the match is played to its end")
	check(silent.phase == MatchSim.Phase.FULL_TIME and silent.tick_count == sim.tick_count
			and silent.score == sim.score and silent.rng.state == sim.rng.state
			and silent.ball.position == sim.ball.position, "sound does not change the match")
	var kicks := audio.started_count(SoundBank.KICK_SOFT) \
			+ audio.started_count(SoundBank.KICK_MEDIUM) + audio.started_count(SoundBank.KICK_HARD)
	check(kicks >= 20, "the ball is heard being kicked (%d times)" % kicks)
	check(audio.started_count(SoundBank.WHISTLE_SHORT) >= 2, "a whistle before each kick-off")
	check(audio.started_count(SoundBank.WHISTLE_DOUBLE) == 1, "two blasts at half-time")
	check(audio.started_count(SoundBank.WHISTLE_TRIPLE) == 1, "three blasts at full time")
	check(audio.started_count(SoundBank.CROWD_APPLAUSE) >= 1, "and applause")
	var birds := 0
	for bird in SoundBank.BIRDS:
		birds += audio.started_count(bird)
	check(birds >= 3, "birds sing now and then (%d times)" % birds)
	check(most >= 2 and most <= MatchAudio.PITCH_VOICES + MatchAudio.FLAT_VOICES,
			"never more sounds at once than there are voices (most: %d)" % most)
	for sound in audio.started:
		check(SoundBank.SOUNDS.has(sound), "%s is a sound of the bank" % sound)
	audio.free()
