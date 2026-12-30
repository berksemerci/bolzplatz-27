# SPDX-License-Identifier: GPL-2.0-or-later
class_name CupSession
extends RefCounted
## A cup on its own as somebody plays it through the screens: the cup, the
## team that is the person's own, if any, and how long a half lasts. It is
## kept for as long as the game runs and is not written to a file.
##
## The cup is played tie by tie. A tie is played on the pitch or gets a
## quick result; the ties nobody wants to play can be given theirs a round
## at a time.

const CUP_NAME := "Bolzplatz Cup"

## The cup that is being played, or null. It outlives the scenes: it is
## still there when the game comes back from a tie on the pitch.
static var current: CupSession

var cup: Cup
## The id of the person's team, or "" if nobody has one.
var own_id := ""
## Real seconds of play per half in the ties on the pitch.
var half_seconds := 150.0
## How well the computer plays: a level of MatchSetup.
var level := 2
## Every quick result comes from this generator.
var rng := RandomNumberGenerator.new()
## The tie that has been started on the pitch and whose result is not in.
var pending: MatchSetup
var pending_tie: Fixture
## The tie that was decided last on the pitch or for the person's team, and
## what became of it.
var last_setup: MatchSetup
var last_result: MatchResult
## True if that tie was given up, or was given a quick result.
var last_given_up := false
var last_quick := false


## A cup of these teams, drawn at random, or null if their number is not one of
## Cup.SIZES. `own_team_id` is the person's team, or "". Everything left to
## chance follows from `seed_value`; without one, every cup is different.
static func create(entrants: Array[TeamData], own_team_id := "", seed_value := -1) -> CupSession:
	var session := CupSession.new()
	if seed_value >= 0:
		session.rng.seed = seed_value
	else:
		session.rng.randomize()
	session.cup = Cup.create(CUP_NAME, entrants, session.rng)
	if session.cup == null:
		return null
	session.own_id = own_team_id if session.cup.has_team(own_team_id) else ""
	return session


## Shows this cup in its screen.
func open() -> void:
	current = self
	Ui.go(Ui.CUP_HUB)


func is_over() -> bool:
	return cup.is_over()


## The round that is being played, or the number of rounds once the cup is
## over.
func round_index() -> int:
	return cup.current_round()


## The ties of the round that still have to be played, in their order.
func open_ties() -> Array[Fixture]:
	var ties: Array[Fixture] = []
	for tie in cup.fixtures(round_index()):
		if tie.is_drawn() and not tie.is_played():
			ties.append(tie)
	return ties


## The tie the person's team has to play next, or null: nobody has a team,
## or it is out, or the cup is over.
func own_tie() -> Fixture:
	if own_id == "":
		return null
	for tie in open_ties():
		if tie.involves(own_id):
			return tie
	return null


## A tie as a match on the pitch. `side` is the team the person plays: 0 for
## the home team, 1 for the away team, -1 to watch the computer play both.
func make_setup(tie: Fixture, side: int) -> MatchSetup:
	if tie == null or not tie.is_drawn() or tie.is_played() or cup.round_of(tie) < 0:
		return null
	var setup := MatchSetup.new(cup.team(tie.home), cup.team(tie.away))
	if side == 0 or side == 1:
		setup.controls[side] = "p1"
	setup.title = "%s, %s" % [cup.name, cup.round_name(cup.round_of(tie)).to_lower()]
	setup.needs_winner = true
	setup.half_seconds = half_seconds
	for team in 2:
		if not setup.is_human(team):
			setup.levels[team] = level
	setup.seed_value = hash([rng.state, tie.home, tie.away]) & 0x7fffffff
	return setup


## The side of a tie the person's team is on, or -1.
func own_side(tie: Fixture) -> int:
	if tie == null or not tie.involves(own_id):
		return -1
	return 0 if tie.home == own_id else 1


## Starts a tie on the pitch. The game comes back to the screen of the cup,
## which then calls collect().
func play(tie: Fixture, side: int) -> bool:
	var setup := make_setup(tie, side)
	if setup == null:
		return false
	pending = setup
	pending_tie = tie
	current = self
	var game := Ui.game()
	if game != null:
		game.result = null
	Ui.play_match(setup, Ui.CUP_HUB, false)
	return true


## Looks at what became of the tie that was started on the pitch: takes its
## result if it was played to the end, and counts it as lost by the person
## who played it if it was given up. Returns the result that was recorded,
## or null if there was none: then the tie is still to be played.
func collect() -> MatchResult:
	if pending == null:
		return null
	var setup := pending
	var tie := pending_tie
	pending = null
	pending_tie = null
	var result: MatchResult = null
	var given_up := Ui.given_up == setup
	if given_up:
		Ui.given_up = null
		result = Ui.forfeit(setup)
	else:
		var game := Ui.game()
		result = game.result if game != null else null
	if result == null or not record(tie, result, setup):
		return null
	last_given_up = given_up
	return result


## Writes down the result of a tie. One that ends level is given a quick
## shoot-out. With a team of one's own in the round, the other ties of the
## round are played as soon as its tie is decided.
func record(tie: Fixture, result: MatchResult, setup: MatchSetup = null) -> bool:
	if result == null or not cup.can_record(tie, result):
		return false
	QuickMatch.settle(result, rng)
	var round_of_tie := cup.round_of(tie)
	if not cup.record(tie, result):
		return false
	last_setup = setup if setup != null else MatchSetup.new(cup.team(tie.home), cup.team(tie.away))
	last_result = result
	last_given_up = false
	last_quick = false
	if tie.involves(own_id):
		cup.play_round(round_of_tie, rng, own_id)
	return true


## Gives a tie a quick result and returns it, or null if the tie cannot be
## played.
func quick_result(tie: Fixture) -> MatchResult:
	if tie == null or not tie.is_drawn() or tie.is_played() or cup.round_of(tie) < 0:
		return null
	var result := QuickMatch.play(cup.team(tie.home), cup.team(tie.away), rng)
	if not record(tie, result):
		return null
	last_quick = true
	return result


## Gives every tie of the round that is still open a quick result, except
## the one of the person's team. Returns how many it played.
func play_round() -> int:
	return cup.play_round(round_index(), rng, own_id).size()
