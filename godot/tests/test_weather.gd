# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The weather: when a season has which, by day and late, what it does to the
## ball and to the players, and how a match shows it and clears it up again.

const MATCH_SCENE := "res://match/match_scene.gd"
const OWN := "canalside-otters"
const C := Weather.Kind.CLEAR
const R := Weather.Kind.RAIN
const S := Weather.Kind.SNOW
## The fourteen rounds of the leagues, as they were asked for.
const ROUNDS: Array[int] = [C, C, C, C, R, R, R, S, S, R, C, C, C, C]
const ALL_TIMES: Array[GroundData.Daytime] = [GroundData.Daytime.DAY,
		GroundData.Daytime.EVENING, GroundData.Daytime.NIGHT]


func _season(number := 1) -> Season:
	var season := Season.create(TeamDatabase.built_in_teams(), OWN, 7)
	season.number = number
	return season


# --- the season ---------------------------------------------------------------

func test_the_weather_follows_the_season() -> void:
	for number in [1, 2, 9]:
		var season := _season(number)
		var found: Array[int] = []
		for matchday in season.matchday_count():
			if not season.is_cup_day(matchday):
				found.append(season.weather_on(matchday))
		check(found == ROUNDS, "season %d: four fine rounds, three of rain, two of snow, " % number
				+ "one of rain, four fine ones (%s)" % [found])


func test_a_day_of_the_cup_has_the_weather_of_the_next_round() -> void:
	var season := _season()
	var cup_days := 0
	for matchday in season.matchday_count():
		if not season.is_cup_day(matchday):
			continue
		cup_days += 1
		var next := matchday + 1
		while season.is_cup_day(next):
			next += 1
		check(int(season.weather_on(matchday)) == ROUNDS[season.round_of_matchday(next)],
				"matchday %d is like the round after it" % matchday)
	check(cup_days == 5, "all days of the cup were looked at (%d)" % cup_days)
	for nowhere: int in [-1, 99]:
		check(season.weather_on(nowhere) == C, "matchday %d, which there is not, is fine" % nowhere)


func test_every_spell_has_matches_by_day_and_late_ones() -> void:
	var spells: Array = [[0, 1, 2, 3], [4, 5, 6], [7, 8], [10, 11, 12, 13]]
	var tenth := {}
	var evenings := 0
	var nights := 0
	for number in range(1, 7):
		var season := _season(number)
		var times: Array[int] = []
		for matchday in season.matchday_count():
			var time := season.time_on(matchday, ALL_TIMES)
			evenings += int(time == GroundData.Daytime.EVENING)
			nights += int(time == GroundData.Daytime.NIGHT)
			check((time == GroundData.Daytime.DAY) != season.is_late(matchday),
					"late is late, day is day")
			if not season.is_cup_day(matchday):
				times.append(time)
		for spell: Array in spells:
			var days := 0
			for round_index: int in spell:
				days += int(times[round_index] == GroundData.Daytime.DAY)
			check(days > 0 and days < spell.size(), "season %d, from round %d on: %d of %d by day"
					% [number, spell[0] + 1, days, spell.size()])
		tenth[times[9] == GroundData.Daytime.DAY] = true
	check(tenth.size() == 2, "the single round of rain is by day in one season, late in the next")
	check(evenings > 0 and nights > evenings, "some late matches are in the evening, more at "
			+ "night (%d, %d)" % [evenings, nights])


func test_it_is_only_played_late_where_there_is_light() -> void:
	var home := HomeGround.new()
	for lights in 7:
		home.steps[HomeGround.Part.FLOODLIGHTS] = lights
		var possible := home.times()
		check(possible.has(GroundData.Daytime.EVENING) == (lights >= GroundData.EVENING_NEEDS)
				and possible.has(GroundData.Daytime.NIGHT) == (lights >= GroundData.NIGHT_NEEDS),
				"what %d lights allow: %s" % [lights, possible])
		var found := {}
		for number in range(1, 7):
			var season := _season(number)
			for matchday in season.matchday_count():
				found[season.time_on(matchday, possible)] = true
		check(found.size() == possible.size(), "%d lights: played at all of these times" % lights)
		for time: int in found:
			check(possible.has(time), "and at no other (%d)" % time)
	for ground in GroundDatabase.built_in_grounds():
		var possible := ground.times()
		check(possible.has(GroundData.Daytime.DAY), "%s can be played at by day" % ground.name)
		var lit := ground.masts or ground.lights >= GroundData.NIGHT_NEEDS \
				or ground.time_of_day == GroundData.Daytime.NIGHT
		check(possible.has(GroundData.Daytime.NIGHT) == lit,
				"%s at night only if it is lit" % ground.name)


func test_a_match_of_the_season_gets_its_weather_and_its_time() -> void:
	var session := SeasonSession.new(_season())
	var season := session.season
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	while not season.is_over():
		var before := season.rng.state
		var setup := session.make_setup()
		check(season.rng.state == before, "asking for the match draws nothing from the season")
		if setup != null:
			seen[int(setup.weather)] = true
			check(setup.weather == season.weather_on(season.day), "the match has the weather")
			check(setup.place(Ui.grounds()).times().has(setup.time_of_day),
					"and a time its ground allows (%d)" % setup.time_of_day)
			var again := session.make_setup()
			check(again.weather == setup.weather and again.time_of_day == setup.time_of_day,
					"and has both again when it is asked for again")
			season.record_result(QuickMatch.play(setup.teams[0], setup.teams[1], rng))
		season.finish_matchday()
	check(seen.size() == 3, "a season sees all three kinds (%s)" % [seen.keys()])


func test_a_saved_season_keeps_its_weather() -> void:
	var season := _season(4)
	var saved := season.to_dict()
	check(not JSON.stringify(saved).contains("weather"), "nothing about it is saved")
	var read: Variant = JSON.parse_string(JSON.stringify(saved))
	var again := Season.from_dict(read, TeamDatabase.new())
	check(again != null, "the season can be read")
	for matchday in season.matchday_count():
		check(again.weather_on(matchday) == season.weather_on(matchday)
				and again.is_late(matchday) == season.is_late(matchday),
				"matchday %d is as it was" % matchday)


func test_other_matches_are_played_in_fine_weather() -> void:
	var teams := TeamDatabase.new()
	check(MatchSetup.new(teams.teams[0], teams.teams[1]).weather == C, "a match has fine weather")
	check(MatchSetup.friendly(teams).weather == C, "a friendly too")


func test_weather_and_time_are_said_in_words() -> void:
	check(Weather.describe(R, GroundData.Daytime.NIGHT) == "Rain, night match", "rain at night")
	check(Weather.describe(C, GroundData.Daytime.DAY) == "Fine, day match", "a fine day")
	check(Weather.describe(S, GroundData.Daytime.EVENING) == "Snow, evening match", "snow")
	check(Weather.KEYS.size() == Weather.Kind.size()
			and Weather.NAMES.size() == Weather.Kind.size()
			and Weather.MATCH_NAMES.size() == GroundData.TIME_KEYS.size(),
			"there is a word for all of them")
	for kind: int in Weather.Kind.values():
		check(int(Weather.from_name(Weather.KEYS[kind])) == kind, "%s is read" % Weather.KEYS[kind])
	check(Weather.from_name("hail") == C, "anything else is fine")
	var hub := SeasonHubScreen.new()
	hub.session = SeasonSession.new(_season())
	hub.ensure_built()
	var setup := hub.session.make_setup()
	check(hub.next_about.text.contains(Weather.in_words(setup.weather, setup.time_of_day)),
			"the hub says it (%s)" % hub.next_about.text)
	hub.free()
	var calendar := SeasonCalendar.new()
	calendar.show_season(_season())
	var words: Array[String] = []
	for day in calendar.days:
		if not day["cup"]:
			words.append(day["weather"])
	check(words.count("Rain") == 4 and words.count("Snow") == 2 and words.count("") == 8,
			"the calendar says when it rains and snows (%s)" % [words])
	calendar.free()


# --- play ---------------------------------------------------------------------

func test_fine_weather_changes_nothing() -> void:
	for surface: Surface in [Surface.grass(), Surface.earth(), Surface.asphalt()]:
		check(surface.in_weather(C) == surface and surface.footing == 1.0,
				"%s stays what it is" % surface.name)
	var one := MatchSim.new(12)
	var other := MatchSim.new(12)
	other.pitch.surface = other.pitch.surface.in_weather(C)
	for tick in 1200:
		one.tick()
		other.tick()
	check(NetChecksum.of(one) == NetChecksum.of(other), "and so does a match")


## How far a ball rolls that starts at 8 m/s.
func _roll(surface: Surface) -> float:
	var pitch := Pitch.new()
	pitch.half_length = 200.0
	pitch.surface = surface
	pitch.rebuild_colliders()
	var ball := Ball.new()
	ball.place(Vector3(-15.0, 0.0, 0.0))
	ball.velocity = Vector3(8.0, 0.0, 0.0)
	ball.spin = Ball.rolling_spin(ball.velocity)
	for tick in 1200:
		ball.step(MatchSim.DT, pitch)
	return ball.position.x + 15.0


## How long a player needs from a stand to 6 m/s and back to a stand.
func _run_and_stop(footing: float) -> int:
	var p := PlayerSim.new()
	p.velocity = Vector3.ZERO
	var ticks := 0
	p.command.move = Vector3.RIGHT
	p.command.sprint = true
	while p.velocity.length() < 6.0 and ticks < 600:
		p.step(MatchSim.DT, footing)
		ticks += 1
	p.command.move = Vector3.ZERO
	while p.velocity.length() > 0.2 and ticks < 1200:
		p.step(MatchSim.DT, footing)
		ticks += 1
	return ticks


func test_the_floor_is_another_one_in_rain_and_snow() -> void:
	for dry: Surface in [Surface.grass(), Surface.asphalt(), Surface.earth(),
			Surface.levelled_earth(), Surface.packed_earth(), Surface.patched_asphalt()]:
		var wet := dry.in_weather(R)
		var white := dry.in_weather(S)
		check(wet.bumps == dry.bumps and white.bumps == dry.bumps, "%s keeps its bumps" % dry.name)
		check(wet.friction < dry.friction and white.friction < dry.friction,
				"the ball skids on it, wet or white")
		check(wet.restitution < dry.restitution and white.restitution < wet.restitution,
				"it bounces lower, and lowest in snow")
		check(white.footing < wet.footing and wet.footing < 1.0,
				"nobody stands on it as well as on a dry one")
		check((_roll(wet) < _roll(dry)) == dry.is_soft,
				"%s: a ball rolls further on a wet floor, but not in mud (%.1f m, dry %.1f m)"
				% [dry.name, _roll(wet), _roll(dry)])
		check(_roll(white) < _roll(dry) * 0.92, "and clearly less far in snow (%.1f m)"
				% _roll(white))
	var dry_ticks := _run_and_stop(1.0)
	check(_run_and_stop(0.92) > dry_ticks and _run_and_stop(0.85) > _run_and_stop(0.92),
			"starting and stopping takes longer (%d, %d, %d ticks)" % [dry_ticks,
			_run_and_stop(0.92), _run_and_stop(0.85)])


func test_a_match_is_played_on_the_floor_its_weather_makes() -> void:
	var teams := TeamDatabase.new()
	var ticks := {}
	for kind: Weather.Kind in [C, R, S]:
		var setup := MatchSetup.new(teams.teams[0], teams.teams[1])
		setup.weather = kind
		setup.seed_value = 3
		var plain := setup.create_sim()
		check(plain.pitch.surface.name == ["grass", "wet_grass", "snow_on_grass"][kind],
				"without a ground too (%s)" % plain.pitch.surface.name)
		setup.ground = GroundDatabase.new().find(GroundDatabase.LOT_ID)
		var one := setup.create_sim()
		var other := setup.create_sim()
		check((one.pitch.surface.footing < 1.0) == (kind != C), "the ground has its weather")
		for tick in 600:
			one.tick()
			other.tick()
		check(NetChecksum.of(one) == NetChecksum.of(other), "it comes out the same every time")
		ticks[NetChecksum.of(one)] = true
	check(ticks.size() == 3, "and not as in another weather")


# --- a match on the screen ----------------------------------------------------

## A match scene that is not in the tree, with the parts the weather changes.
func _scene(ground: GroundData, weather: Weather.Kind, time: int) -> Node:
	var setup := MatchSetup.friendly(TeamDatabase.new())
	setup.ground = ground
	setup.weather = weather
	setup.time_of_day = time
	var scene: Node = load(MATCH_SCENE).new()
	scene.setup = setup
	scene._ground = ground
	scene._time_of_day = time
	scene.sim = setup.create_sim()
	for part: Node in [scene._ball_view, scene._camera, scene._hud, scene._lighting,
			scene._stadium, scene._audio, scene._pitch_view, scene._stands, scene._spectators,
			scene._scoreboard, scene._floodlights, scene._weather_view, scene._referee]:
		scene.add_child(part)
	scene._stadium.build(scene.sim.pitch, ground)
	scene._pitch_view.build(scene.sim.pitch, ground)
	scene._take_weather()
	scene.set_time_of_day(time)
	return scene


func test_every_ground_is_shown_in_every_weather() -> void:
	var grounds := GroundDatabase.built_in_grounds()
	var home := HomeGround.new()
	grounds.append(home.ground())
	for part in HomeGround.PARTS.size():
		home.steps[part] = HomeGround.step_count(part as HomeGround.Part)
	grounds.append(home.ground())
	var time := 0
	for ground in grounds:
		for kind: Weather.Kind in [R, S]:
			# By day, in the evening and at night in turn.
			time = (time + 1) % 3
			var what := "%s, %s" % [ground.name, Weather.describe(kind, time)]
			var lighting := MatchLighting.new()
			lighting.weather = kind
			lighting.show_ground(ground, time)
			var stadium := StadiumView.new()
			stadium.set_weather(kind)
			var pitch := Pitch.new()
			ground.lay_out(pitch, kind)
			stadium.build(pitch, ground)
			var view := WeatherView.new()
			view.show_weather(kind, ground, lighting.cloud_light(), stadium.shelter)
			check(view.get_child_count() == (WeatherView.RAIN.size() + 1 if kind == R
					else WeatherView.SNOW.size()), "%s: something falls" % what)
			check(WeatherView.told["wetness"] == float(kind == R)
					and WeatherView.told["snow"] == float(kind == S)
					and WeatherView.told["cloud_light"] == lighting.cloud_light(),
					"%s: the shaders know (%s)" % [what, WeatherView.told])
			check((lighting.cloud_light() > 1.5) == (time != GroundData.Daytime.NIGHT),
					"%s: under clouds the light comes from all of the sky (%.1f)" % [what,
					lighting.cloud_light()])
			var dry := WeatherView.dry_places(ground, stadium.shelter)
			check(dry.size() <= WeatherView.MOST_DRY, "%s: %d dry places are not too many" % [what,
					dry.size()])
			for place in dry:
				check(not place.has_point(Vector3(0.0, 0.1, 0.0)) or stadium.shelter == place,
						"%s: no roof of a stand reaches over the pitch" % what)
			view._exit_tree()
			for thing: Node in [view, stadium, lighting]:
				thing.free()
	_check_clear("after all of them")


func _check_clear(when: String) -> void:
	check(WeatherView.told == {"wetness": 0.0, "snow": 0.0, "cloud_light": 1.0},
			"%s it is fine again for every shader (%s)" % [when, WeatherView.told])


func test_the_weather_goes_with_the_match() -> void:
	var ground := GroundDatabase.new().find(GroundDatabase.LOT_ID)
	var snowy := WeatherView.new()
	snowy.show_weather(S, ground, 0.8)
	check(WeatherView.told["snow"] == 1.0, "it snows")
	# The scene of the next match may be there before the old one is gone.
	var rainy := WeatherView.new()
	rainy.show_weather(R, ground, 0.8)
	snowy._exit_tree()
	check(WeatherView.told["wetness"] == 1.0 and WeatherView.told["snow"] == 0.0,
			"the end of one match does not end the rain of the next")
	rainy._exit_tree()
	_check_clear("when the last one leaves")
	var fine := WeatherView.new()
	fine.show_weather(C, ground, 0.8)
	check(fine.get_child_count() == 0, "nothing falls in fine weather")
	_check_clear("in a fine match")
	fine._exit_tree()
	for key in ["wetness", "snow", "cloud_light"]:
		var known: Variant = ProjectSettings.get_setting("shader_globals/" + key)
		check(known is Dictionary and known["value"] == float(key == "cloud_light"),
				"the game starts with %s for fine weather" % key)
	for view: Node in [snowy, rainy, fine]:
		view.free()


func test_a_match_scene_tells_everything_what_the_weather_is() -> void:
	var ground := GroundDatabase.new().find(GroundDatabase.LOT_ID)
	for kind: Weather.Kind in [R, S, C]:
		var scene := _scene(ground, kind, GroundData.Daytime.DAY)
		check(scene._weather_view.weather == kind and scene._lighting.weather == kind
				and scene._audio.weather == kind, "%s: view, light and sound"
				% Weather.NAMES[kind])
		var colour: Color = scene._ball_view._leather.albedo_color
		check((colour == BallView.WINTER_BALL) == (kind == S),
				"the ball is orange in snow and only there")
		check((scene._audio._rain != null) == (kind == R), "rain is heard while it falls")
		check(scene._weather_text() == Weather.describe(kind, GroundData.Daytime.DAY),
				"and it is said before the kick-off (%s)" % scene._weather_text())
		scene._weather_view._exit_tree()
		scene.free()
	_check_clear("afterwards")


func test_snow_dulls_the_streets_and_birds_keep_quiet() -> void:
	var audio := MatchAudio.new()
	var fine := audio._traffic.volume_db
	audio.set_weather(S)
	check(audio._traffic.volume_db < fine - 3.0 and audio._wind.pitch_scale < 1.0,
			"streets and wind are duller in snow")
	audio.set_weather(C)
	check(audio._traffic.volume_db == fine and audio._wind.pitch_scale == 1.0, "and not after it")
	var sim := MatchSim.new(3)
	var birds := func() -> int:
		var count := 0
		for bird in SoundBank.BIRDS:
			count += audio.started_count(bird)
		return count
	audio.set_weather(R)
	for second in 60:
		audio.update(sim, 1.0)
	check(birds.call() == 0, "no bird sings in the rain")
	audio.set_weather(C)
	for second in 60:
		audio.update(sim, 1.0)
	check(birds.call() > 0, "but they do on a fine day")
	audio.free()
