# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchAudio
extends Node
## What a match sounds like. The match scene hands it every event of the
## simulation (`handle_event`) and calls `update` once per frame. It reads the
## simulation and never changes it; the small differences in loudness and
## pitch from one sound to the next come from a random number generator of
## its own.
##
## The ball and the players are heard where they are on the pitch, so they
## pan and fade with the camera. The referee's whistle, the crowd and the
## ambience are not placed anywhere.
##
## Away from the scene tree (in the tests) it decides everything in the same
## way and only leaves out the playing itself.

## How many sounds can play at once on the pitch, and how many of the others
## (whistle, crowd, birds). When all are taken, a new sound replaces the
## quietest one if it is louder, and is dropped if not.
const PITCH_VOICES := 10
const FLAT_VOICES := 5
## The same sound does not start again within this many seconds, so that two
## events in the same instant do not play it twice.
const SAME_SOUND_GAP := 0.06
## Sounds that take longer than that before they may start again.
const LONGER_GAPS: Dictionary[StringName, float] = {
	SoundBank.NET: 0.5, SoundBank.FENCE: 0.15, SoundBank.POST: 0.1, SoundBank.BIN: 0.12, SoundBank.SLIDE: 0.2,
	SoundBank.WHISTLE_SHORT: 0.4, SoundBank.WHISTLE_LONG: 0.8,
	SoundBank.CROWD_CHEER: 2.0, SoundBank.CROWD_OOH: 1.2, SoundBank.CROWD_APPLAUSE: 1.5}
## A sound quieter than this is not worth a voice.
const QUIETEST := 0.03

## Distance from the camera in metres at which a sound on the pitch is as loud
## as it was made; further away it gets quieter.
const HEARING_DISTANCE := 20.0
## A kick has three sounds, chosen by the speed in m/s the ball leaves with:
## the soft one below MEDIUM_KICK_SPEED (a pass), the hard one from
## HARD_KICK_SPEED on (a shot), the medium one in between. Within each the
## kick gets louder and a little lower with the speed, so that the loudness
## rises evenly from the softest kick to the hardest.
const SOFTEST_KICK_SPEED := 5.0
const MEDIUM_KICK_SPEED := 11.0
const HARD_KICK_SPEED := 18.0
const HARDEST_KICK_SPEED := 27.0
## How loud each of the three sounds is at the lower end of its range.
const SOFT_KICK_GAIN := 0.6
const MEDIUM_KICK_GAIN := 0.75
const HARD_KICK_GAIN := 0.7
## Ball speeds at which the other sounds of the ball are at full loudness.
const LOUD_BOUNCE_SPEED := 7.0
const LOUD_BODY_SPEED := 20.0
const LOUD_FRAME_SPEED := 18.0
const LOUD_FENCE_SPEED := 20.0
const LOUD_NET_SPEED := 16.0
const LOUD_SAVE_SPEED := 22.0
## The speed of a sliding player at which the scrape is at full loudness.
const LOUD_SLIDE_SPEED := 8.0
## A ball slower than this does not make the net swish.
const NET_MIN_SPEED := 3.0
## The crossbar is the post played this much lower.
const CROSSBAR_PITCH := 0.84

## Loudness of what is always there, as factors of the sounds as made.
const TRAFFIC_GAIN := 0.4
const WIND_GAIN := 0.22
const CROWD_CALM_GAIN := 0.1
## This many people are as loud as a crowd gets.
const FULL_HOUSE := 900.0
const CROWD_EXCITED_GAIN := 0.4
const RAIN_GAIN := 0.26
## Snow swallows what is far away: so much is left of the streets and of the
## wind, and the wind sounds this much lower.
const UNDER_SNOW := 0.5
const WIND_IN_SNOW := 0.75
const BIRD_GAIN := 0.2
const WHISTLE_GAIN := 0.4
const CHEER_GAIN := 0.8
const OOH_GAIN := 0.55
const APPLAUSE_GAIN := 0.5
## Seconds between two birds.
const BIRD_PAUSE_MIN := 3.0
const BIRD_PAUSE_MAX := 11.0

## The crowd gets louder while the ball is within this distance of a goal
## line, up to NEAR_GOAL_EXCITEMENT of the way to a goal's cheer.
const EXCITING_DISTANCE := 12.0
const NEAR_GOAL_EXCITEMENT := 0.7
const SHOT_EXCITEMENT := 0.6
## How fast the excitement rises and dies down, per second.
const EXCITEMENT_RISE := 2.0
const EXCITEMENT_FALL := 0.3
## For this long after a shot the crowd reacts to what becomes of it.
const SHOT_SECONDS := 3.0
## A shot faster than this that is saved or hits the frame gets a reaction,
## which is at its loudest for a shot of FIERCE_SHOT_SPEED.
const HARD_SHOT_SPEED := 13.0
const FIERCE_SHOT_SPEED := 26.0
## A shot that goes out this close to the goal frame is a near miss.
const NEAR_MISS_MARGIN := 1.5

## No birds at night, nor in rain and snow.
var daytime := true
var weather := Weather.Kind.CLEAR
## How worked up the crowd is, from 0 (calm) to 1 (a goal).
var excitement := 0.0
## How loud the crowd is, from almost nothing to 1: a dozen people do not
## sound like nine hundred.
var crowd_size := 1.0
## How often each sound has been started, for tests and for tuning.
var started: Dictionary[StringName, int] = {}

var _bank := SoundBank.shared()
var _rng := RandomNumberGenerator.new()
var _pitch_voices: Array[AudioStreamPlayer3D] = []
var _flat_voices: Array[AudioStreamPlayer] = []
## Per voice: the time at which its sound ends, and how loud that sound is.
var _pitch_until := PackedFloat64Array()
var _pitch_gain := PackedFloat32Array()
var _flat_until := PackedFloat64Array()
var _flat_gain := PackedFloat32Array()
var _traffic := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
## There only while it rains.
var _rain: AudioStreamPlayer
var _crowd := AudioStreamPlayer.new()
## Seconds this node has been updated for.
var _time := 0.0
var _last_start: Dictionary[StringName, float] = {}
## Sounds that are to start a little later.
var _queue: Array[Dictionary] = []
## The match that is being followed, and what was last seen of it.
var _sim: MatchSim
var _bounces := 0
var _hits := 0
var _ball_velocity := Vector3.ZERO
var _restart_ready := false
var _since_shot := INF
var _next_bird := BIRD_PAUSE_MIN
var _gust := 0.7
var _gust_target := 0.7


func _init() -> void:
	_rng.seed = 27
	for i in PITCH_VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = AudioSettings.EFFECTS
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voice.unit_size = HEARING_DISTANCE
		voice.max_db = 0.0
		add_child(voice)
		_pitch_voices.append(voice)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_flat_voices.append(voice)
	_pitch_until.resize(PITCH_VOICES)
	_pitch_gain.resize(PITCH_VOICES)
	_flat_until.resize(FLAT_VOICES)
	_flat_gain.resize(FLAT_VOICES)
	_add_loop(_traffic, SoundBank.TRAFFIC_LOOP, AudioSettings.AMBIENCE, TRAFFIC_GAIN)
	_add_loop(_wind, SoundBank.WIND_LOOP, AudioSettings.AMBIENCE, WIND_GAIN * _gust)
	_add_loop(_crowd, SoundBank.CROWD_LOOP, AudioSettings.CROWD, CROWD_CALM_GAIN)


## The teams come out, and those who are there clap.
func welcome() -> void:
	_play_flat(SoundBank.CROWD_CHEER, AudioSettings.CROWD, APPLAUSE_GAIN)
	_play_flat(SoundBank.CROWD_APPLAUSE, AudioSettings.CROWD, APPLAUSE_GAIN, 1.0, 0.5)


## Lets the weather be heard: rain on the floor, or streets that are dull and
## far away under snow.
func set_weather(wanted: Weather.Kind) -> void:
	weather = wanted
	if _rain != null:
		_rain.queue_free()
		_rain = null
	if weather == Weather.Kind.RAIN:
		_rain = AudioStreamPlayer.new()
		_add_loop(_rain, SoundBank.RAIN_LOOP, AudioSettings.AMBIENCE, RAIN_GAIN)
	var snows := weather == Weather.Kind.SNOW
	_traffic.volume_db = linear_to_db(TRAFFIC_GAIN * (UNDER_SNOW if snows else 1.0))
	_wind.pitch_scale = WIND_IN_SNOW if snows else 1.0


## Makes the crowd as loud as so many people are.
func set_crowd(people: int) -> void:
	crowd_size = clampf(pow(people / FULL_HOUSE, 0.4), 0.05, 1.0)


## Plays what `event`, one entry of `sim.events`, sounds like. Call it once for
## every event, after the tick that produced it.
func handle_event(event: Dictionary, sim: MatchSim) -> void:
	_watch(sim)
	var ball := sim.ball.position
	var speed := sim.ball.velocity.length()
	# How hard the ball hit something: its speed before or after, whichever is more.
	var impact := maxf(speed, _ball_velocity.length())
	match event.get("type", &""):
		&"pass", &"clearance", &"slide_tackle":
			_play_kick(ball, speed)
		&"shot":
			_play_kick(ball, speed)
			_since_shot = 0.0
			excitement = maxf(excitement, SHOT_EXCITEMENT)
		&"release":
			if sim.pass_receiver >= 0:
				# Thrown to a team-mate: no more than hands on the ball.
				_play_at(SoundBank.CATCH, ball, 0.25, 1.3)
			else:
				_play_kick(ball, speed)
		&"tackle":
			_play_at(SoundBank.TACKLE, ball, 0.7)
		&"beaten":
			_play_at(SoundBank.TACKLE, _player_position(sim, event["player"]), 0.35, 1.2)
		&"deflection", &"block":
			_play_at(SoundBank.BALL_BODY, ball, _loudness(impact, LOUD_BODY_SPEED))
		&"hit":
			_play_hit(event["tag"], ball, impact, sim.pitch)
		&"catch":
			_play_at(SoundBank.CATCH, ball, _loudness(impact, LOUD_SAVE_SPEED))
			if _is_shot_on_its_way() and impact > HARD_SHOT_SPEED:
				_play_flat(SoundBank.CROWD_APPLAUSE, AudioSettings.CROWD,
						APPLAUSE_GAIN * _reaction(impact), 1.0, 0.3)
		&"parry":
			_play_at(SoundBank.PARRY, ball, _loudness(impact, LOUD_SAVE_SPEED))
			if _is_shot_on_its_way() and impact > HARD_SHOT_SPEED:
				_play_flat(SoundBank.CROWD_OOH, AudioSettings.CROWD, OOH_GAIN * _reaction(impact),
						1.0, 0.1)
		&"slide":
			var p := sim.players[event["player"]]
			_play_at(SoundBank.SLIDE, _player_position(sim, p.id),
					_loudness(p.slide_speed, LOUD_SLIDE_SPEED))
		&"knock_down":
			_play_at(SoundBank.FALL, _player_position(sim, event["player"]), 0.9)
		&"foul":
			var penalty: bool = event["restart"] == MatchSim.Restart.PENALTY
			_play_whistle(SoundBank.WHISTLE_LONG if penalty else SoundBank.WHISTLE_SHORT, 1.0)
		&"card":
			if event["red"]:
				_play_flat(SoundBank.CROWD_OOH, AudioSettings.CROWD, OOH_GAIN, 0.95, 0.4)
		&"goal":
			excitement = 1.0
			_since_shot = INF
			var own_goal: bool = event["own_goal"]
			_play_flat(SoundBank.CROWD_OOH if own_goal else SoundBank.CROWD_CHEER,
					AudioSettings.CROWD, OOH_GAIN if own_goal else CHEER_GAIN)
			_play_whistle(SoundBank.WHISTLE_LONG, 0.9, 0.5)
		&"out":
			_play_whistle(SoundBank.WHISTLE_SHORT, 0.6)
			if _is_shot_on_its_way() and event["restart"] != MatchSim.Restart.KICK_IN \
					and _is_near_goal_frame(sim):
				_play_flat(SoundBank.CROWD_OOH, AudioSettings.CROWD, OOH_GAIN)
			_since_shot = INF
		&"half_time", &"extra_time", &"shootout":
			_play_whistle(SoundBank.WHISTLE_DOUBLE, 1.0)
			_play_flat(SoundBank.CROWD_APPLAUSE, AudioSettings.CROWD, APPLAUSE_GAIN, 1.0, 1.0)
		&"shootout_kick":
			# A penalty of a shoot-out is no goal of the match, but it is cheered.
			var scored: bool = event["scored"]
			excitement = 1.0 if scored else SHOT_EXCITEMENT
			_since_shot = INF
			_play_flat(SoundBank.CROWD_CHEER if scored else SoundBank.CROWD_OOH,
					AudioSettings.CROWD, CHEER_GAIN if scored else OOH_GAIN)
		&"full_time":
			_play_whistle(SoundBank.WHISTLE_TRIPLE, 1.0)
			_play_flat(SoundBank.CROWD_APPLAUSE, AudioSettings.CROWD, APPLAUSE_GAIN, 1.0, 1.6)


## Call once per frame: plays what has no event (the ball bouncing and going
## into the net, the whistle before a kick-off, a free kick or a penalty) and
## keeps the crowd and the ambience going.
func update(sim: MatchSim, delta: float) -> void:
	_watch(sim)
	_time += delta
	_since_shot += delta
	_play_queued()
	_follow_ball(sim)
	_follow_referee(sim)
	_follow_crowd(sim, delta)
	_follow_ambience(delta)


## Number of sounds playing right now, without the loops.
func playing_count() -> int:
	var count := 0
	for until in _pitch_until:
		if until > _time:
			count += 1
	for until in _flat_until:
		if until > _time:
			count += 1
	return count


## Number of times `sound` has been started.
func started_count(sound: StringName) -> int:
	return started.get(sound, 0)


# --- following the match ------------------------------------------------------

## Starts following `sim` if it is another match than before. What that match
## has done so far makes no sound.
func _watch(sim: MatchSim) -> void:
	if sim == _sim:
		return
	_sim = sim
	_bounces = sim.ball.bounce_count
	_hits = sim.ball.hit_count
	_ball_velocity = sim.ball.velocity
	_restart_ready = sim.phase == MatchSim.Phase.RESTART and sim.restart_ready
	_since_shot = INF
	excitement = 0.0
	_queue.clear()


## Bounces and the net have no event: they show in the ball's counters.
func _follow_ball(sim: MatchSim) -> void:
	var ball := sim.ball
	if ball.bounce_count != _bounces:
		_bounces = ball.bounce_count
		# How fast it came down: as last seen, or worked back from how it leaves.
		var landing := maxf(-_ball_velocity.y, ball.velocity.y / sim.pitch.surface.restitution)
		_play_at(SoundBank.BOUNCE, ball.position, _loudness(landing, LOUD_BOUNCE_SPEED),
				lerpf(1.1, 0.92, clampf(landing / LOUD_BOUNCE_SPEED, 0.0, 1.0)))
	if ball.hit_count != _hits:
		_hits = ball.hit_count
		var speed := maxf(ball.velocity.length(), _ball_velocity.length())
		if ball.last_hit_tag == &"net" and speed > NET_MIN_SPEED:
			_play_at(SoundBank.NET, ball.position, _loudness(speed, LOUD_NET_SPEED))
	_ball_velocity = ball.velocity


## The referee whistles when a kick-off, a free kick or a penalty may be taken.
func _follow_referee(sim: MatchSim) -> void:
	var ready := sim.phase == MatchSim.Phase.RESTART and sim.restart_ready
	if ready and not _restart_ready:
		var type := sim.restart_type
		if type == MatchSim.Restart.KICK_OFF or type == MatchSim.Restart.FREE_KICK \
				or type == MatchSim.Restart.PENALTY:
			_play_whistle(SoundBank.WHISTLE_SHORT, 1.0)
	_restart_ready = ready


## The crowd gets louder as the ball comes near a goal, quickly, and calms
## down again slowly.
func _follow_crowd(sim: MatchSim, delta: float) -> void:
	var target := 0.0
	if sim.phase == MatchSim.Phase.IN_PLAY:
		var ball := sim.ball.position
		var near := 1.0 - (sim.pitch.half_length - absf(ball.x)) / EXCITING_DISTANCE
		var central := 1.0 - absf(ball.z) / (sim.pitch.half_width * 1.5)
		target = clampf(near, 0.0, 1.0) * clampf(central, 0.0, 1.0) * NEAR_GOAL_EXCITEMENT
	var rate := EXCITEMENT_RISE if target > excitement else EXCITEMENT_FALL
	excitement = move_toward(excitement, target, rate * delta)
	_crowd.volume_db = linear_to_db(lerpf(CROWD_CALM_GAIN, CROWD_EXCITED_GAIN, excitement)
			* crowd_size)
	_crowd.pitch_scale = lerpf(1.0, 1.06, excitement)


## The wind comes and goes, and now and then a bird sings.
func _follow_ambience(delta: float) -> void:
	if is_equal_approx(_gust, _gust_target):
		_gust_target = _rng.randf_range(0.35, 1.0)
	_gust = move_toward(_gust, _gust_target, 0.12 * delta)
	_wind.volume_db = linear_to_db(WIND_GAIN * _gust
			* (UNDER_SNOW if weather == Weather.Kind.SNOW else 1.0))
	_next_bird -= delta
	if _next_bird <= 0.0:
		_next_bird = _rng.randf_range(BIRD_PAUSE_MIN, BIRD_PAUSE_MAX)
		if daytime and weather == Weather.Kind.CLEAR:
			_play_flat(SoundBank.BIRDS[_rng.randi() % SoundBank.BIRDS.size()],
					AudioSettings.AMBIENCE, BIRD_GAIN * _rng.randf_range(0.4, 1.0),
					_rng.randf_range(0.9, 1.15))


func _is_shot_on_its_way() -> bool:
	return _since_shot < SHOT_SECONDS


## True if the ball is no further than NEAR_MISS_MARGIN from the mouth of a
## goal, to the side or above.
func _is_near_goal_frame(sim: MatchSim) -> bool:
	var ball := sim.ball.position
	return absf(ball.z) < sim.pitch.goal_half_width + NEAR_MISS_MARGIN \
			and ball.y < sim.pitch.goal_height + NEAR_MISS_MARGIN


func _player_position(sim: MatchSim, id: int) -> Vector3:
	return sim.players[id].position + Vector3(0.0, 0.5, 0.0)


# --- playing --------------------------------------------------------------------

## A kick, by the speed the ball leaves with (see MEDIUM_KICK_SPEED).
func _play_kick(where: Vector3, speed: float) -> void:
	var sound := SoundBank.KICK_SOFT
	var quietest := SOFT_KICK_GAIN
	var from := SOFTEST_KICK_SPEED
	var to := MEDIUM_KICK_SPEED
	if speed >= HARD_KICK_SPEED:
		sound = SoundBank.KICK_HARD
		quietest = HARD_KICK_GAIN
		from = HARD_KICK_SPEED
		to = HARDEST_KICK_SPEED
	elif speed >= MEDIUM_KICK_SPEED:
		sound = SoundBank.KICK_MEDIUM
		quietest = MEDIUM_KICK_GAIN
		from = MEDIUM_KICK_SPEED
		to = HARD_KICK_SPEED
	var within := clampf(inverse_lerp(from, to, speed), 0.0, 1.0)
	_play_at(sound, where, lerpf(quietest, 1.0, within), lerpf(1.05, 0.96, within))


## The ball against something that does not move.
func _play_hit(tag: StringName, where: Vector3, speed: float, pitch: Pitch) -> void:
	match tag:
		&"post", &"crossbar":
			_play_at(SoundBank.TIMBER if pitch.wooden else SoundBank.POST, where,
					_loudness(speed, LOUD_FRAME_SPEED),
					CROSSBAR_PITCH if tag == &"crossbar" else 1.0)
			if _is_shot_on_its_way() and speed > HARD_SHOT_SPEED:
				_play_flat(SoundBank.CROWD_OOH, AudioSettings.CROWD, OOH_GAIN * _reaction(speed),
						1.0, 0.15)
		&"bin":
			_play_at(SoundBank.BIN, where, _loudness(speed, LOUD_FRAME_SPEED))
			if _is_shot_on_its_way() and speed > HARD_SHOT_SPEED:
				_play_flat(SoundBank.CROWD_OOH, AudioSettings.CROWD, OOH_GAIN * _reaction(speed),
						1.0, 0.15)
		&"wall":
			_play_at(SoundBank.BALL_BODY, where, _loudness(speed, LOUD_FENCE_SPEED))
		&"fence":
			_play_at(SoundBank.TIMBER if pitch.fence_height < 1.0 else SoundBank.FENCE, where,
					_loudness(speed, LOUD_FENCE_SPEED))
		&"body":
			_play_at(SoundBank.BALL_BODY, where, _loudness(speed, LOUD_BODY_SPEED))


func _play_whistle(sound: StringName, gain: float, delay := 0.0) -> void:
	_play_flat(sound, AudioSettings.EFFECTS, WHISTLE_GAIN * gain, _rng.randf_range(0.98, 1.02),
			delay)


## How much the crowd makes of a shot of that speed that did not go in, from
## 0.5 to 1.
func _reaction(speed: float) -> float:
	var fierce := inverse_lerp(HARD_SHOT_SPEED, FIERCE_SHOT_SPEED, speed)
	return lerpf(0.5, 1.0, clampf(fierce, 0.0, 1.0))


## From how fast something happened to how loud it is: full loudness at the
## speed `loud` and above.
func _loudness(speed: float, loud: float) -> float:
	return clampf(speed / loud, 0.12, 1.0)


## Plays `sound` at a place on the pitch, `gain` times as loud and `pitch`
## times as high as it was made, both varied a little.
func _play_at(sound: StringName, where: Vector3, gain: float, pitch := 1.0) -> void:
	gain *= _rng.randf_range(0.85, 1.0)
	pitch *= _rng.randf_range(0.96, 1.04)
	var index := _take_voice(sound, gain, pitch, _pitch_until, _pitch_gain)
	if index < 0 or not is_inside_tree():
		return
	var voice := _pitch_voices[index]
	voice.stream = _bank.stream(sound)
	voice.position = where
	voice.volume_db = linear_to_db(gain)
	voice.pitch_scale = pitch
	voice.play()


## Plays `sound` without a place, on the audio bus `bus`, after `delay` seconds.
func _play_flat(sound: StringName, bus: StringName, gain: float, pitch := 1.0,
		delay := 0.0) -> void:
	if delay > 0.0:
		_queue.append({"at": _time + delay, "sound": sound, "bus": bus, "gain": gain,
				"pitch": pitch})
		return
	if bus == AudioSettings.CROWD:
		gain *= crowd_size
	var index := _take_voice(sound, gain, pitch, _flat_until, _flat_gain)
	if index < 0 or not is_inside_tree():
		return
	var voice := _flat_voices[index]
	voice.stream = _bank.stream(sound)
	voice.bus = bus
	voice.volume_db = linear_to_db(gain)
	voice.pitch_scale = pitch
	voice.play()


func _play_queued() -> void:
	var waiting: Array[Dictionary] = []
	for entry in _queue:
		if entry["at"] > _time:
			waiting.append(entry)
		else:
			_play_flat(entry["sound"], entry["bus"], entry["gain"], entry["pitch"])
	_queue = waiting


## Finds a voice for `sound` and notes how long and how loud it will be busy.
## Returns its number, or -1 if the sound is not to be played: it is too
## quiet, it has only just been started, or all voices are busy with louder
## sounds.
func _take_voice(sound: StringName, gain: float, pitch: float, until: PackedFloat64Array,
		gains: PackedFloat32Array) -> int:
	if gain < QUIETEST:
		return -1
	var gap: float = LONGER_GAPS.get(sound, SAME_SOUND_GAP)
	var last: float = _last_start.get(sound, -INF)
	if _time - last < gap:
		return -1
	var index := -1
	for i in until.size():
		if until[i] <= _time:
			index = i
			break
		if gains[i] < gain and (index < 0 or gains[i] < gains[index]):
			index = i
	if index < 0:
		return -1
	until[index] = _time + _bank.stream(sound).get_length() / pitch
	gains[index] = gain
	_last_start[sound] = _time
	started[sound] = started_count(sound) + 1
	return index


func _add_loop(player: AudioStreamPlayer, sound: StringName, bus: StringName,
		gain: float) -> void:
	player.stream = _bank.stream(sound)
	player.bus = bus
	player.volume_db = linear_to_db(gain)
	player.autoplay = true
	add_child(player)
