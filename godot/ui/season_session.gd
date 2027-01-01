# SPDX-License-Identifier: GPL-2.0-or-later
class_name SeasonSession
extends RefCounted
## A season as somebody plays it through the screens: the season, how long a
## half lasts in its matches, and whom to tell when it changes and when it is
## over. The screens of a season show one of these and do everything through
## it; they know nothing of where the season is kept.
##
## Whoever owns a season makes a session for it and opens the hub:
##
##   var session := SeasonSession.new(season)
##   session.on_changed = func(season: Season) -> String: return save(season)
##   session.on_over = func(season: Season) -> Season: return the_next_one(season)
##   session.open()
##
## The session outlives the scenes: it is still there when the game comes
## back from a match on the pitch.

## The session the hub shows when it is opened as a scene.
static var current: SeasonSession

var season: Season
## Real seconds of play per half in the matches on the pitch.
var half_seconds := 150.0
## How well the computer plays the other team: a level of MatchSetup.
var level := 2
## Called with the season whenever it has changed: after every matchday, and
## when a new season has begun. The place to save it. It may return a
## sentence that says what went wrong, which the hub then shows.
var on_changed := Callable()
## What went wrong when the season was saved last, or "".
var problem := ""
## Called with the season that is over when the person goes on. Returns the
## season that follows, or null if there is none. Without it, the season
## makes the next one itself.
var on_over := Callable()
## Where the hub leads back to.
var exit_scene := Ui.START
## The match that has been started on the pitch and whose result is not in.
var pending: MatchSetup
## The match of the person's team on the matchday that was played last, and
## what became of it; null if it had none.
var last_setup: MatchSetup
var last_result: MatchResult
## True if that match was given up, or was given a quick result.
var last_given_up := false
var last_quick := false


func _init(shown: Season = null) -> void:
	season = shown


## Shows this session in the hub.
func open() -> void:
	current = self
	Ui.go(Ui.SEASON_HUB)


## The match the person's team has to play next, as it will be played, or
## null if there is none.
func make_setup() -> MatchSetup:
	var setup := season.next_setup("p1")
	if setup != null:
		setup.time_of_day = season.time_on(season.day, setup.place(Ui.grounds()).times())
		setup.half_seconds = half_seconds
		for team in 2:
			if not setup.is_human(team):
				setup.levels[team] = level
	return setup


## Makes the person's team play in another formation from now on.
func take_formation(kind: Formation.Kind) -> void:
	season.take_formation(season.own_id, kind)
	save()


## Starts the next match of the person's team on the pitch. The game comes
## back to the hub, which then calls collect().
func play() -> bool:
	var setup := make_setup()
	if setup == null:
		return false
	pending = setup
	current = self
	var game := Ui.game()
	if game != null:
		game.result = null
	Ui.play_match(setup, Ui.SEASON_HUB, false)
	return true


## Looks at what became of the match that was started on the pitch: takes
## its result if it was played to the end, counts it as lost if it was given
## up, and plays the rest of the matchday. Returns the result that was
## recorded, or null if there was none: then the season stands where it stood.
func collect() -> MatchResult:
	if pending == null:
		return null
	var setup := pending
	pending = null
	if Ui.given_up == setup:
		Ui.given_up = null
		return give_up(setup)
	var game := Ui.game()
	var result: MatchResult = game.result if game != null else null
	if result == null or not record(result, setup):
		return null
	return result


## Takes the result of the match of the person's team, gives every other
## match of the matchday a quick result and says that the season has changed.
## Returns false, and changes nothing, if the season is not waiting for this
## result.
func record(result: MatchResult, setup: MatchSetup = null) -> bool:
	if result == null or not season.awaits_result():
		return false
	if setup == null:
		setup = make_setup()
	if not season.record_result(result):
		return false
	last_setup = setup
	last_result = result
	last_given_up = false
	last_quick = false
	season.finish_matchday()
	save()
	return true


## Counts the next match of the person's team as lost by three goals, as a
## match is that was given up. Returns the result, or null if there was no
## match to give up.
func give_up(setup: MatchSetup = null) -> MatchResult:
	if setup == null:
		setup = make_setup()
	if setup == null:
		return null
	var result := Ui.forfeit(setup, 0 if setup.teams[0].id == season.own_id else 1)
	if not record(result, setup):
		return null
	last_given_up = true
	return result


## Gives the next match of the person's team a quick result, as every other
## match of the matchday gets one. Returns it, or null if there was no match.
func quick_result() -> MatchResult:
	var setup := make_setup()
	if setup == null:
		return null
	var result := QuickMatch.play(setup.teams[0], setup.teams[1], season.rng)
	if not record(result, setup):
		return null
	last_quick = true
	return result


## Plays a matchday on which the person's team has no match. Returns false
## if it has one, or the season is over.
func go_on() -> bool:
	if season.awaits_result() or not season.finish_matchday():
		return false
	_forget_last_match()
	save()
	return true


## Moves on to the season after this one. Returns false if this one is not
## over, or nothing follows it.
func advance() -> bool:
	if not season.is_over():
		return false
	var next: Season = on_over.call(season) if on_over.is_valid() else season.next_season()
	if next == null:
		return false
	season = next
	_forget_last_match()
	save()
	return true


## What to say below the result of the last match, or "".
func result_note() -> String:
	return ""


## The sheets the hub shows after its own, made anew for every hub. A plain
## season has none; whoever owns more than a season makes a session of its
## own kind and returns them here.
func extra_sheets() -> Array[HubSheet]:
	return []


## What there is to say before the first matchday, after what division the
## person's team plays in. A plain season has nothing to add.
func opening_news() -> Array[String]:
	return []


## The six of the person's team on the ground they are at home at, for the live
## page of the hub; null if nobody has a team.
func home_scene() -> StageShot:
	var own := season.team(season.own_id)
	if own == null:
		return null
	var ground := Ui.grounds().find(own.ground)
	return StageShot.line_up(own, ground if ground != null else Ui.grounds().default_ground())


## What the person can spend, in a word, or "" where there is no money.
func purse() -> String:
	return ""


## A line for the hub to show below the table, or "".
func note() -> String:
	return ""


## Tells whoever owns the season that it has changed, and notes what went
## wrong with saving it.
func save() -> void:
	var said: Variant = on_changed.call(season) if on_changed.is_valid() else null
	problem = said if said is String else ""


## What the button of the hub is called once the season is over, and the
## screen it leads to. When that screen is left, the hub shows the season of
## this session as it is then.
func review_name() -> String:
	return SeasonHubScreen.STEP_NAMES[SeasonHubScreen.Step.REVIEW]


## What the hub says about that screen, in a sentence.
func review_note() -> String:
	return "See how it ended, and go on to the next season."


func review() -> UiScreen:
	var screen := SeasonEndScreen.new()
	screen.session = self
	return screen


## True if the hub opens that screen by itself as soon as it is shown,
## because whoever comes back was in the middle of it.
func is_in_review() -> bool:
	return false


func _forget_last_match() -> void:
	last_setup = null
	last_result = null
	last_given_up = false
	last_quick = false
