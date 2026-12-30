# SPDX-License-Identifier: GPL-2.0-or-later
class_name SoundBank
extends RefCounted
## Every sound of the game, made in code when the game starts. There are no
## sound files: each sound is computed sample by sample from sine waves,
## noise, envelopes and filters, and kept as an AudioStreamWAV (16 bits, mono).
##
## The same sounds come out on every run: each one has a random number
## generator of its own, seeded from its name. The comment above each recipe
## says what the sound is made of, so that it can be tuned. To listen to them,
## tools/export_sounds.gd writes them all as .wav files.
##
## They are made one after the other on a thread of their own, so that nobody
## waits for them when the game starts. Not on several threads at once: the
## engine finishes some instructions of a script when they run for the first
## time, and two threads that come to the same one together can crash it.
##
## A recipe builds its sound from layers. `_layer()` mixes a layer in so that
## its loudest sample has the given level, which makes the levels in a recipe
## comparable: 1.0 is the main layer, 0.5 is half as loud.

## Samples per second: of the short sounds, of the voices of the crowd (which
## have nothing above 7 kHz), and of traffic and wind (nothing above 5 kHz).
const RATE := 32000
const VOICE_RATE := 16000
const AMBIENCE_RATE := 11025

const KICK_SOFT := &"kick_soft"
const KICK_MEDIUM := &"kick_medium"
const KICK_HARD := &"kick_hard"
const BOUNCE := &"bounce"
const BALL_BODY := &"ball_body"
const POST := &"post"
const BIN := &"bin"
const TIMBER := &"timber"
const FENCE := &"fence"
const NET := &"net"
const CATCH := &"catch"
const PARRY := &"parry"
const TACKLE := &"tackle"
const SLIDE := &"slide"
const FALL := &"fall"
const WHISTLE_SHORT := &"whistle_short"
const WHISTLE_LONG := &"whistle_long"
const WHISTLE_DOUBLE := &"whistle_double"
const WHISTLE_TRIPLE := &"whistle_triple"
const TRAFFIC_LOOP := &"traffic_loop"
const WIND_LOOP := &"wind_loop"
const RAIN_LOOP := &"rain_loop"
const CROWD_LOOP := &"crowd_loop"
const CROWD_CHEER := &"crowd_cheer"
const CROWD_OOH := &"crowd_ooh"
const CROWD_APPLAUSE := &"crowd_applause"
const BIRD_CHIRP := &"bird_chirp"
const BIRD_TRILL := &"bird_trill"
const BIRD_CALL := &"bird_call"
const UI_MOVE := &"ui_move"
const UI_CONFIRM := &"ui_confirm"
const UI_BACK := &"ui_back"

## All sounds, in the order they are listed.
const SOUNDS: Array[StringName] = [
	KICK_SOFT, KICK_MEDIUM, KICK_HARD, BOUNCE, BALL_BODY, POST, BIN, TIMBER, FENCE, NET, CATCH,
	PARRY,
	TACKLE, SLIDE, FALL, WHISTLE_SHORT, WHISTLE_LONG, WHISTLE_DOUBLE, WHISTLE_TRIPLE,
	TRAFFIC_LOOP, WIND_LOOP, RAIN_LOOP, CROWD_LOOP, CROWD_CHEER, CROWD_OOH, CROWD_APPLAUSE,
	BIRD_CHIRP, BIRD_TRILL, BIRD_CALL, UI_MOVE, UI_CONFIRM, UI_BACK]
## Those that run on and on without a seam.
const LOOPS: Array[StringName] = [TRAFFIC_LOOP, WIND_LOOP, RAIN_LOOP, CROWD_LOOP]
const BIRDS: Array[StringName] = [BIRD_CHIRP, BIRD_TRILL, BIRD_CALL]

## Bending modes of a steel tube that is free at both ends, as (frequency
## relative to the lowest mode, level, seconds to die away to 37 %).
const TUBE_MODES: Array[Vector3] = [
	Vector3(1.0, 0.55, 0.16), Vector3(2.756, 1.0, 0.22), Vector3(5.404, 0.7, 0.14),
	Vector3(8.933, 0.4, 0.08), Vector3(13.34, 0.22, 0.05)]
## The wires of the fence as resonators: (frequency in Hz, sharpness, level).
const WIRE_MODES: Array[Vector3] = [
	Vector3(2100.0, 14.0, 1.0), Vector3(3300.0, 18.0, 0.9), Vector3(4900.0, 20.0, 0.7),
	Vector3(6800.0, 16.0, 0.45)]
## The three tones of the referee's whistle in Hz, and how loud each one is.
const WHISTLE_TONES: Array[float] = [2640.0, 2890.0, 3270.0]
const WHISTLE_LEVELS: Array[float] = [1.0, 0.8, 0.4]
## The two lowest resonances of the mouth for a few vowels, in Hz: a, e, o,
## a short "uh", u, and the neutral vowel of a mumble.
const VOWELS: Array[Vector2] = [
	Vector2(730.0, 1090.0), Vector2(530.0, 1840.0), Vector2(570.0, 840.0),
	Vector2(620.0, 1190.0), Vector2(320.0, 870.0), Vector2(500.0, 1500.0)]
const VOWEL_A := 0
const VOWEL_E := 1
const VOWEL_O := 2
const VOWEL_U := 4
## The songs of the birds. Each note is a short whistle: (pitch at its start
## in Hz, pitch at its end, seconds).
const CHIRP_NOTES: Array[Vector3] = [
	Vector3(3200.0, 5200.0, 0.06), Vector3(3400.0, 5400.0, 0.06), Vector3(5600.0, 3300.0, 0.16)]
const TRILL_NOTES: Array[Vector3] = [
	Vector3(4300.0, 4800.0, 0.035), Vector3(4350.0, 4850.0, 0.035),
	Vector3(4300.0, 4800.0, 0.035), Vector3(4350.0, 4850.0, 0.035),
	Vector3(4300.0, 4800.0, 0.035), Vector3(4350.0, 4850.0, 0.035),
	Vector3(4250.0, 4700.0, 0.035), Vector3(4200.0, 4600.0, 0.04)]
const CALL_NOTES: Array[Vector3] = [
	Vector3(4150.0, 4050.0, 0.14), Vector3(3350.0, 3250.0, 0.18),
	Vector3(4150.0, 4050.0, 0.14), Vector3(3350.0, 3250.0, 0.2)]
## The notes of the menu sounds: (start in seconds, pitch in Hz, seconds to
## die away to 37 %).
const MOVE_NOTES: Array[Vector3] = [Vector3(0.0, 659.0, 0.03)]
const CONFIRM_NOTES: Array[Vector3] = [Vector3(0.0, 659.0, 0.05), Vector3(0.07, 988.0, 0.09)]
const BACK_NOTES: Array[Vector3] = [Vector3(0.0, 659.0, 0.04), Vector3(0.06, 494.0, 0.07)]

static var _shared: SoundBank
## Held while sounds are made, so that two banks never make them together.
static var _making := Mutex.new()
## True when the game ends and the sounds that are still missing are not
## needed any more.
static var _ending := false

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
## Makes the sounds; null once they are here.
var _thread: Thread


## The one bank everybody uses. It is built the first time it is asked for.
static func shared() -> SoundBank:
	if _shared == null:
		_shared = SoundBank.new()
	return _shared


## Lets go of the shared bank when the game ends. A bank that is still at work
## stops after the sound it is making.
static func close() -> void:
	if _shared != null:
		_ending = true
		_shared._wait()
		_ending = false
		_shared = null


## Begins to make the sounds. Without threads they are here when this
## returns.
func _init() -> void:
	if OS.has_feature("threads"):
		_thread = Thread.new()
		_thread.start(SoundBank._make_all)
	else:
		_streams = _make_all()


func _notification(what: int) -> void:
	# At this point no function of the bank itself can be called any more.
	if what == NOTIFICATION_PREDELETE and _thread != null:
		_thread.wait_to_finish()


## True once all sounds are made and nobody has to wait for one.
func is_ready() -> bool:
	return _thread == null or not _thread.is_alive()


func has(sound: StringName) -> bool:
	_wait()
	return _streams.has(sound)


## The sound of that name, or null if there is none. Waits for the sounds if
## they are still being made.
func stream(sound: StringName) -> AudioStreamWAV:
	_wait()
	return _streams.get(sound)


## The samples of a sound as numbers between -1 and 1, read back from the
## stream that is played.
func samples(sound: StringName) -> PackedFloat32Array:
	_wait()
	var data := _streams[sound].data
	var buf := PackedFloat32Array()
	buf.resize(data.size() >> 1)
	for i in buf.size():
		buf[i] = data.decode_s16(i * 2) / 32767.0
	return buf


func _wait() -> void:
	if _thread != null:
		_streams = _thread.wait_to_finish()
		_thread = null


## All sounds by their names.
static func _make_all() -> Dictionary[StringName, AudioStreamWAV]:
	var made: Dictionary[StringName, AudioStreamWAV] = {}
	_making.lock()
	for sound in SOUNDS:
		if _ending:
			break
		made[sound] = _make(sound)
	_making.unlock()
	return made


## Makes one sound of SOUNDS. The last number of each line is the level of the
## sound's loudest sample, of a full scale of 1.
static func _make(sound: StringName) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = String(sound).hash()
	var wav: AudioStreamWAV
	match sound:
		KICK_SOFT: wav = _wav(_kick(rng, 0.1), RATE, 0.8)
		KICK_MEDIUM: wav = _wav(_kick(rng, 0.5), RATE, 0.85)
		KICK_HARD: wav = _wav(_kick(rng, 1.0), RATE, 0.9)
		BOUNCE: wav = _wav(_bounce(rng), RATE, 0.6)
		BALL_BODY: wav = _wav(_ball_body(rng), RATE, 0.6)
		POST: wav = _wav(_post(rng), RATE, 0.8)
		BIN: wav = _wav(_bin(rng), RATE, 0.8)
		TIMBER: wav = _wav(_timber(rng), RATE, 0.75)
		FENCE: wav = _wav(_fence(rng), RATE, 0.7)
		NET: wav = _wav(_net(rng), RATE, 0.5)
		CATCH: wav = _wav(_catch(rng), RATE, 0.6)
		PARRY: wav = _wav(_parry(rng), RATE, 0.7)
		TACKLE: wav = _wav(_tackle(rng), RATE, 0.6)
		SLIDE: wav = _wav(_slide(rng), RATE, 0.5)
		FALL: wav = _wav(_fall(rng), RATE, 0.6)
		WHISTLE_SHORT: wav = _wav(_whistle(rng, [0.2]), RATE, 0.45)
		WHISTLE_LONG: wav = _wav(_whistle(rng, [0.7]), RATE, 0.45)
		WHISTLE_DOUBLE: wav = _wav(_whistle(rng, [0.26, 0.75]), RATE, 0.45)
		WHISTLE_TRIPLE: wav = _wav(_whistle(rng, [0.26, 0.26, 1.0]), RATE, 0.45)
		TRAFFIC_LOOP: wav = _wav(_traffic(rng), AMBIENCE_RATE, 0.4, true)
		WIND_LOOP: wav = _wav(_wind(rng), AMBIENCE_RATE, 0.4, true)
		RAIN_LOOP: wav = _wav(_rain(rng), VOICE_RATE, 0.4, true)
		CROWD_LOOP: wav = _wav(_murmur(rng), VOICE_RATE, 0.5, true)
		CROWD_CHEER: wav = _wav(_cheer(rng), VOICE_RATE, 0.8)
		CROWD_OOH: wav = _wav(_ooh(rng), VOICE_RATE, 0.6)
		CROWD_APPLAUSE: wav = _wav(_applause(rng), RATE, 0.6)
		BIRD_CHIRP: wav = _wav(_bird(rng, CHIRP_NOTES, 0.08), RATE, 0.25)
		BIRD_TRILL: wav = _wav(_bird(rng, TRILL_NOTES, 0.022), RATE, 0.25)
		BIRD_CALL: wav = _wav(_bird(rng, CALL_NOTES, 0.07), RATE, 0.25)
		UI_MOVE: wav = _wav(_blips(MOVE_NOTES), RATE, 0.35)
		UI_CONFIRM: wav = _wav(_blips(CONFIRM_NOTES), RATE, 0.4)
		UI_BACK: wav = _wav(_blips(BACK_NOTES), RATE, 0.4)
	return wav


# --- ball ---------------------------------------------------------------------

## A boot on the ball. `power` runs from 0 (a tap) to 1 (a full shot).
## - thump: a sine that falls from about 230 Hz to about 100 Hz within a few
##   hundredths of a second: the ball is squeezed and springs back;
## - ping: quickly damped sines at 240, 485 and 760 Hz, the skin of the ball
##   and the air inside it;
## - slap: a few milliseconds of noise around 1.2 to 2.3 kHz, the leather.
## More power makes the thump lower and longer and the slap brighter, longer
## and louder: a tap is mostly ping, a shot mostly thump and slap. In the end
## the loudest part is pressed together (see _saturate), harder for a harder
## kick, which gives the thump overtones that small loudspeakers can play.
static func _kick(rng: RandomNumberGenerator, power: float) -> PackedFloat32Array:
	var buf := _silence(lerpf(0.13, 0.25, power), RATE)
	_add_thump(buf, 0, lerpf(250.0, 210.0, power), lerpf(125.0, 80.0, power), 0.012,
			1.0, lerpf(0.022, 0.045, power), RATE)
	_add_mode(buf, 0, 240.0, 0.5, lerpf(0.018, 0.03, power), RATE)
	_add_mode(buf, 0, 485.0, 0.3, 0.014, RATE)
	_add_mode(buf, 0, 760.0, 0.15, 0.008, RATE)
	var slap := _noise(0.06, RATE, rng)
	_band_pass(slap, lerpf(1200.0, 2300.0, power), 0.7, RATE)
	_shape(slap, 0.0004, 0.0, lerpf(0.005, 0.01, power), RATE)
	_layer(buf, slap, lerpf(0.5, 1.1, power))
	_saturate(buf, lerpf(1.2, 2.2, power))
	_fade(buf, 0.0, 0.02, RATE)
	return buf


## The ball landing on the pitch: a kick without the boot.
## - thump: a sine falling from 190 to 100 Hz;
## - ping: damped sines at 235 and 470 Hz, the "boing" of the ball, which is
##   most of what a bounce sounds like;
## - turf: a short puff of noise around 800 Hz, dull and without a click.
static func _bounce(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.17, RATE)
	_add_thump(buf, 0, 190.0, 100.0, 0.012, 0.9, 0.03, RATE)
	_add_mode(buf, 0, 235.0, 0.7, 0.03, RATE)
	_add_mode(buf, 0, 470.0, 0.3, 0.014, RATE)
	var turf := _noise(0.06, RATE, rng)
	_band_pass(turf, 800.0, 0.6, RATE)
	_shape(turf, 0.002, 0.0, 0.015, RATE)
	_layer(buf, turf, 0.45)
	_saturate(buf, 1.3)
	_fade(buf, 0.0, 0.02, RATE)
	return buf


## The ball against somebody's body: lower and duller than a kick.
## - thump: a sine falling from 150 to 80 Hz, and a little of the ball's ping;
## - slap: noise around 500 Hz for 12 ms, the shirt.
static func _ball_body(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.16, RATE)
	_add_thump(buf, 0, 150.0, 80.0, 0.015, 1.0, 0.035, RATE)
	_add_mode(buf, 0, 235.0, 0.25, 0.015, RATE)
	var slap := _noise(0.06, RATE, rng)
	_band_pass(slap, 500.0, 0.7, RATE)
	_shape(slap, 0.001, 0.0, 0.012, RATE)
	_layer(buf, slap, 0.7)
	_saturate(buf, 1.6)
	_fade(buf, 0.0, 0.02, RATE)
	return buf


## The ball against a goal post or the crossbar, which are hollow steel tubes.
## - ring: the first five bending modes of a tube (TUBE_MODES) on a lowest
##   mode of 330 Hz. Each mode is a pair of sines 0.6 % apart, which gives the
##   slow beating of a tube; the higher ones are quieter and die sooner;
## - wall: two short modes at 2.4 and 3.9 kHz, the wall of the tube;
## - click: two milliseconds of noise at the start, and the ball's own thump.
## Played lower it is the crossbar, the longer tube.
static func _post(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.75, RATE)
	for mode in TUBE_MODES:
		var hz := 330.0 * mode.x
		_add_mode(buf, 0, hz * 0.997, mode.y * 0.5, mode.z, RATE)
		_add_mode(buf, 0, hz * 1.003, mode.y * 0.5, mode.z * 0.9, RATE)
	_add_mode(buf, 0, 2400.0, 0.3, 0.03, RATE)
	_add_mode(buf, 0, 3900.0, 0.2, 0.02, RATE)
	_add_thump(buf, 0, 170.0, 80.0, 0.012, 0.7, 0.03, RATE)
	var click := _noise(0.01, RATE, rng)
	_high_pass(click, 1500.0, RATE)
	_shape(click, 0.0002, 0.0, 0.002, RATE)
	_layer(buf, click, 0.5)
	_fade(buf, 0.0, 0.2, RATE)
	return buf


## The ball against a rubbish bin of thin sheet steel.
## - drum: the empty bin booms on five modes from 118 Hz up that do not fit
##   together, and dies fast;
## - sheet: the ball's own thump and a dull clang at 640 and 1130 Hz;
## - lid: it jumps and falls back twice, each time a short rattle.
static func _bin(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.8, RATE)
	for mode: Vector3 in [Vector3(118.0, 0.8, 0.09), Vector3(197.0, 0.6, 0.08),
			Vector3(283.0, 0.45, 0.07), Vector3(641.0, 0.3, 0.05), Vector3(1130.0, 0.2, 0.035)]:
		_add_mode(buf, 0, mode.x, mode.y, mode.z, RATE)
	_add_thump(buf, 0, 150.0, 70.0, 0.015, 0.8, 0.04, RATE)
	for fall: Vector2 in [Vector2(0.09, 0.45), Vector2(0.21, 0.28), Vector2(0.28, 0.14)]:
		var at := int(fall.x * RATE)
		for hz: float in [870.0, 1420.0, 2310.0, 3650.0]:
			_add_mode(buf, at, hz * rng.randf_range(0.97, 1.03), fall.y * 0.4, 0.03, RATE)
	var click := _noise(0.02, RATE, rng)
	_high_pass(click, 900.0, RATE)
	_shape(click, 0.0002, 0.0, 0.004, RATE)
	_layer(buf, click, 0.5)
	_saturate(buf, 1.4)
	_fade(buf, 0.0, 0.2, RATE)
	return buf


## The ball against a post or a board of timber: a dull knock that is over at
## once. Wood swallows its own ringing, the high modes first, and a board that
## is nailed to a post chatters against it once more.
static func _timber(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.4, RATE)
	for mode: Vector3 in [Vector3(164.0, 0.9, 0.05), Vector3(312.0, 0.7, 0.035),
			Vector3(547.0, 0.45, 0.022), Vector3(905.0, 0.3, 0.014)]:
		_add_mode(buf, 0, mode.x, mode.y, mode.z, RATE)
		_add_mode(buf, int(0.052 * RATE), mode.x * 1.07, mode.y * 0.16, mode.z * 0.7, RATE)
	_add_thump(buf, 0, 130.0, 70.0, 0.015, 0.8, 0.04, RATE)
	var click := _noise(0.02, RATE, rng)
	_high_pass(click, 700.0, RATE)
	_shape(click, 0.0002, 0.0, 0.003, RATE)
	_layer(buf, click, 0.45)
	_saturate(buf, 1.3)
	_fade(buf, 0.0, 0.1, RATE)
	return buf


## The ball against the chain-link fence: the mesh gives way, swings back, and
## its wires clatter against each other and against the frame.
## - rattle: random clicks, 1900 a second at first, which is noise, thinning
##   out to single ticks within half a second. They are loud each time the
##   mesh swings out, 17 times a second. Four sharp resonators (WIRE_MODES)
##   make them ring like wire, and part of the raw clicks is kept for bite;
## - frame: damped sines at 410 and 1130 Hz, the rail the mesh hangs on;
## - thump: the ball itself.
static func _fence(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.7, RATE)
	var clicks := _silence(0.7, RATE)
	var per_sample := 1840.0 / RATE
	var thinning := exp(-1.0 / (0.15 * RATE))
	var level := 1.0
	var fading := exp(-1.0 / (0.3 * RATE))
	for i in clicks.size():
		if rng.randf() < per_sample + 60.0 / RATE:
			var swing := 0.5 + 0.5 * cos(TAU * 17.0 * i / RATE)
			clicks[i] = (rng.randf() * 2.0 - 1.0) * level * (0.3 + 0.7 * swing * swing)
		per_sample *= thinning
		level *= fading
	var rattle := _silence(0.7, RATE)
	for mode in WIRE_MODES:
		var ringing := clicks.duplicate()
		_band_pass(ringing, mode.x, mode.y, RATE)
		_layer(rattle, ringing, mode.z)
	_high_pass(clicks, 3000.0, RATE)
	_layer(rattle, clicks, 0.5)
	_layer(buf, rattle, 1.0)
	_add_mode(buf, 0, 410.0, 0.25, 0.1, RATE)
	_add_mode(buf, 0, 1130.0, 0.2, 0.06, RATE)
	_add_thump(buf, 0, 150.0, 80.0, 0.015, 0.35, 0.04, RATE)
	_fade(buf, 0.0, 0.15, RATE)
	return buf


## The ball in the net: a soft swish and no impact.
## - swish: noise through a band-pass that glides from 3.8 kHz down to
##   1.4 kHz, there within 20 ms and gone after a quarter of a second: the
##   cords dragging over the ball;
## - billow: a lower band (1100 down to 450 Hz) that starts 40 ms later and
##   lasts longer: the net bulging and falling back.
## Both are roughened 80 times a second, like cords slipping one by one.
static func _net(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.5, RATE)
	var swish := _noise(0.45, RATE, rng)
	_band_pass(swish, 3800.0, 0.9, RATE, 1400.0)
	_roughen(swish, 80.0, 0.5, RATE, rng)
	_shape(swish, 0.02, 0.0, 0.07, RATE)
	_layer(buf, swish, 1.0)
	var billow := _noise(0.45, RATE, rng)
	_band_pass(billow, 1100.0, 0.8, RATE, 450.0)
	_roughen(billow, 80.0, 0.4, RATE, rng)
	_shape(billow, 0.04, 0.02, 0.1, RATE)
	_layer(buf, billow, 0.6, int(0.04 * RATE))
	_fade(buf, 0.0, 0.1, RATE)
	return buf


## The ball caught in the goalkeeper's gloves: padded, and then silence.
## - two pats 14 ms apart (one hand, then the other), each 10 ms of noise
##   around 650 Hz;
## - thump: a sine falling from 150 to 90 Hz.
## A low-pass at 2.5 kHz takes the edge off: foam, not leather.
static func _catch(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.15, RATE)
	for hand in 2:
		var pat := _noise(0.05, RATE, rng)
		_band_pass(pat, 650.0 + 120.0 * hand, 0.8, RATE)
		_shape(pat, 0.001, 0.0, 0.009, RATE)
		_layer(buf, pat, 1.0 - 0.25 * hand, int(0.014 * hand * RATE))
	_add_thump(buf, 0, 150.0, 90.0, 0.012, 0.8, 0.028, RATE)
	_saturate(buf, 1.5)
	_low_pass(buf, 2500.0, RATE)
	_fade(buf, 0.0, 0.02, RATE)
	return buf


## The ball off the goalkeeper's gloves: shorter and brighter than a catch,
## and the ball rings because it flies on.
## - slap: 6 ms of noise around 1.5 kHz;
## - thump: a sine falling from 190 to 110 Hz;
## - ping: the ball at 245 Hz.
static func _parry(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.13, RATE)
	var slap := _noise(0.04, RATE, rng)
	_band_pass(slap, 1500.0, 0.8, RATE)
	_shape(slap, 0.0005, 0.0, 0.006, RATE)
	_layer(buf, slap, 1.0)
	_add_thump(buf, 0, 190.0, 110.0, 0.01, 0.8, 0.02, RATE)
	_add_mode(buf, 0, 245.0, 0.5, 0.02, RATE)
	_saturate(buf, 1.6)
	_fade(buf, 0.0, 0.02, RATE)
	return buf


# --- players ------------------------------------------------------------------

## Two players going for the ball on their feet: three knocks within a tenth
## of a second.
## - a boot on the ball: a thump from 170 to 95 Hz with a slap;
## - 40 ms later shin pad on shin pad: a click of noise around 2.2 kHz and
##   two very short modes at 1750 and 2600 Hz, hard plastic;
## - 85 ms in, the other boot on the ball, softer, and studs scuffing the
##   turf: 30 ms of noise around 900 Hz.
static func _tackle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.22, RATE)
	_add_thump(buf, 0, 170.0, 95.0, 0.012, 0.8, 0.025, RATE)
	var slap := _noise(0.03, RATE, rng)
	_band_pass(slap, 1100.0, 0.9, RATE)
	_shape(slap, 0.0005, 0.0, 0.005, RATE)
	_layer(buf, slap, 0.5)
	var shin := int(0.04 * RATE)
	var clack := _noise(0.03, RATE, rng)
	_band_pass(clack, 2200.0, 1.2, RATE)
	_shape(clack, 0.0003, 0.0, 0.004, RATE)
	_layer(buf, clack, 0.7, shin)
	_add_mode(buf, shin, 1750.0, 0.4, 0.006, RATE)
	_add_mode(buf, shin, 2600.0, 0.25, 0.004, RATE)
	var second := int(0.085 * RATE)
	_add_thump(buf, second, 150.0, 85.0, 0.012, 0.5, 0.025, RATE)
	var scuff := _noise(0.1, RATE, rng)
	_band_pass(scuff, 900.0, 0.6, RATE)
	_shape(scuff, 0.005, 0.0, 0.03, RATE)
	_layer(buf, scuff, 0.45, second)
	_saturate(buf, 1.5)
	_fade(buf, 0.0, 0.03, RATE)
	return buf


## A slide tackle: a body scraping over artificial turf for half a second.
## - scrape: noise through a band-pass that glides from 2.6 kHz down to
##   900 Hz as the slide slows down, roughened 55 times a second (the grit),
##   there within 25 ms and fading from a tenth of a second on;
## - drag: the same shape below 300 Hz, the weight of the body;
## - thump: a sine falling from 100 to 65 Hz at the start, the hip on the
##   ground.
static func _slide(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.6, RATE)
	var scrape := _noise(0.6, RATE, rng)
	_band_pass(scrape, 2600.0, 0.7, RATE, 900.0)
	_roughen(scrape, 55.0, 0.6, RATE, rng)
	_shape(scrape, 0.025, 0.08, 0.16, RATE)
	_layer(buf, scrape, 1.0)
	var drag := _noise(0.6, RATE, rng)
	_low_pass(drag, 300.0, RATE)
	_roughen(drag, 30.0, 0.5, RATE, rng)
	_shape(drag, 0.02, 0.08, 0.14, RATE)
	_layer(buf, drag, 0.4)
	_add_thump(buf, 0, 100.0, 65.0, 0.02, 0.4, 0.045, RATE)
	_fade(buf, 0.0, 0.15, RATE)
	return buf


## A player going down: he lands twice, hip and then shoulder.
## - two thumps 85 ms apart, sines falling from 110 to 60 Hz and from 90 to
##   55 Hz, each with a slap of noise around 350 Hz;
## - rustle: a tenth of a second of rough noise around 1.8 kHz in between,
##   shirt and turf.
## The thumps are too low for small loudspeakers, so the sound is pressed
## together hard (see _saturate), which gives them overtones.
static func _fall(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(0.42, RATE)
	var second := int(0.085 * RATE)
	_add_thump(buf, 0, 110.0, 60.0, 0.02, 1.0, 0.06, RATE)
	_add_thump(buf, second, 90.0, 55.0, 0.02, 0.7, 0.07, RATE)
	for landing in 2:
		var slap := _noise(0.1, RATE, rng)
		_band_pass(slap, 350.0, 0.7, RATE)
		_shape(slap, 0.002, 0.0, 0.025, RATE)
		_layer(buf, slap, 0.7 - 0.2 * landing, second * landing)
	var rustle := _noise(0.3, RATE, rng)
	_band_pass(rustle, 1800.0, 0.5, RATE)
	_roughen(rustle, 40.0, 0.7, RATE, rng)
	_shape(rustle, 0.03, 0.02, 0.08, RATE)
	_layer(buf, rustle, 0.35, int(0.03 * RATE))
	_saturate(buf, 2.0)
	_fade(buf, 0.0, 0.08, RATE)
	return buf


# --- referee ------------------------------------------------------------------

## The referee's whistle: one blast for each entry of `blasts` (its length in
## seconds), with pauses of 0.13 s in between. Later blasts are a trace lower.
static func _whistle(rng: RandomNumberGenerator, blasts: Array[float]) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	for i in blasts.size():
		if i > 0:
			buf.append_array(_silence(0.13, RATE))
		buf.append_array(_blast(rng, blasts[i], 1.0 - 0.008 * i))
	return buf


## One blast of a pea whistle.
## - tones: three sines close together (WHISTLE_TONES, 2.6 to 3.3 kHz). They
##   beat against each other a few hundred times a second, which is the
##   shrill, rough sound of a whistle. The sum is bent a little (a cubic
##   term), which adds weak tones in between and overtones, as blowing hard
##   does;
## - trill: the pea goes round 38 to 47 times a second, faster the harder he
##   blows. Each time it covers the window the tones get quieter (by up to
##   55 %) and a little lower (by 1.8 %);
## - breath: noise around 3.4 kHz, about a seventh as loud as the tones,
##   which lets up with the trill as well;
## - blowing: the pressure is there within 12 ms and gone within 50 ms. The
##   pitch follows it, 7 % flat at the very start and end.
static func _blast(rng: RandomNumberGenerator, seconds: float, tune: float) -> PackedFloat32Array:
	var buf := _noise(seconds, RATE, rng)
	_band_pass(buf, 3400.0, 0.7, RATE)
	var count := buf.size()
	var step := TAU / RATE
	var attack := 0.012 * RATE
	var release := 0.05 * RATE
	var trill := rng.randf() * TAU
	var hz_1 := WHISTLE_TONES[0] * tune * step
	var hz_2 := WHISTLE_TONES[1] * tune * step
	var hz_3 := WHISTLE_TONES[2] * tune * step
	var level_1 := WHISTLE_LEVELS[0]
	var level_2 := WHISTLE_LEVELS[1]
	var level_3 := WHISTLE_LEVELS[2]
	var phase_1 := 0.0
	var phase_2 := 0.0
	var phase_3 := 0.0
	for i in count:
		var pressure := minf(1.0, minf(i / attack, (count - i) / release))
		pressure = pressure * pressure * (3.0 - 2.0 * pressure)
		trill += step * (38.0 + 9.0 * pressure)
		var covered := 0.5 - 0.5 * cos(trill)
		covered *= covered
		var bend := (0.93 + 0.07 * pressure) * (1.0 - 0.018 * covered)
		phase_1 += hz_1 * bend
		phase_2 += hz_2 * bend
		phase_3 += hz_3 * bend
		var tone := level_1 * sin(phase_1) + level_2 * sin(phase_2) + level_3 * sin(phase_3)
		tone -= 0.06 * tone * tone * tone
		buf[i] = pressure * (1.0 - 0.55 * covered) * (tone + 0.5 * buf[i])
	return buf


# --- surroundings -------------------------------------------------------------

## Streets a few blocks away, as a loop of seven seconds. It is all filtered
## noise, so there is nothing in it that could be heard coming round:
## - hum: a band around 110 Hz with nearly nothing left above 500 Hz, which
##   swells slowly;
## - tyres: a band around 600 Hz that comes and goes every few seconds, single
##   cars passing far off.
## The wind is a loop of another length (see _wind), so that the two together
## do not repeat for a long time, and the birds are single sounds (see _bird).
static func _traffic(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 7.0
	var overlap := 0.5
	var buf := _silence(seconds + overlap, AMBIENCE_RATE)
	var hum := _noise(seconds + overlap, AMBIENCE_RATE, rng)
	var tyres := hum.duplicate()
	_band_pass(hum, 110.0, 0.7, AMBIENCE_RATE)
	_low_pass(hum, 250.0, AMBIENCE_RATE)
	_low_pass(hum, 250.0, AMBIENCE_RATE)
	_roughen(hum, 0.5, 0.35, AMBIENCE_RATE, rng)
	_layer(buf, hum, 1.0)
	_band_pass(tyres, 600.0, 0.8, AMBIENCE_RATE)
	_low_pass(tyres, 1200.0, AMBIENCE_RATE)
	_roughen(tyres, 0.3, 0.85, AMBIENCE_RATE, rng)
	_layer(buf, tyres, 0.4)
	return _loop(buf, int(seconds * AMBIENCE_RATE))


## A light wind, as a loop of five seconds:
## - wind: noise in a band around 420 Hz, dulled above 900 Hz, in slow gusts;
## - leaves: a hiss above 3 kHz, quiet, in gusts of its own.
static func _wind(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 5.0
	var overlap := 0.5
	var buf := _silence(seconds + overlap, AMBIENCE_RATE)
	var wind := _noise(seconds + overlap, AMBIENCE_RATE, rng)
	var leaves := wind.duplicate()
	_band_pass(wind, 420.0, 0.6, AMBIENCE_RATE)
	_low_pass(wind, 900.0, AMBIENCE_RATE)
	_roughen(wind, 0.7, 0.7, AMBIENCE_RATE, rng)
	_layer(buf, wind, 1.0)
	_high_pass(leaves, 3000.0, AMBIENCE_RATE)
	_roughen(leaves, 1.2, 0.85, AMBIENCE_RATE, rng)
	_layer(buf, leaves, 0.15)
	return _loop(buf, int(seconds * AMBIENCE_RATE))


## Steady rain, as a loop of four and a half seconds:
## - rush: noise between 700 Hz and 5 kHz that hardly changes, the drops that
##   nobody can tell apart;
## - patter: 260 single drops near by, each a sine of 1 to 4 kHz that is gone
##   within a few thousandths of a second, most of them quiet.
static func _rain(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 4.5
	var overlap := 0.4
	var buf := _silence(seconds + overlap, VOICE_RATE)
	var rush := _noise(seconds + overlap, VOICE_RATE, rng)
	_high_pass(rush, 700.0, VOICE_RATE)
	_low_pass(rush, 3200.0, VOICE_RATE)
	_low_pass(rush, 5000.0, VOICE_RATE)
	_roughen(rush, 1.5, 0.2, VOICE_RATE, rng)
	_layer(buf, rush, 1.0)
	var loop := _loop(buf, int(seconds * VOICE_RATE), false)
	var drop := _silence(0.03, VOICE_RATE)
	_add_mode(drop, 0, 2000.0, 1.0, 0.003, VOICE_RATE)
	for i in 260:
		var near := rng.randf()
		_mix_stretched(loop, drop, 0.06 + 0.34 * near * near * near, rng.randi() % loop.size(),
				rng.randf_range(0.5, 2.0), true)
	return _rotate_to_quiet_point(loop)


## A few dozen people standing around the cage and talking, as a loop of six
## seconds.
## - syllables: twenty short vowels (see _voice) of 0.12 to 0.3 s, by voices
##   between 95 and 240 Hz, are spread over the loop 180 times, a few loud
##   and most of them quiet (near and far). The louder half is played at
##   another speed each time (a smaller or a bigger person);
## - consonants: 70 bursts of noise around 2.5 to 5 kHz, 30 to 60 ms long,
##   quiet;
## - a bed of noise around 600 Hz that wavers three times a second, for
##   everybody who is too far away to be told apart.
## Whatever runs past the end of the loop goes on at its start.
static func _murmur(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 6.0
	var count := int(seconds * VOICE_RATE)
	var buf := _silence(seconds, VOICE_RATE)
	var syllables: Array[PackedFloat32Array] = []
	for i in 20:
		var length := rng.randf_range(0.12, 0.3)
		var pitch := rng.randf_range(95.0, 150.0) if i % 2 == 0 else rng.randf_range(170.0, 240.0)
		var syllable := _voice(rng, length, pitch, pitch * rng.randf_range(0.85, 1.05),
				VOWELS[rng.randi() % VOWELS.size()], 900.0, 0.3)
		_shape(syllable, 0.04, length * 0.3, length * 0.25, VOICE_RATE)
		_fade(syllable, 0.0, 0.05, VOICE_RATE)
		_normalise(syllable, 1.0)
		syllables.append(syllable)
	for i in 180:
		var syllable := syllables[rng.randi() % syllables.size()]
		var nearness := rng.randf()
		var gain := 0.15 + 0.85 * nearness * nearness
		if nearness > 0.5:
			_mix_stretched(buf, syllable, gain, rng.randi() % count,
					rng.randf_range(0.88, 1.14), true)
		else:
			_mix(buf, syllable, gain, rng.randi() % count, true)
	for i in 70:
		var consonant := _noise(rng.randf_range(0.03, 0.06), VOICE_RATE, rng)
		_band_pass(consonant, rng.randf_range(2500.0, 5000.0), 1.5, VOICE_RATE)
		_shape(consonant, 0.005, 0.0, 0.012, VOICE_RATE)
		_mix(buf, consonant, rng.randf_range(0.1, 0.45), rng.randi() % count, true)
	var bed := _noise(seconds + 0.4, VOICE_RATE, rng)
	_band_pass(bed, 600.0, 0.6, VOICE_RATE)
	_roughen(bed, 3.0, 0.4, VOICE_RATE, rng)
	_layer(buf, _loop(bed, count, false), 0.3 * _peak(buf))
	return _rotate_to_quiet_point(buf)


## A goal: the people around the cage shout and whoop, and some clap.
## - shouts: six long vowels ("yeah", "ja", "oh") of 1 to 1.8 s by voices
##   between 170 and 380 Hz, pushed hard, each used three times at another
##   speed and up to 0.45 s late: about twenty people;
## - whoops: three voices that glide up by an octave within 0.4 s;
## - roar: noise around 1 kHz, there within 0.1 s and held for a second;
## - clapping from 0.6 s on (see _add_clapping), thinning out.
static func _cheer(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 3.3
	var buf := _silence(seconds, VOICE_RATE)
	var vowels: Array[int] = [VOWEL_E, VOWEL_A, VOWEL_O]
	for i in 6:
		var length := rng.randf_range(1.0, 1.8)
		var pitch := rng.randf_range(170.0, 380.0)
		var shout := _voice(rng, length, pitch, pitch * rng.randf_range(0.82, 1.12),
				VOWELS[vowels[i % vowels.size()]] * 1.1, 2200.0, 0.45)
		_shape(shout, 0.06, length * 0.5, length * 0.25, VOICE_RATE)
		_fade(shout, 0.0, 0.1, VOICE_RATE)
		_normalise(shout, 1.0)
		for speed: float in [0.89, 1.0, 1.12]:
			_mix_stretched(buf, shout, rng.randf_range(0.4, 1.0),
					int(rng.randf_range(0.0, 0.45) * VOICE_RATE),
					speed * rng.randf_range(0.97, 1.03))
	for i in 3:
		var pitch := rng.randf_range(420.0, 560.0)
		var whoop := _voice(rng, 0.4, pitch, pitch * 2.0, VOWELS[VOWEL_U] * 1.3, 2500.0, 0.2)
		_shape(whoop, 0.05, 0.2, 0.06, VOICE_RATE)
		_fade(whoop, 0.0, 0.05, VOICE_RATE)
		_normalise(whoop, 1.0)
		_mix(buf, whoop, 0.6, int(rng.randf_range(0.2, 1.6) * VOICE_RATE))
	var loudest := _peak(buf)
	var roar := _noise(seconds, VOICE_RATE, rng)
	_band_pass(roar, 1000.0, 0.5, VOICE_RATE)
	_roughen(roar, 6.0, 0.4, VOICE_RATE, rng)
	_shape(roar, 0.1, 1.0, 0.6, VOICE_RATE)
	_layer(buf, roar, 0.45 * loudest)
	var claps := _silence(seconds, VOICE_RATE)
	_add_clapping(claps, rng, VOICE_RATE, 9, 0.6, 3.0)
	_layer(buf, claps, 0.3 * loudest)
	_fade(buf, 0.0, 0.8, VOICE_RATE)
	return buf


## A near miss or a great save: the people around the cage go "ooh".
## - voices: five long, round vowels (o and u) between 130 and 330 Hz that
##   slide down by a quarter, not pushed, each used three times at another
##   speed and up to 0.2 s late;
## - breath: noise around 500 Hz with the same rise and fall.
static func _ooh(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var seconds := 1.5
	var buf := _silence(seconds, VOICE_RATE)
	for i in 5:
		var length := rng.randf_range(0.75, 1.1)
		var pitch := rng.randf_range(130.0, 200.0) if i % 2 == 0 else rng.randf_range(220.0, 330.0)
		var voice := _voice(rng, length, pitch, pitch * rng.randf_range(0.68, 0.8),
				VOWELS[VOWEL_O if i % 3 != 0 else VOWEL_U], 1100.0, 0.3)
		_shape(voice, 0.12, length * 0.3, length * 0.25, VOICE_RATE)
		_fade(voice, 0.0, 0.15, VOICE_RATE)
		_normalise(voice, 1.0)
		for speed: float in [0.9, 1.0, 1.11]:
			_mix_stretched(buf, voice, rng.randf_range(0.4, 1.0),
					int(rng.randf_range(0.0, 0.2) * VOICE_RATE),
					speed * rng.randf_range(0.97, 1.03))
	var breath := _noise(seconds, VOICE_RATE, rng)
	_band_pass(breath, 500.0, 0.7, VOICE_RATE)
	_shape(breath, 0.12, 0.35, 0.3, VOICE_RATE)
	_layer(buf, breath, 0.25 * _peak(buf))
	_fade(buf, 0.0, 0.4, VOICE_RATE)
	return buf


## Light applause: a dozen people clapping for a second or two.
static func _applause(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := _silence(2.3, RATE)
	_add_clapping(buf, rng, RATE, 13, 0.0, 2.0)
	_fade(buf, 0.0, 0.2, RATE)
	return buf


## Adds `people` clapping to `buf` between the seconds `from` and `to`.
## Everybody has hands of his own (see _clap), claps 3.2 to 4.8 times a
## second and not quite evenly, starts within the first third of a second and
## stops somewhere in the second half; some stand near and some far.
static func _add_clapping(buf: PackedFloat32Array, rng: RandomNumberGenerator, rate: int, people: int,
		from: float, to: float) -> void:
	for person in people:
		var clap := _clap(rng, rate)
		var every := 1.0 / rng.randf_range(3.2, 4.8)
		var level := rng.randf_range(0.3, 1.0)
		var time := from + rng.randf_range(0.0, 0.35)
		var stop := lerpf(from, to, rng.randf_range(0.5, 1.0))
		while time < stop:
			_mix(buf, clap, level * rng.randf_range(0.7, 1.0), int(time * rate))
			time += every * rng.randf_range(0.88, 1.12)


## One clap of one pair of hands: 40 ms of noise through a band-pass somewhere
## between 900 Hz (cupped hands) and 2.6 kHz (flat hands), at once there and
## gone after about 10 ms.
static func _clap(rng: RandomNumberGenerator, rate: int) -> PackedFloat32Array:
	var clap := _noise(0.04, rate, rng)
	_band_pass(clap, rng.randf_range(900.0, 2600.0), rng.randf_range(1.5, 3.0), rate)
	_shape(clap, 0.0005, 0.0, rng.randf_range(0.006, 0.012), rate)
	_normalise(clap, 1.0)
	return clap


## A small bird singing a few notes (see CHIRP_NOTES), with `gap` seconds
## between them. A note is a sine that swells and dies away smoothly, with a
## weak octave above it; every note comes out a little different in pitch.
static func _bird(rng: RandomNumberGenerator, notes: Array[Vector3], gap: float) -> PackedFloat32Array:
	var total := 0.0
	for note in notes:
		total += note.z + gap * 1.15
	var buf := _silence(total, RATE)
	var start := 0
	for note in notes:
		var count := int(note.z * RATE)
		var tune := rng.randf_range(0.98, 1.02)
		var phase := 0.0
		for i in count:
			var u := float(i) / count
			phase += TAU * lerpf(note.x, note.y, u) * tune / RATE
			var swell := sin(PI * u)
			buf[start + i] = swell * swell * (sin(phase) + 0.12 * sin(2.0 * phase))
		start += count + int(gap * RATE * rng.randf_range(0.85, 1.15))
	return buf.slice(0, start)


# --- interface ----------------------------------------------------------------

## A sound of the menus: one or two soft notes (see MOVE_NOTES), like a small
## wooden bar struck with a mallet. A note is a damped sine with two partials
## that die sooner: the octave at a quarter and the twelfth at a twelfth of
## its level.
static func _blips(notes: Array[Vector3]) -> PackedFloat32Array:
	var last := notes[notes.size() - 1]
	var buf := _silence(last.x + last.z * 5.0, RATE)
	for note in notes:
		var start := int(note.x * RATE)
		_add_mode(buf, start, note.y, 1.0, note.z, RATE)
		_add_mode(buf, start, note.y * 2.0, 0.25, note.z * 0.5, RATE)
		_add_mode(buf, start, note.y * 3.0, 0.08, note.z * 0.3, RATE)
	_fade(buf, 0.0, last.z, RATE)
	return buf


# --- voices -------------------------------------------------------------------

## One person holding a vowel, for the crowd.
## - buzz: a sawtooth at the pitch of the voice, which glides from
##   `pitch_from` to `pitch_to` Hz and wavers by about one per cent;
## - breath: noise mixed into the buzz (`breath` times as loud);
## - a low-pass at `brightness` Hz: low for a mumble, high for a shout;
## - mouth: two resonators at the vowel's two lowest resonances (`vowel`,
##   five times as sharp as they are wide), the second at 70 %, and a tenth
##   of the dulled buzz itself for what lies in between.
## The caller gives it its rise and fall.
static func _voice(rng: RandomNumberGenerator, seconds: float, pitch_from: float,
		pitch_to: float, vowel: Vector2, brightness: float, breath: float) -> PackedFloat32Array:
	var count := int(seconds * VOICE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var dulling := 1.0 - exp(-TAU * brightness / VOICE_RATE)
	var k := 1.0 / 5.0
	var g_1 := tan(PI * vowel.x / VOICE_RATE)
	var a1_1 := 1.0 / (1.0 + g_1 * (g_1 + k))
	var a2_1 := g_1 * a1_1
	var a3_1 := g_1 * a2_1
	var g_2 := tan(PI * vowel.y / VOICE_RATE)
	var a1_2 := 1.0 / (1.0 + g_2 * (g_2 + k))
	var a2_2 := g_2 * a1_2
	var a3_2 := g_2 * a2_2
	var s1_1 := 0.0
	var s2_1 := 0.0
	var s1_2 := 0.0
	var s2_2 := 0.0
	var phase := rng.randf()
	var waver := 0.0
	var dull := 0.0
	var pitch_step := (pitch_to - pitch_from) / count
	var pitch := pitch_from
	for i in count:
		if i & 15 == 0:
			waver += (rng.randf() - 0.5) * 0.012 - waver * 0.08
		phase += pitch * (1.0 + waver) / VOICE_RATE
		pitch += pitch_step
		if phase >= 1.0:
			phase -= 1.0
		dull += dulling * (2.0 * phase - 1.0 + (rng.randf() * 2.0 - 1.0) * breath - dull)
		var v3 := dull - s2_1
		var v1 := a1_1 * s1_1 + a2_1 * v3
		var v2 := s2_1 + a2_1 * s1_1 + a3_1 * v3
		s1_1 = 2.0 * v1 - s1_1
		s2_1 = 2.0 * v2 - s2_1
		var w3 := dull - s2_2
		var w1 := a1_2 * s1_2 + a2_2 * w3
		var w2 := s2_2 + a2_2 * s1_2 + a3_2 * w3
		s1_2 = 2.0 * w1 - s1_2
		s2_2 = 2.0 * w2 - s2_2
		buf[i] = v1 + 0.7 * w1 + 0.1 * dull
	return buf


# --- building blocks ----------------------------------------------------------

## Makes the stream that is played from the samples `buf`, scaled so that the
## loudest of them is `peak` (of a full scale of 1).
static func _wav(buf: PackedFloat32Array, rate: int, peak: float, loop := false) -> AudioStreamWAV:
	var loudest := _peak(buf)
	var gain := 32767.0 * peak / loudest if loudest > 0.0 else 0.0
	var count := buf.size()
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, roundi(buf[i] * gain))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav


static func _silence(seconds: float, rate: int) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * rate))
	buf.fill(0.0)
	return buf


## White noise between -1 and 1.
static func _noise(seconds: float, rate: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * rate))
	for i in buf.size():
		buf[i] = rng.randf() * 2.0 - 1.0
	return buf


## Takes away what lies above `hz`, gently (6 dB per octave).
static func _low_pass(buf: PackedFloat32Array, hz: float, rate: int) -> void:
	var a := 1.0 - exp(-TAU * hz / rate)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] = y


## Takes away what lies below `hz`, gently (6 dB per octave).
static func _high_pass(buf: PackedFloat32Array, hz: float, rate: int) -> void:
	var a := 1.0 - exp(-TAU * hz / rate)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] -= y


## Keeps a band around `hz` and lets less and less through to both sides
## (6 dB per octave far from the band). `q` is how sharp the band is: its
## centre divided by its width. If `glide_to` is given,
## the centre glides there from `hz` over the length of the buffer.
static func _band_pass(buf: PackedFloat32Array, hz: float, q: float, rate: int,
		glide_to := -1.0) -> void:
	var count := buf.size()
	var block := count if glide_to < 0.0 else 32
	var ratio := 1.0 if glide_to < 0.0 else glide_to / hz
	var k := 1.0 / q
	var s1 := 0.0
	var s2 := 0.0
	var i := 0
	while i < count:
		var g := tan(PI * hz * pow(ratio, float(i) / count) / rate)
		var a1 := 1.0 / (1.0 + g * (g + k))
		var a2 := g * a1
		var a3 := g * a2
		var block_end := mini(i + block, count)
		while i < block_end:
			var v3 := buf[i] - s2
			var v1 := a1 * s1 + a2 * v3
			var v2 := s2 + a2 * s1 + a3 * v3
			s1 = 2.0 * v1 - s1
			s2 = 2.0 * v2 - s2
			buf[i] = v1 * k
			i += 1


## Adds a ringing mode from sample `start` on: a sine of `hz` that starts at
## the level `gain` and dies away to 37 % every `decay` seconds.
static func _add_mode(buf: PackedFloat32Array, start: int, hz: float, gain: float,
		decay: float, rate: int) -> void:
	var damping := exp(-1.0 / (decay * rate))
	var c := cos(TAU * hz / rate) * damping
	var s := sin(TAU * hz / rate) * damping
	var x := 0.0
	var y := gain
	for i in range(start, mini(buf.size(), start + int(decay * rate * 9.0))):
		buf[i] += x
		var turned := x * c + y * s
		y = y * c - x * s
		x = turned


## Adds a thump from sample `start` on: a sine that falls from `from_hz` to
## `to_hz` (most of the way within `glide` seconds), starts at the level
## `gain` and dies away to 37 % every `decay` seconds.
static func _add_thump(buf: PackedFloat32Array, start: int, from_hz: float, to_hz: float,
		glide: float, gain: float, decay: float, rate: int) -> void:
	var damping := exp(-1.0 / (decay * rate))
	var gliding := exp(-1.0 / (glide * rate))
	var above := from_hz - to_hz
	var step := TAU / rate
	var phase := 0.0
	var level := gain
	for i in range(start, mini(buf.size(), start + int(decay * rate * 9.0))):
		buf[i] += sin(phase) * level
		phase += (to_hz + above) * step
		above *= gliding
		level *= damping


## Gives `buf` a rise and fall: a smooth rise over `attack` seconds, full
## level for `hold` seconds, then it dies away to 37 % every `decay` seconds.
static func _shape(buf: PackedFloat32Array, attack: float, hold: float, decay: float,
		rate: int) -> void:
	var count := buf.size()
	var rise := mini(count, maxi(1, int(attack * rate)))
	for i in rise:
		var u := float(i) / rise
		buf[i] *= u * u * (3.0 - 2.0 * u)
	var damping := exp(-1.0 / (decay * rate))
	var level := 1.0
	for i in range(mini(count, rise + int(hold * rate)), count):
		level *= damping
		buf[i] *= level


## Makes `buf` uneven: its level wanders at random between 1 and 1 - `depth`,
## and reaches a new value about `hz` times a second.
static func _roughen(buf: PackedFloat32Array, hz: float, depth: float, rate: int,
		rng: RandomNumberGenerator) -> void:
	var count := buf.size()
	var level := 1.0 - depth * rng.randf()
	var i := 0
	while i < count:
		var target := 1.0 - depth * rng.randf()
		var span := maxi(1, int(rate / hz * rng.randf_range(0.6, 1.4)))
		var step := (target - level) / span
		var span_end := mini(i + span, count)
		while i < span_end:
			buf[i] *= level
			level += step
			i += 1


## Presses the loudest parts of `buf` together and leaves the quiet ones as
## they are (a tanh curve), which makes a short sound louder without raising
## its loudest sample, and adds overtones. `drive` is how hard: 1 does
## little, 2 is clearly heard.
static func _saturate(buf: PackedFloat32Array, drive: float) -> void:
	var loudest := _peak(buf)
	if loudest <= 0.0:
		return
	var gain := drive / loudest
	for i in buf.size():
		buf[i] = tanh(buf[i] * gain)


## Fades the first `fade_in` and the last `fade_out` seconds in and out.
static func _fade(buf: PackedFloat32Array, fade_in: float, fade_out: float, rate: int) -> void:
	var count := buf.size()
	var head := mini(count, int(fade_in * rate))
	for i in head:
		var u := float(i) / head
		buf[i] *= u * u * (3.0 - 2.0 * u)
	var tail := mini(count, int(fade_out * rate))
	for i in tail:
		var u := float(i) / tail
		buf[count - 1 - i] *= u * u * (3.0 - 2.0 * u)


static func _peak(buf: PackedFloat32Array) -> float:
	var peak := 0.0
	for value in buf:
		peak = maxf(peak, absf(value))
	return peak


## Scales `buf` so that its loudest sample is `peak`.
static func _normalise(buf: PackedFloat32Array, peak: float) -> void:
	var loudest := _peak(buf)
	if loudest > 0.0:
		var gain := peak / loudest
		for i in buf.size():
			buf[i] *= gain


## Mixes the layer `src` into `dst` from sample `offset` on, scaled so that
## the loudest sample of the layer is `peak`.
static func _layer(dst: PackedFloat32Array, src: PackedFloat32Array, peak: float,
		offset := 0) -> void:
	var loudest := _peak(src)
	if loudest <= 0.0:
		return
	var gain := peak / loudest
	for i in mini(src.size(), dst.size() - offset):
		dst[offset + i] += src[i] * gain


## Mixes `src` into `dst` from sample `offset` on, `gain` times as loud. With
## `wrap`, what runs past the end of `dst` goes on at its start.
static func _mix(dst: PackedFloat32Array, src: PackedFloat32Array, gain: float, offset: int,
		wrap := false) -> void:
	var size := dst.size()
	var fitting := clampi(size - offset, 0, src.size())
	for i in fitting:
		dst[offset + i] += src[i] * gain
	if wrap:
		for i in range(fitting, src.size()):
			dst[i - fitting] += src[i] * gain


## Mixes `src` into `dst` from sample `offset` on, played `speed` times as
## fast (which also makes it that much higher) and `gain` times as loud. With
## `wrap`, what runs past the end of `dst` goes on at its start.
static func _mix_stretched(dst: PackedFloat32Array, src: PackedFloat32Array, gain: float,
		offset: int, speed: float, wrap := false) -> void:
	var size := dst.size()
	var count := int((src.size() - 1) / speed)
	if not wrap:
		count = mini(count, size - offset)
	var position := 0.0
	for i in count:
		var index := int(position)
		var between := position - index
		dst[(offset + i) % size] += (src[index] + (src[index + 1] - src[index]) * between) * gain
		position += speed


## Turns the first `count` samples of `buf` into a loop: the samples after
## them are faded into its start, so that its end runs on into its start
## without a step. `buf` has to be noise, for which this keeps the loudness
## even.
static func _loop(buf: PackedFloat32Array, count: int, rotate := true) -> PackedFloat32Array:
	var overlap := buf.size() - count
	var loop := buf.slice(0, count)
	for i in overlap:
		var u := (i + 0.5) / overlap
		loop[i] = buf[i] * sin(u * PI * 0.5) + buf[count + i] * cos(u * PI * 0.5)
	return _rotate_to_quiet_point(loop) if rotate else loop


## Starts a loop at the place within its first quarter of a second where it
## is closest to silence. A loop can be cut anywhere, and at a quiet place
## nothing is heard even if the player does not join the last sample to the
## first one perfectly.
static func _rotate_to_quiet_point(loop: PackedFloat32Array) -> PackedFloat32Array:
	var best := 2
	var quietest := INF
	for i in range(2, mini(loop.size() - 2, 4000)):
		var level := absf(loop[i - 2]) + absf(loop[i - 1]) + absf(loop[i]) + absf(loop[i + 1])
		if level < quietest:
			quietest = level
			best = i
	var turned := loop.slice(best)
	turned.append_array(loop.slice(0, best))
	return turned
