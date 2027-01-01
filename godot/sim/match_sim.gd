# SPDX-License-Identifier: GPL-2.0-or-later
class_name MatchSim
extends RefCounted
## A complete match, advanced in fixed ticks of 1/60 second and independent
## of rendering, input devices and the frame rate.
##
## Each tick: the team AI and the human controllers have filled in the
## players' commands; players move; the nearest player who can reach the ball
## touches or kicks it; the ball moves; the rules are checked.

## HALF_TIME is every break between two periods: half-time, the breaks before
## and in extra time, and the one before a penalty shoot-out.
enum Phase { RESTART, IN_PLAY, OUT, GOAL, HALF_TIME, FULL_TIME }
enum Restart { KICK_OFF, KICK_IN, CORNER, GOAL_KICK, FREE_KICK, PENALTY }

const TICK_RATE := 60
const DT := 1.0 / TICK_RATE
const TEAM_SIZE := 6
## A team has a seat for this many people: one for each set of controls.
const MAX_PEOPLE := 4
## Opponents keep this far away from a dead ball.
const RESTART_DISTANCE := 3.0
## Opponents keep this far away from a free kick.
const FREE_KICK_DISTANCE := 4.0
const RESTART_MIN_SECONDS := 1.0
## A free kick waits longer, so that the defenders can form a wall.
const FREE_KICK_MIN_SECONDS := 2.2
const RESTART_TIMEOUT := 8.0
## A person has this long to take a restart once it is ready. Then the
## computer takes it for him, so that nobody can hold a match up for ever.
const RESTART_PATIENCE := 10.0
const OUT_SECONDS := 0.9
## Pause after a foul, before the players take their places, and how long it
## is when the referee has to show a card first.
const FOUL_SECONDS := 1.6
const YELLOW_SECONDS := 3.2
const RED_SECONDS := 4.6
## How long the fouled team may play on before the foul is forgotten.
const ADVANTAGE_SECONDS := 2.0
const GOAL_SECONDS := 2.5
const HALF_TIME_SECONDS := 3.0
## Penalties each team takes in a shoot-out before it goes to sudden death.
const SHOOTOUT_KICKS := 5
## A penalty of a shoot-out is over this long after it was struck, if the
## ball has not gone in, gone out or been held before.
const SHOOTOUT_KICK_SECONDS := 3.0
## Pause after a penalty of a shoot-out.
const SHOOTOUT_PAUSE_SECONDS := 1.5
## A half waits for a penalty or a shot that is on its way when the time is
## up, but no longer than this after it was struck.
const LAST_SHOT_SECONDS := 3.0
## A ball that comes nearer to the goal more slowly than this is no longer a
## shot on its way.
const LAST_SHOT_MIN_SPEED := 1.0
const PREDICTION_STEP := 0.05
const PREDICTION_SAMPLES := 30
## Share of rolling spin a ground pass starts with.
const PASS_SPIN := 0.5
const KEEPER_REACH := 0.9
const KEEPER_DIVE_REACH := 1.0
## Share of his reach within which he never misses the ball.
const KEEPER_SURE_STRETCH := 0.35
const KEEPER_MAX_HOLD_SECONDS := 6.0
const CONTROL_LOST_DISTANCE := 2.2
## Standard deviation of a shot's direction in degrees, for the softest and
## the hardest shot of an average player who stands still and is left alone.
const SHOT_ERROR_SOFT := 2.0
const SHOT_ERROR_HARD := 6.5
## An opponent closer than this hurries a shot.
const PRESSURE_DISTANCE := 2.5
## A sliding player's feet are this far in front of him, and play a ball
## within this distance of them.
const SLIDE_FOOT_OFFSET := 0.6
const SLIDE_REACH := 0.7
const SLIDE_MAX_BALL_HEIGHT := 0.5
## An opponent this close to the feet of a sliding player is hit.
const SLIDE_CONTACT_DISTANCE := 0.6
const SLIDE_CONTACT_MIN_SPEED := 1.5
const SLIDE_STAMINA_COST := 0.05
## How likely a challenge on his feet that fails is a foul, and how much more
## so from the side, from behind and at full speed.
const CLUMSY := 0.013
const CLUMSY_SIDE := 0.02
const CLUMSY_BEHIND := 0.055
const CLUMSY_SPEED := 0.04
## What is left of that in his own penalty area, and once he has been booked.
const CAREFUL_IN_AREA := 0.35
const CAREFUL_WHEN_BOOKED := 0.6
## What each point of strength one man has more than the other is worth: in his
## chance to win a duel for the ball, and in how much less he is pushed aside
## where their bodies meet.
const STRENGTH_IN_DUELS := 0.08
const STRENGTH_IN_CONTACT := 0.7
## So many metres further from the ball a man may be and still get his head to it
## first, for each point he jumps better than the other.
const JUMP_EDGE := 0.8
## How near to the goal a chance is a clear one, and an attack a promising one.
const CLEAR_CHANCE_RANGE := 13.0
const PROMISING_RANGE := 22.0
## A defender this close to a player's way to the goal is in it.
const COVERING_WIDTH := 3.0
## A team that has lost this many players to red cards cannot go on. It loses
## the match by FORFEIT_GOALS to nothing, or by the goals the other team has
## if it has more; its own do not count any more.
const FORFEIT_SENT_OFF := 3
const FORFEIT_GOALS := 3
## A header goes at the goal, or away from the own one, from this near; how
## wide it goes, in degrees, and how wide one to a team-mate; and no ball faster
## than this is headed.
const HEADER_RANGE := 9.0
const HEADER_ERROR := 8.5
const HEADED_PASS_ERROR := 9.0
const HEADER_FASTEST_BALL := 17.0
## A corner to somebody further away than this is a cross, which reaches him
## at this height.
const CROSS_SHORTEST := 5.0
const CROSS_HEIGHT := 1.75
const CROSS_SPEED := 9.5
## The slots of those who take the kick-off, in order of preference: the
## forwards, the fifth man, the defenders (see Formation).
const KICK_OFF_TAKERS: Array[int] = [4, 5, 3, 2, 1]

var pitch := Pitch.new()
var ball := Ball.new()
var players: Array[PlayerSim] = []
var brains: Array[TeamBrain] = []
var referee := Referee.new()
var rng := RandomNumberGenerator.new()

var score: Array[int] = [0, 0]
## 1.0 if the team attacks towards positive x, else -1.0.
var attack_dir: Array[float] = [1.0, -1.0]
## The formation each team plays in, see set_formation().
var formations: Array[Formation.Kind] = [
	Formation.Kind.TWO_ONE_TWO, Formation.Kind.TWO_ONE_TWO]
var human_team: Array[bool] = [false, false]
## Id of the player the human of that team controls, or -1.
var human_player: Array[int] = [-1, -1]
## The other people of the two teams. A team has MAX_PEOPLE seats; the person
## on seat 0 is the one `human_team` and `human_player` are about, and these
## two say the same of the seats after it, at team * MAX_PEOPLE + seat.
## `has_person` and `person_player` read all seats alike.
var _more_people: Array[bool] = []
var _more_players: Array[int] = []

var phase := Phase.RESTART
## Seconds since the phase started.
var phase_time := 0.0
var restart_type := Restart.KICK_OFF
var restart_team := 0
var restart_spot := Vector3.ZERO
var restart_taker := -1
var restart_ready := false
var restart_ready_time := 0.0
## 1 and 2 are the two halves, 3 and 4 those of extra time, 5 is the shoot-out.
var half := 1
## Real seconds of play per half.
var half_seconds := 150.0
## True if the match may not end level: two level halves are followed by
## extra time, and level extra time by a penalty shoot-out.
var needs_winner := false
## Real seconds of play in each half of extra time. 0 leaves extra time out.
var extra_half_seconds := 50.0
## True from the first penalty of a shoot-out on.
var shootout := false
## Penalties each team has scored and taken in the shoot-out.
var shootout_score: Array[int] = [0, 0]
var shootout_taken: Array[int] = [0, 0]
## Seconds played in the current half. Only runs while the ball is in play,
## and stands at the end of the half while the last shot is awaited.
var clock := 0.0
var tick_count := 0

## Player who last brought the ball under control, or -1.
var controller := -1
## Seconds the controller has had the ball.
var control_time := 0.0
var last_touch_player := -1
var last_touch_team := -1
var last_touch_tick := 0
## Goalkeeper holding the ball in his hands, or -1.
var held_by := -1
var hold_time := 0.0
## Player the last pass was meant for, or -1.
var pass_receiver := -1
## Team that was fouled and is allowed to play on, or -1.
var advantage_team := -1
## Tick in which the last penalty was struck, or -1.
var penalty_kick_tick := -1

## Where the ball will be: sample i is (i + 1) * PREDICTION_STEP seconds ahead.
var prediction := PackedVector3Array()
## Per player id: when and where he can first reach the ball.
var intercept_times := PackedFloat32Array()
var intercept_points := PackedVector3Array()

## What happened in the last tick, for the view, sound and commentary.
var events: Array[Dictionary] = []
## Every goal so far, in order: "minute" (of a 90-minute game), "team" (the
## team it counted for), "player" (the scorer) and "own_goal".
var goals: Array[Dictionary] = []
var shots: Array[int] = [0, 0]
var passes: Array[int] = [0, 0]
var saves: Array[int] = [0, 0]
## Challenges for the ball, and how many of them won it.
var challenges: Array[int] = [0, 0]
var tackles: Array[int] = [0, 0]
## Per player id: how often he has won the ball off the other team, in a duel,
## with a slide or by bringing one of its passes under control.
var balls_won := PackedInt32Array()
var possession_ticks: Array[int] = [0, 0]
## Fouls given against each team, and the cards shown to it.
var fouls: Array[int] = [0, 0]
var yellow_cards: Array[int] = [0, 0]
var red_cards: Array[int] = [0, 0]
## The team that has lost the match because too few of its players are left, or
## -1. It is set as soon as the last of them has seen his card; the match ends
## once the referee is done with him.
var forfeited_by := -1

var _kick_off_team_first_half := 0
## The team that takes the first penalty of the shoot-out.
var _shootout_first := 0
## Tick in which the last restart was taken.
var _restart_kick_tick := 0
## Tick in which the shot or penalty was struck that nobody has played on
## purpose since, or -1, and the side (-1 or 1) of the goal it was aimed at.
var _shot_tick := -1
var _shot_side := 1.0
var _next_restart_type := Restart.KICK_OFF
var _next_restart_team := 0
var _next_restart_spot := Vector3.ZERO
var _stoppage_seconds := OUT_SECONDS
var _advantage_time := 0.0
var _advantage_spot := Vector3.ZERO
var _advantage_offender := -1
## Cards the referee has decided on and shows when play next stops.
var _pending_cards: Array[Dictionary] = []
var _prediction_dirty := true
var _prediction_ball := Ball.new()
var _body_colliders: Array[SimCollider] = []
var _foot_distances := PackedFloat32Array()
## False if the last touch was a deflection rather than a played ball.
var _last_touch_deliberate := true
## Last player who played the ball on purpose rather than being hit by it.
var _last_played_by := -1


func _init(seed_value := 1) -> void:
	rng.seed = seed_value
	for team in 2:
		for slot in TEAM_SIZE:
			var p := PlayerSim.new()
			p.id = team * TEAM_SIZE + slot
			p.team = team
			p.slot = slot
			p.role = Formation.role_at(formations[team], slot)
			_roll_attributes(p)
			players.append(p)
			_body_colliders.append(SimCollider.capsule(
					Vector3.ZERO, Vector3.ZERO, 0.25, 0.25, 0.5, &"body"))
	for team in 2:
		brains.append(TeamBrain.new(team))
	prediction.resize(PREDICTION_SAMPLES)
	intercept_times.resize(players.size())
	intercept_points.resize(players.size())
	balls_won.resize(players.size())
	_more_people.resize(2 * MAX_PEOPLE)
	_more_people.fill(false)
	_more_players.resize(2 * MAX_PEOPLE)
	_more_players.fill(-1)
	_start_restart(Restart.KICK_OFF, _kick_off_team_first_half, Vector3.ZERO)
	_snap_to_auto_targets()


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func flat_distance(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return sqrt(dx * dx + dz * dz)


func keeper_of(team: int) -> PlayerSim:
	return players[team * TEAM_SIZE]


func own_goal_x(team: int) -> float:
	return -attack_dir[team] * pitch.half_length


## Makes a team play in this formation. It is chosen before the match starts:
## everybody goes to his place for the first kick-off at once.
func set_formation(team: int, kind: Formation.Kind) -> void:
	formations[team] = kind
	for slot in TEAM_SIZE:
		players[team * TEAM_SIZE + slot].role = Formation.role_at(kind, slot)
	if tick_count == 0:
		_start_restart(Restart.KICK_OFF, _kick_off_team_first_half, Vector3.ZERO)
		_snap_to_auto_targets()


## Converts "towards the opponent's goal, to the right" into pitch coordinates.
func to_pitch(team: int, forward: float, right: float) -> Vector3:
	return Vector3(forward * attack_dir[team], 0.0, right * attack_dir[team])


## Turns a chance offset the way the team plays and leaves its height alone.
## Whatever is random on the pitch is rolled as the team sees it, so that a
## match played the other way round is the same match turned by half a circle.
func _mirror(team: int) -> Vector3:
	return Vector3(attack_dir[team], 1.0, attack_dir[team])


## Match time as shown on a scoreboard, in minutes of a 90-minute game with
## two halves of extra time of 15 minutes.
func display_minutes() -> float:
	if half <= 2:
		return (half - 1) * 45.0 + clampf(clock / half_seconds, 0.0, 1.0) * 45.0
	if half <= 4:
		return 90.0 + (half - 3) * 15.0 \
				+ clampf(clock / maxf(extra_half_seconds, 0.01), 0.0, 1.0) * 15.0
	return 120.0


## The team that has won (0 or 1), counting the shoot-out, or -1 while it is
## level.
func winner() -> int:
	for team in 2:
		if score[team] > score[1 - team] or (score[0] == score[1]
				and shootout_score[team] > shootout_score[1 - team]):
			return team
	return -1


## Lets the first person of `team` join or leave: seat 0 of `set_person`.
func set_human(team: int, enabled: bool) -> void:
	set_person(team, 0, enabled)


## Lets a person take a seat of `team` (0 to MAX_PEOPLE - 1) or leave it.
## Whoever sits down gets the player who is about to take a restart for his
## team, if nobody steers that one, and otherwise the first player on the
## list of kick-off takers whom nobody steers.
func set_person(team: int, seat: int, enabled: bool) -> void:
	if seat == 0:
		human_team[team] = enabled
	else:
		_more_people[team * MAX_PEOPLE + seat] = enabled
	_set_person_player(team, seat, -1)
	if not enabled:
		# A team-mate who had no player left to steer takes the one set free.
		for other in MAX_PEOPLE:
			if has_person(team, other) and person_player(team, other) < 0:
				switch_player(team, other)
		return
	var id := -1
	if phase == Phase.RESTART and restart_team == team \
			and not players[restart_taker].is_keeper() and seat_of(restart_taker) < 0:
		id = restart_taker
	else:
		for slot in KICK_OFF_TAKERS:
			var p := players[team * TEAM_SIZE + slot]
			if not p.sent_off and seat_of(p.id) < 0:
				id = p.id
				break
	_set_person_player(team, seat, id)


## True if a person sits on this seat of `team`.
func has_person(team: int, seat := 0) -> bool:
	return human_team[team] if seat == 0 else _more_people[team * MAX_PEOPLE + seat]


## Id of the player the person on this seat of `team` steers, or -1.
func person_player(team: int, seat := 0) -> int:
	return human_player[team] if seat == 0 else _more_players[team * MAX_PEOPLE + seat]


## How many people play for `team`.
func people_count(team: int) -> int:
	var count := 0
	for seat in MAX_PEOPLE:
		if has_person(team, seat):
			count += 1
	return count


## The seat of the person who steers this player, or -1 if the computer does.
func seat_of(id: int) -> int:
	var team := players[id].team
	for seat in MAX_PEOPLE:
		if person_player(team, seat) == id:
			return seat
	return -1


## The player a person of `team` steers who can reach the ball first, or -1
## if nobody steers a player of that team.
func first_person_to_ball(team: int) -> int:
	var best := -1
	for seat in MAX_PEOPLE:
		var id := person_player(team, seat)
		if id >= 0 and (best < 0 or intercept_times[id] < intercept_times[best]):
			best = id
	return best


## Gives the person on `seat` of `team` the outfield player who can reach the
## ball first among those nobody steers. If there is none, nothing changes: a
## team-mate's player is never taken.
func switch_player(team: int, seat := 0) -> void:
	if not has_person(team, seat):
		return
	var best := -1
	for i in range(team * TEAM_SIZE + 1, (team + 1) * TEAM_SIZE):
		if players[i].sent_off or seat_of(i) >= 0:
			continue
		if best < 0 or intercept_times[i] < intercept_times[best]:
			best = i
	if best >= 0:
		_give_to_person(team, seat, best)


## Makes `id` the player the person on `seat` of `team` steers. Whatever the
## AI had asked of him is dropped.
func _give_to_person(team: int, seat: int, id: int) -> void:
	if person_player(team, seat) != id:
		players[id].cancel_action()
	_set_person_player(team, seat, id)


func _set_person_player(team: int, seat: int, id: int) -> void:
	if seat == 0:
		human_player[team] = id
	else:
		_more_players[team * MAX_PEOPLE + seat] = id


## Finds a person for an outfield player nobody steers, because he is on the
## ball, is passed to or takes a restart. He goes to the person on `seat`,
## who passed to him, and without such a person to the one whose own player
## is nearest to him. Nothing changes for a player somebody steers already,
## for a goalkeeper and in a team nobody plays for.
func _hand_over(id: int, seat := -1) -> void:
	var p := players[id]
	if p.is_keeper() or seat_of(id) >= 0:
		return
	if seat < 0 or not has_person(p.team, seat):
		seat = _nearest_person(p)
	if seat >= 0:
		_give_to_person(p.team, seat, id)


## The seat of the person of his team whose own player is nearest to `p`, or
## -1 if nobody plays for that team. A person who has no player comes first.
func _nearest_person(p: PlayerSim) -> int:
	var best := -1
	var best_distance := INF
	for seat in MAX_PEOPLE:
		if not has_person(p.team, seat):
			continue
		var own := person_player(p.team, seat)
		var distance := flat_distance(players[own].position, p.position) if own >= 0 else -1.0
		if distance < best_distance:
			best_distance = distance
			best = seat
	return best


## Number of players of `team` who have been sent off.
func sent_off_count(team: int) -> int:
	var count := 0
	for i in range(team * TEAM_SIZE, (team + 1) * TEAM_SIZE):
		if players[i].sent_off:
			count += 1
	return count


## Seconds until the computer takes the restart that is ready for the person
## whose turn it is.
func restart_seconds_left() -> float:
	return maxf(0.0, RESTART_PATIENCE - (phase_time - restart_ready_time))


func tick() -> void:
	events.clear()
	tick_count += 1
	phase_time += DT
	if phase == Phase.FULL_TIME:
		return
	_update_prediction()
	for brain in brains:
		brain.think(self)
	_accept_commands()
	_run_restart()
	for p in players:
		p.step(DT, pitch.surface.footing)
	_slide_contacts()
	_separate_players()
	for p in players:
		if not p.sent_off:
			p.position = pitch.clamp_inside_fence(p.position, 0.4)
	if phase == Phase.RESTART:
		_enforce_restart_distance()
	_ball_contacts()
	_step_ball()
	_update_control()
	_check_rules()


# --- prediction -----------------------------------------------------------

## Where the ball will be `seconds` from now.
func predict_ball(seconds: float) -> Vector3:
	if seconds <= 0.0:
		return ball.position
	var index := clampi(roundi(seconds / PREDICTION_STEP) - 1, 0, PREDICTION_SAMPLES - 1)
	return prediction[index]


## When and where the ball will cross the goal line on the given side (-1 or
## 1) within the prediction horizon. Returns x = seconds (negative if it will
## not), y = height, z = position across the pitch.
func goal_line_crossing(side: float) -> Vector3:
	var previous := ball.position
	for i in PREDICTION_SAMPLES:
		var point := prediction[i]
		if point.x * side >= pitch.half_length and previous.x * side < pitch.half_length:
			var t := inverse_lerp(previous.x * side, point.x * side, pitch.half_length)
			var crossing := previous.lerp(point, t)
			return Vector3((i + t) * PREDICTION_STEP, crossing.y, crossing.z)
		previous = point
	return Vector3(-1.0, 0.0, 0.0)


func _update_prediction() -> void:
	if not _prediction_dirty and tick_count % 2 != 0:
		return
	_prediction_dirty = false
	if held_by >= 0 or phase == Phase.RESTART:
		prediction.fill(ball.position)
	else:
		_prediction_ball.copy_from(ball)
		for i in PREDICTION_SAMPLES:
			_prediction_ball.step(PREDICTION_STEP, pitch, [], 0.3)
			prediction[i] = _prediction_ball.position
	for p in players:
		if p.sent_off:
			intercept_times[p.id] = 1e6
			intercept_points[p.id] = flat(p.position)
			continue
		var speed := p.attributes.top_speed() * 0.9
		# A player on the ground has to get up first.
		var delay := 0.1 + p.down_time + p.slide_time
		var found := false
		for i in PREDICTION_SAMPLES:
			var point := prediction[i]
			if point.y > 1.2:
				continue
			var t := (i + 1) * PREDICTION_STEP
			var distance := maxf(0.0, flat_distance(p.position, point) - 0.6)
			if distance / speed + delay <= t:
				intercept_times[p.id] = t
				intercept_points[p.id] = flat(point)
				found = true
				break
		if not found:
			var last := prediction[PREDICTION_SAMPLES - 1]
			intercept_times[p.id] = PREDICTION_SAMPLES * PREDICTION_STEP \
					+ flat_distance(p.position, last) / speed + delay
			intercept_points[p.id] = flat(last)


# --- commands and restarts --------------------------------------------------

func _accept_commands() -> void:
	for p in players:
		var action := p.command.action
		if action == PlayerCommand.Action.NONE:
			continue
		p.command.action = PlayerCommand.Action.NONE
		if p.sent_off or p.is_busy():
			continue
		if shootout and (phase != Phase.RESTART or p.id != restart_taker):
			# In a shoot-out only the taker does anything, and only once.
			continue
		if action == PlayerCommand.Action.TACKLE:
			if phase == Phase.IN_PLAY and not p.is_keeper() and controller != p.id:
				_start_slide(p)
			continue
		var allowed := phase == Phase.IN_PLAY
		if phase == Phase.RESTART:
			allowed = restart_ready and p.id == restart_taker
		if allowed:
			p.request_action(action, p.command.power, p.command.aim, p.command.pass_target)


func _start_slide(p: PlayerSim) -> void:
	var direction := flat(p.command.aim)
	if direction.length() < 0.1:
		direction = flat(p.command.move)
	p.start_slide(direction)
	p.stamina = maxf(0.0, p.stamina - SLIDE_STAMINA_COST)
	challenges[p.team] += 1
	events.append({"type": &"slide", "player": p.id})


## The first player of the list of kick-off takers who is still on the pitch.
func _kick_off_taker(team: int) -> PlayerSim:
	for slot in KICK_OFF_TAKERS:
		var p := players[team * TEAM_SIZE + slot]
		if not p.sent_off:
			return p
	return keeper_of(team)


func _start_restart(type: Restart, team: int, spot: Vector3) -> void:
	phase = Phase.RESTART
	phase_time = 0.0
	restart_type = type
	restart_team = team
	restart_spot = flat(spot)
	restart_ready = false
	restart_ready_time = 0.0
	held_by = -1
	controller = -1
	pass_receiver = -1
	advantage_team = -1
	penalty_kick_tick = -1
	_shot_tick = -1
	ball.place(restart_spot)
	_prediction_dirty = true
	for p in players:
		p.cancel_action()
		p.auto_move = false
		p.frozen = false
		p.touch_lock = 0.0
		p.touch_cooldown = 0.0

	var inward := -restart_spot.normalized()
	var taker: PlayerSim = null
	match type:
		Restart.KICK_OFF:
			taker = _kick_off_taker(team)
			inward = Vector3(attack_dir[team], 0.0, 0.0)
			for p in players:
				if p.sent_off:
					continue
				var table := Formation.KICK_OFF_OWN if p.team == team \
						else Formation.KICK_OFF_OTHER
				var spot_2d: Vector2 = table[formations[p.team]][p.slot]
				p.auto_move = true
				p.auto_target = to_pitch(p.team, spot_2d.x, spot_2d.y)
		Restart.GOAL_KICK:
			taker = keeper_of(team)
			inward = Vector3(attack_dir[team], 0.0, 0.0)
		Restart.PENALTY:
			inward = Vector3(attack_dir[team], 0.0, 0.0)
			if shootout:
				var order := _shootout_takers(team)
				taker = order[shootout_taken[team] % order.size()]
			else:
				for i in range(team * TEAM_SIZE + 1, (team + 1) * TEAM_SIZE):
					var candidate := players[i]
					if not candidate.sent_off and (taker == null
							or candidate.attributes.shooting > taker.attributes.shooting):
						taker = candidate
			_line_up_for_penalty(team, taker)
		_:
			if type == Restart.FREE_KICK:
				# The taker stands behind the ball, facing the goal.
				inward = (Vector3(attack_dir[team] * pitch.half_length, 0.0, 0.0)
						- restart_spot).normalized()
			for i in range(team * TEAM_SIZE + 1, (team + 1) * TEAM_SIZE):
				var candidate := players[i]
				if candidate.sent_off:
					continue
				if taker == null or flat_distance(candidate.position, restart_spot) \
						< flat_distance(taker.position, restart_spot):
					taker = candidate
	restart_taker = taker.id
	taker.auto_move = true
	taker.auto_target = restart_spot - inward * 0.5
	_hand_over(taker.id)
	events.append({"type": &"restart", "restart": type, "team": team})


## Everybody except the taker and the goalkeeper waits outside the penalty
## area; the goalkeeper stands on his line.
func _line_up_for_penalty(team: int, taker: PlayerSim) -> void:
	var side := attack_dir[team]
	var keeper := keeper_of(1 - team)
	keeper.auto_move = true
	keeper.auto_target = Vector3(side * (pitch.half_length - 0.3), 0.0, 0.0)
	var waiting: Array[PlayerSim] = []
	for p in players:
		if p != taker and not p.is_keeper() and not p.sent_off:
			waiting.append(p)
	waiting.sort_custom(func(a: PlayerSim, b: PlayerSim) -> bool:
		return a.position.z < b.position.z if a.position.z != b.position.z else a.id < b.id)
	var edge := pitch.half_length - pitch.penalty_area_depth
	if shootout:
		# Everybody else watches from the halfway line, the two teams apart.
		waiting.append(keeper_of(team))
		var rows := [0, 0]
		for p in waiting:
			p.auto_move = true
			p.auto_target = Vector3(-1.5 if p.team == team else -3.5, 0.0,
					(rows[p.team] - (TEAM_SIZE - 1) * 0.5) * 1.6)
			rows[p.team] += 1
		return
	for i in waiting.size():
		var p := waiting[i]
		var across := (i - (waiting.size() - 1) * 0.5) * 1.5
		p.auto_move = true
		p.auto_target = Vector3(side * (edge - 2.0 - absf(across) * 0.15), 0.0, across)


func _snap_to_auto_targets() -> void:
	for p in players:
		if p.auto_move:
			p.position = p.auto_target
			p.velocity = Vector3.ZERO
			var to_ball := flat(ball.position - p.position)
			if to_ball.length() > 0.01:
				p.heading = to_ball.normalized()


func _run_restart() -> void:
	if phase != Phase.RESTART:
		return
	var taker := players[restart_taker]
	if restart_ready:
		var to_ball := flat(ball.position - taker.position)
		if taker.command.aim.length() < 0.1 and to_ball.length() > 0.01:
			taker.turn_towards(to_ball.normalized(), PlayerSim.TURN_RATE * DT)
		return
	var settled := true
	for p in players:
		if p.auto_move and flat_distance(p.position, p.auto_target) > 0.4:
			settled = false
	if phase_time > RESTART_TIMEOUT:
		_snap_to_auto_targets()
		settled = true
	var minimum := FREE_KICK_MIN_SECONDS if restart_type == Restart.FREE_KICK \
			else RESTART_MIN_SECONDS
	if settled and phase_time >= minimum:
		restart_ready = true
		restart_ready_time = phase_time
		for p in players:
			# In a shoot-out only the taker and the goalkeeper take part.
			p.auto_move = shootout and not p.sent_off and p != taker \
					and p != keeper_of(1 - restart_team)
		taker.frozen = true
		taker.velocity = Vector3.ZERO
		taker.position = restart_spot + flat(taker.position - restart_spot).normalized() * 0.5


func _enforce_restart_distance() -> void:
	var keep_away := FREE_KICK_DISTANCE if restart_type == Restart.FREE_KICK \
			else RESTART_DISTANCE
	var penalty := restart_type == Restart.PENALTY
	var penalty_side := attack_dir[restart_team]
	for p in players:
		if p.id == restart_taker or p.sent_off:
			continue
		if restart_type == Restart.KICK_OFF:
			# Everybody stays in his own half until the ball is kicked.
			var forward := p.position.x * attack_dir[p.team]
			if forward > -0.1:
				p.position.x = -0.1 * attack_dir[p.team]
		if penalty:
			if p.is_keeper():
				if p.team != restart_team:
					# He may move along his line, but not off it.
					p.position.x = penalty_side * (pitch.half_length - 0.3)
					p.position.z = clampf(p.position.z,
							-pitch.goal_half_width, pitch.goal_half_width)
				continue
			var edge := pitch.half_length - pitch.penalty_area_depth - 0.4
			if p.position.x * penalty_side > edge \
					and absf(p.position.z) < pitch.penalty_area_half_width + 0.4:
				p.position.x = edge * penalty_side
		elif p.team == restart_team:
			continue
		var offset := flat(p.position - restart_spot)
		var distance := offset.length()
		if distance < keep_away:
			var direction := Vector3(-attack_dir[p.team], 0.0, 0.0)
			if distance > 0.01:
				direction = offset / distance
			p.position = restart_spot + direction * keep_away


func _separate_players() -> void:
	var minimum := PlayerSim.BODY_RADIUS * 2.0
	for i in players.size():
		var a := players[i]
		for j in range(i + 1, players.size()):
			var b := players[j]
			if a.sent_off or b.sent_off:
				continue
			var offset := flat(b.position - a.position)
			var distance := offset.length()
			if distance >= minimum or distance < 1e-4:
				continue
			var push := offset / distance * (minimum - distance)
			if a.frozen and not b.frozen:
				b.position += push
			elif b.frozen and not a.frozen:
				a.position -= push
			else:
				# Shoulder to shoulder the stronger one keeps his line.
				var ahead := STRENGTH_IN_CONTACT \
						* (a.attributes.strength - b.attributes.strength)
				a.position -= push * clampf(0.5 - ahead, 0.0, 1.0)
				b.position += push * clampf(0.5 + ahead, 0.0, 1.0)


# --- ball contacts ------------------------------------------------------------

func _ball_contacts() -> void:
	if held_by >= 0:
		_update_held_ball()
		return
	if phase == Phase.RESTART:
		var taker := players[restart_taker]
		if restart_ready and taker.pending_action != PlayerCommand.Action.NONE:
			_execute_kick(taker)
			taker.frozen = false
			phase = Phase.IN_PLAY
			phase_time = 0.0
			_restart_kick_tick = tick_count
			if shootout:
				# He has had his kick and stays where he is.
				taker.auto_move = true
				taker.auto_target = taker.position
		return
	if phase != Phase.IN_PLAY:
		return

	var order: Array[int] = []
	_foot_distances.resize(players.size())
	for p in players:
		order.append(p.id)
		_foot_distances[p.id] = flat_distance(p.foot_point(), ball.position)
	order.sort_custom(_closer_to_ball)

	for id in order:
		var p := players[id]
		if p.sent_off or p.down_time > 0.0 or p.slide_time > 0.0 or p.touch_lock > 0.0:
			continue
		if p.is_keeper() and _keeper_may_handle(p):
			var reach := KEEPER_DIVE_REACH if p.dive_time > 0.0 else KEEPER_REACH
			# Where he may use his hands he does, also for a ball at his feet.
			var at_feet := p.dive_time <= 0.0 and p.can_reach(ball.position)
			if ball.position.y <= p.attributes.catch_height() \
					and (flat_distance(p.position, ball.position) <= reach or at_feet):
				_keeper_save(p)
				return
		if p.dive_time > 0.0:
			continue
		if p.can_head(ball.position) and ball.velocity.length() < HEADER_FASTEST_BALL:
			_head(_first_in_the_air(p, order))
			return
		if not p.can_reach(ball.position):
			continue
		# A ball at an opponent's feet has to be won before it can be played.
		var contested := controller >= 0 and players[controller].team != p.team \
				and flat_distance(players[controller].position, ball.position) < 1.3
		if p.pending_action != PlayerCommand.Action.NONE and not contested:
			_execute_kick(p)
			return
		if p.touch_cooldown > 0.0:
			continue
		if contested:
			_challenge(p, players[controller])
		else:
			_control_touch(p)
		return


## Who gets his head to a ball `p` could head, the nearest to it who can: `p`,
## unless an opponent who can as well jumps so much better that it makes up
## for the distance.
func _first_in_the_air(p: PlayerSim, order: Array[int]) -> PlayerSim:
	var best := p
	for id in order:
		var other := players[id]
		if other.team == p.team or other.is_keeper() or other.sent_off \
				or other.is_busy() or other.touch_lock > 0.0 \
				or not other.can_head(ball.position):
			continue
		if _foot_distances[id] - _foot_distances[best.id] \
				< JUMP_EDGE * (other.attributes.jumping - best.attributes.jumping):
			best = other
	return best


func _closer_to_ball(a: int, b: int) -> bool:
	if _foot_distances[a] != _foot_distances[b]:
		return _foot_distances[a] < _foot_distances[b]
	return a < b


func _register_touch(p: PlayerSim, controlled: bool, deliberate := true) -> void:
	if controlled and pass_receiver >= 0 and players[pass_receiver].team != p.team:
		balls_won[p.id] += 1
	last_touch_player = p.id
	last_touch_team = p.team
	last_touch_tick = tick_count
	_last_touch_deliberate = deliberate
	_prediction_dirty = true
	if deliberate:
		_last_played_by = p.id
		if tick_count != _shot_tick:
			_shot_tick = -1
	if controlled:
		if controller != p.id:
			control_time = 0.0
		controller = p.id
		pass_receiver = -1
	else:
		controller = -1


# --- slide tackles, fouls and cards ---------------------------------------------

## A sliding player plays any ball his feet reach. If he reaches an opponent
## instead, or goes through him from behind, the opponent goes down and the
## referee has a decision to make.
func _slide_contacts() -> void:
	if phase != Phase.IN_PLAY:
		return
	for p in players:
		if p.slide_time <= 0.0:
			continue
		var feet := p.position + p.heading * SLIDE_FOOT_OFFSET
		if held_by < 0 and not p.slide_touched_ball \
				and ball.position.y <= SLIDE_MAX_BALL_HEIGHT \
				and flat_distance(feet, ball.position) <= SLIDE_REACH:
			_slide_plays_ball(p)
		if p.slide_hit or p.velocity.length() < SLIDE_CONTACT_MIN_SPEED:
			continue
		for other in players:
			if other.team == p.team or other.sent_off or other.is_busy():
				continue
			if flat_distance(feet, other.position) > SLIDE_CONTACT_DISTANCE:
				continue
			_slide_hits(p, other)
			break
		if phase != Phase.IN_PLAY:
			return


func _slide_plays_ball(p: PlayerSim) -> void:
	var from := -1
	if controller >= 0 and players[controller].team != p.team:
		from = controller
		players[from].touch_lock = maxf(players[from].touch_lock, 0.35)
		tackles[p.team] += 1
		balls_won[p.id] += 1
	var direction := SameMath.turned(p.heading, rng.randf_range(-0.5, 0.5))
	var speed := p.velocity.length() * 0.8 + rng.randf_range(2.5, 4.5)
	ball.velocity = Vector3(direction.x * speed, rng.randf_range(0.0, 1.5), direction.z * speed)
	ball.spin = Vector3.ZERO
	p.slide_touched_ball = true
	_register_touch(p, false, false)
	_last_played_by = p.id
	events.append({"type": &"slide_tackle", "player": p.id, "from": from})


func _slide_hits(p: PlayerSim, victim: PlayerSim) -> void:
	p.slide_hit = true
	var approach := p.heading.dot(victim.heading)
	var from_behind := approach > 0.8
	var from_side := not from_behind and approach > 0.15
	if p.slide_touched_ball and not from_behind:
		# He played the ball first: a fair tackle. The opponent stumbles.
		victim.velocity *= victim.attributes.kept_stumbling()
		victim.touch_lock = maxf(victim.touch_lock, 0.4)
		return
	var foul := _describe_foul(Foul.Kind.SLIDE, p, victim)
	foul.from_behind = from_behind
	foul.from_side = from_side
	foul.played_ball = p.slide_touched_ball
	if p.slide_touched_ball:
		foul.ball_distance = 0.0
	_bring_down(p, victim, foul)
	p.stop_slide()
	_judge(p, victim, foul)


## What the referee has to know about a challenge by `p` that hits `victim`,
## as they are at this moment.
func _describe_foul(kind: Foul.Kind, p: PlayerSim, victim: PlayerSim) -> Foul:
	var foul := Foul.new()
	foul.kind = kind
	foul.impact = maxf(0.0, (p.velocity - victim.velocity).length())
	foul.ball_distance = flat_distance(ball.position, victim.position)
	foul.chance = _chance_of(victim, p)
	foul.in_area = pitch.in_penalty_area(victim.position, -attack_dir[p.team])
	return foul


## What `p` could have made of the ball if `offender` had left him alone. He
## needs to have it and to be on his way to the goal. A clear chance is one
## with nobody but the goalkeeper in front of him.
func _chance_of(p: PlayerSim, offender: PlayerSim) -> Foul.Chance:
	if controller != p.id:
		return Foul.Chance.NONE
	var to_goal := Vector3(attack_dir[p.team] * pitch.half_length, 0.0, 0.0) - flat(p.position)
	var distance := to_goal.length()
	if distance > PROMISING_RANGE or distance < 0.5 or p.velocity.length() < 2.0:
		return Foul.Chance.NONE
	var way := to_goal / distance
	if p.velocity.normalized().dot(way) < 0.6:
		return Foul.Chance.NONE
	var in_the_way := 0
	for i in range(offender.team * TEAM_SIZE + 1, (offender.team + 1) * TEAM_SIZE):
		var other := players[i]
		if other == offender or other.sent_off or other.down_time > 0.0:
			continue
		var offset := flat(other.position - p.position)
		var along := offset.dot(way)
		if along > 0.0 and (offset - way * along).length() < COVERING_WIDTH:
			in_the_way += 1
	if in_the_way == 0 and distance <= CLEAR_CHANCE_RANGE:
		return Foul.Chance.CLEAR
	return Foul.Chance.PROMISING if in_the_way <= 1 else Foul.Chance.NONE


## Knocks `victim` over the way `p` ran into him. Whoever was running himself
## falls harder.
func _bring_down(p: PlayerSim, victim: PlayerSim, foul: Foul) -> void:
	var push := p.velocity - victim.velocity * 0.4 if foul.kind != Foul.Kind.TRIP \
			else victim.velocity + p.velocity * 0.3
	var force := clampf(maxf(foul.impact, victim.velocity.length()) / Foul.HARD_IMPACT, 0.0, 1.0)
	victim.knock_down(push, force)
	events.append({"type": &"knock_down", "player": victim.id, "by": p.id,
			"kind": foul.kind_name(), "force": force})


## The referee has a decision to make about what `p` did to `victim`.
func _judge(p: PlayerSim, victim: PlayerSim, foul: Foul) -> void:
	var spot := flat(victim.position)
	var verdict := referee.judge_foul(rng, p.team, foul)
	if verdict != Referee.Call.FOUL:
		if victim.down_time > 0.0:
			events.append({"type": &"no_foul", "player": p.id, "victim": victim.id,
					"play_on": verdict == Referee.Call.PLAY_ON})
		return
	fouls[p.team] += 1
	var plays_on := _keeps_ball_after_foul(victim)
	if plays_on:
		# The attack goes on: nothing has been spoiled.
		foul.chance = Foul.Chance.NONE
	var card := referee.judge_card(rng, p.team, foul)
	if card != Referee.Card.NONE:
		_pending_cards.append({"player": p.id, "card": card, "reason": foul.reason()})
	if plays_on:
		advantage_team = victim.team
		_advantage_time = 0.0
		_advantage_spot = spot
		_advantage_offender = p.id
		events.append({"type": &"advantage", "team": victim.team, "player": p.id})
		return
	_stop_for_foul(p.id, spot, false)


## True if the fouled team is better off playing on: the fouled player had
## already played the ball, and it is with his team or on its way.
func _keeps_ball_after_foul(victim: PlayerSim) -> bool:
	if controller == victim.id or held_by == victim.id:
		return false
	if held_by >= 0:
		return players[held_by].team == victim.team
	if controller >= 0:
		return players[controller].team == victim.team
	return last_touch_team == victim.team and _last_touch_deliberate


func _update_advantage() -> void:
	if advantage_team < 0:
		return
	_advantage_time += DT
	if held_by < 0 and controller >= 0 and players[controller].team != advantage_team:
		# Nothing came of it: back to the place of the foul.
		_stop_for_foul(_advantage_offender, _advantage_spot, true)
	elif _advantage_time >= ADVANTAGE_SECONDS:
		advantage_team = -1


## Stops play for a foul by `offender` at `spot`: a free kick for the other
## team, or a penalty if it happened in the offender's own penalty area.
func _stop_for_foul(offender: int, spot: Vector3, called_back: bool) -> void:
	var team := players[offender].team
	var own_side := -attack_dir[team]
	var type := Restart.FREE_KICK
	var place := pitch.clamp_inside_lines(spot, 0.5)
	if pitch.in_penalty_area(spot, own_side):
		type = Restart.PENALTY
		place = pitch.penalty_spot(own_side)
	if _time_is_up() and type != Restart.PENALTY:
		# Only a penalty is still taken when the time is up.
		_end_half()
		return
	advantage_team = -1
	phase = Phase.OUT
	phase_time = 0.0
	controller = -1
	held_by = -1
	pass_receiver = -1
	_stoppage_seconds = FOUL_SECONDS
	_next_restart_type = type
	_next_restart_team = 1 - team
	_next_restart_spot = place
	events.append({"type": &"foul", "team": team, "player": offender, "restart": type,
			"called_back": called_back})
	_show_cards()


## Shows the cards the referee has decided on. Called whenever play stops.
func _show_cards() -> void:
	for entry in _pending_cards:
		var p := players[entry["player"]]
		if p.sent_off:
			continue
		var red: bool = entry["card"] == Referee.Card.RED
		var second_yellow := false
		if not red:
			if p.yellow_cards >= 1:
				red = true
				second_yellow = true
			else:
				p.yellow_cards = 1
		var place := p.position
		if red:
			red_cards[p.team] += 1
			_send_off(p)
		else:
			yellow_cards[p.team] += 1
		_stoppage_seconds = maxf(_stoppage_seconds, RED_SECONDS if red else YELLOW_SECONDS)
		events.append({"type": &"card", "player": p.id, "team": p.team, "red": red,
				"second_yellow": second_yellow, "reason": entry["reason"], "place": place})
		if forfeited_by < 0 and sent_off_count(p.team) >= FORFEIT_SENT_OFF:
			forfeited_by = p.team
	_pending_cards.clear()


## The team that has too few players left loses. Its goals do not count, and
## the other team has at least as many as such a match is lost by.
func _call_match_off() -> void:
	var winner_team := 1 - forfeited_by
	score[winner_team] = maxi(score[winner_team], FORFEIT_GOALS)
	score[forfeited_by] = 0
	goals = goals.filter(func(goal: Dictionary) -> bool: return goal["team"] == winner_team)
	controller = -1
	held_by = -1
	advantage_team = -1
	phase = Phase.FULL_TIME
	phase_time = 0.0
	events.append({"type": &"forfeit", "team": forfeited_by})
	events.append({"type": &"full_time"})


func _send_off(p: PlayerSim) -> void:
	p.sent_off = true
	p.cancel_action()
	p.auto_move = false
	p.frozen = false
	p.dive_time = 0.0
	p.slide_time = 0.0
	p.down_time = 0.0
	p.velocity = Vector3.ZERO
	# He watches the rest of the match from behind the far fence.
	var x := (2.0 + sent_off_count(p.team) * 1.2) * (-1.0 if p.team == 0 else 1.0)
	p.position = Vector3(x, 0.0, -(pitch.half_width + pitch.run_off + 1.2))
	p.heading = Vector3(0.0, 0.0, 1.0)
	if pass_receiver == p.id:
		pass_receiver = -1
	if controller == p.id:
		controller = -1
	var seat := seat_of(p.id)
	if seat >= 0:
		switch_player(p.team, seat)
		if person_player(p.team, seat) == p.id:
			# Every other player has somebody already: this person sits out.
			_set_person_player(p.team, seat, -1)


## A challenge for a ball an opponent has under control. It works best from
## the front, where the ball is, and against a player running fast. If it
## works, the ball is knocked loose; if not, the challenger is beaten and
## needs a moment before he can try again.
func _challenge(p: PlayerSim, carrier: PlayerSim) -> void:
	challenges[p.team] += 1
	var to_challenger := flat(p.position - carrier.position).normalized()
	var exposed := carrier.heading.dot(to_challenger)
	var pace := carrier.velocity.length() / carrier.attributes.top_speed()
	# Good control shields the ball, the quicker man gets away or gets there, and
	# the stronger one holds the other off.
	var chance := clampf(0.4 + 0.3 * exposed + 0.15 * pace
			- (carrier.attributes.control - 0.6) * 0.17
			- (carrier.attributes.pace - p.attributes.pace) * 0.04
			- (carrier.attributes.strength - p.attributes.strength) * STRENGTH_IN_DUELS,
			0.1, 0.9)
	if rng.randf() > chance:
		p.touch_lock = 0.5
		events.append({"type": &"beaten", "player": p.id, "by": carrier.id})
		_maybe_foul(p, carrier, exposed, to_challenger)
		return
	var direction := flat(ball.position - p.position)
	if direction.length() < 0.05:
		direction = p.heading
	direction = SameMath.turned(direction.normalized(), rng.randf_range(-0.6, 0.6))
	var speed := 2.5 + p.velocity.length() * 0.6 + rng.randf_range(0.0, 1.5)
	ball.velocity = Vector3(direction.x * speed, rng.randf_range(0.0, 1.2), direction.z * speed)
	ball.spin = Vector3.ZERO
	p.touch_lock = 0.2
	carrier.touch_lock = 0.3
	tackles[p.team] += 1
	balls_won[p.id] += 1
	_register_touch(p, false, false)
	_last_played_by = p.id
	events.append({"type": &"tackle", "player": p.id, "from": carrier.id})


## A player who has been beaten may get the man instead of the ball. The
## faster he comes and the more he does so from behind, the likelier it is:
## from the front and from the side he leaves a leg standing, from behind he
## shoves an opponent he runs into and holds on to one who gets away.
func _maybe_foul(p: PlayerSim, carrier: PlayerSim, exposed: float,
		to_challenger: Vector3) -> void:
	var from_behind := exposed < -0.5
	var from_side := not from_behind and exposed < 0.5
	var closing := (carrier.velocity - p.velocity).dot(to_challenger)
	var chance := CLUMSY + CLUMSY_SPEED * clampf(p.velocity.length() / 8.0, 0.0, 1.0)
	if from_behind:
		chance += CLUMSY_BEHIND
	elif from_side:
		chance += CLUMSY_SIDE
	if pitch.in_penalty_area(carrier.position, -attack_dir[p.team]):
		chance *= CAREFUL_IN_AREA
	if p.yellow_cards > 0:
		chance *= CAREFUL_WHEN_BOOKED
	if rng.randf() >= chance:
		return
	var kind := Foul.Kind.TRIP
	if from_behind:
		kind = Foul.Kind.PUSH if closing > 0.5 else Foul.Kind.PULL
	var foul := _describe_foul(kind, p, carrier)
	foul.from_behind = from_behind
	foul.from_side = from_side
	if kind == Foul.Kind.TRIP or (kind == Foul.Kind.PUSH
			and closing > carrier.attributes.push_over_speed()):
		_bring_down(p, carrier, foul)
	else:
		# He keeps his feet, but not his stride.
		carrier.velocity *= carrier.attributes.kept_stride()
		carrier.touch_lock = maxf(carrier.touch_lock, 0.3)
	events.append({"type": &"contact", "player": p.id, "victim": carrier.id,
			"kind": foul.kind_name()})
	_judge(p, carrier, foul)


## A dribbling touch or a first touch: the player pushes the ball to where he
## wants it for his next touch. The ball is free in between.
func _control_touch(p: PlayerSim) -> void:
	var relative := flat(ball.velocity) - p.velocity
	var relative_speed := relative.length()
	var limit := p.attributes.max_control_speed()
	if relative_speed > limit:
		# Too fast to control: the ball bounces off him.
		ball.velocity = p.velocity + relative * -0.35 + Vector3(rng.randf_range(-1.5, 1.5),
				rng.randf_range(0.5, 2.0), rng.randf_range(-1.5, 1.5)) * _mirror(p.team)
		ball.spin = Vector3.ZERO
		p.touch_lock = 0.35
		_register_touch(p, false, false)
		events.append({"type": &"deflection", "player": p.id})
		return

	var move := flat(p.command.move)
	var wanted := p.desired_velocity
	if flat(p.command.touch).length() > 0.1:
		# He takes the ball another way than he is running.
		move = flat(p.command.touch).normalized()
		wanted = move * wanted.length()
	var touch := Vector3.ZERO
	var interval := 0.2
	if p.desired_velocity.length() < 0.3 and p.velocity.length() < 0.8:
		# Standing: stop the ball at his feet.
		var offset := flat(p.position + p.heading * 0.45 - ball.position)
		if offset.length() > 0.15 or relative_speed > 1.5:
			touch = (offset / 0.25).limit_length(3.0)
	else:
		# Where will he be at his next touch, and how fast?
		var top := p.attributes.top_speed()
		var acceleration := p.attributes.start_acceleration()
		interval = lerpf(0.2, 0.34, clampf(p.velocity.length() / top, 0.0, 1.0))
		var change := (wanted - p.velocity).limit_length(acceleration * interval)
		var average := p.velocity + change * 0.5
		var final_speed := (p.velocity + change).length()
		var direction := move.normalized() if move.length() > 0.1 else p.heading
		var ahead := lerpf(0.5, 0.85, clampf(final_speed / top, 0.0, 1.0))
		var target := p.position + average * interval + direction * ahead
		touch = (flat(target - ball.position) / interval).limit_length(final_speed + 2.5)

	# A fast ball is harder to bring down cleanly.
	var difficulty := clampf(relative_speed / limit, 0.0, 1.0)
	var error := difficulty * difficulty * (1.3 - p.attributes.control)
	if error > 0.02:
		touch = SameMath.turned(touch, SameMath.bell(rng, 0.0, 0.5) * error) \
				+ relative * (error * 0.25)

	ball.velocity = Vector3(touch.x, 0.0, touch.z)
	ball.spin = Ball.rolling_spin(ball.velocity)
	p.touch_cooldown = interval
	_register_touch(p, true)


func _execute_kick(p: PlayerSim) -> void:
	var action := p.pending_action
	var aimed := p.pending_aim.length() > 0.1
	var aim := p.pending_aim if aimed else p.heading
	var power := p.pending_power
	var target := p.pending_target
	p.cancel_action()
	if phase == Phase.RESTART and restart_type == Restart.PENALTY:
		_kick_penalty(p, aim if aimed else Vector3.ZERO, power)
	elif action == PlayerCommand.Action.PASS:
		_kick_pass(p, aim, power, target, aimed)
	else:
		_kick_shot(p, aim, power)
	p.touch_lock = 0.4
	_register_touch(p, false)


## A ball at head height: he heads it at the goal if that is near or asked
## for, away from his own goal if that is near, and otherwise to a team-mate.
func _head(p: PlayerSim) -> void:
	var dir := attack_dir[p.team]
	var goal := Vector3(dir * pitch.half_length, 0.0, 0.0)
	var goal_distance := flat_distance(ball.position, goal)
	var action := p.pending_action
	var aim := p.pending_aim if p.pending_aim.length() > 0.1 else p.heading
	var asked := action != PlayerCommand.Action.NONE
	var target_id := p.pending_target
	p.cancel_action()
	p.touch_lock = 0.4
	if goal_distance < HEADER_RANGE and action != PlayerCommand.Action.PASS:
		var keeper := keeper_of(1 - p.team)
		var corner := (-1.0 if keeper.position.z * dir > 0.0 else 1.0) * dir
		var target := goal + Vector3(0.0, 0.7, corner * (pitch.goal_half_width - 0.5))
		if asked and absf(aim.z) > 0.3:
			target.z = signf(aim.z) * (pitch.goal_half_width - 0.5)
		var sigma := deg_to_rad(HEADER_ERROR * p.attributes.header_error()) \
				* (1.0 + 0.5 * pressure_on(p))
		target.z += dir * goal_distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma))
		target.y = maxf(Ball.RADIUS, target.y
				+ goal_distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma)))
		ball.velocity = Kicks.velocity_through(ball.position, target,
				p.attributes.header_speed())
		ball.spin = Vector3.ZERO
		_register_touch(p, false)
		_shot_tick = tick_count
		_shot_side = dir
		shots[p.team] += 1
		events.append({"type": &"shot", "player": p.id, "header": true})
		return
	var receiver: PlayerSim = null
	if target_id >= 0 and target_id < players.size() and players[target_id].team == p.team \
			and not players[target_id].sent_off:
		receiver = players[target_id]
	else:
		receiver = find_pass_target(p, aim, asked)
	var own_goal := Vector3(own_goal_x(p.team), 0.0, 0.0)
	if receiver == null or (not asked and flat_distance(ball.position, own_goal) < HEADER_RANGE):
		# Away with it, up and out to the side he is on.
		var away := (flat(ball.position) - own_goal).normalized()
		ball.velocity = away * 9.0 + Vector3(0.0, 4.0, 0.0)
		pass_receiver = -1
	else:
		var to := flat(receiver.position + receiver.velocity * 0.5 - ball.position)
		var direction := SameMath.turned(to.normalized(),
				SameMath.bell(rng, 0.0, deg_to_rad(
				HEADED_PASS_ERROR * p.attributes.header_error())))
		ball.velocity = direction * clampf(to.length() * 1.3, 4.0, 10.0) + Vector3(0.0, 0.5, 0.0)
	ball.spin = Vector3.ZERO
	_register_touch(p, false)
	if receiver != null and ball.velocity.y < 1.0:
		pass_receiver = receiver.id
	events.append({"type": &"header", "player": p.id})


## How much the nearest opponent hurries `p`, from 0 (nobody near) to 1 (an
## opponent within a metre).
func pressure_on(p: PlayerSim) -> float:
	var nearest := INF
	for i in range((1 - p.team) * TEAM_SIZE, (2 - p.team) * TEAM_SIZE):
		var other := players[i]
		if not other.sent_off and other.down_time <= 0.0:
			nearest = minf(nearest, flat_distance(other.position, p.position))
	return clampf((PRESSURE_DISTANCE - nearest) / (PRESSURE_DISTANCE - 1.0), 0.0, 1.0)


## Team-mate best placed to receive a pass played along `aim`, or null. A
## pass without a chosen direction (`aimed` false) goes to a team-mate who is
## near, wherever he stands.
func find_pass_target(p: PlayerSim, aim: Vector3, aimed := true) -> PlayerSim:
	var best: PlayerSim = null
	var best_score := INF
	for i in range(p.team * TEAM_SIZE, (p.team + 1) * TEAM_SIZE):
		var mate := players[i]
		if mate == p or mate.sent_off:
			continue
		var to_mate := flat(mate.position - p.position)
		var distance := to_mate.length()
		if distance < 2.0 or distance > 32.0:
			continue
		var angle := SameMath.angle_between(aim, to_mate)
		if aimed and angle > deg_to_rad(40.0):
			continue
		var score := angle + distance * 0.004 if aimed else angle * 0.4 + distance * 0.04
		if score < best_score:
			best_score = score
			best = mate
	return best


func _kick_pass(p: PlayerSim, aim: Vector3, power: float, target_id: int,
		aimed: bool) -> void:
	var receiver: PlayerSim = null
	if target_id >= 0 and target_id < players.size() and players[target_id].team == p.team \
			and not players[target_id].sent_off:
		receiver = players[target_id]
	else:
		receiver = find_pass_target(p, aim, aimed)
	var direction := aim
	var speed := lerpf(7.0, 20.0, power)
	pass_receiver = -1
	var cross := phase == Phase.RESTART and restart_type == Restart.CORNER and receiver != null \
			and flat_distance(ball.position, receiver.position) > CROSS_SHORTEST
	if receiver != null:
		var travel := flat_distance(ball.position, receiver.position) / 11.0
		var point := pitch.clamp_inside_lines(
				receiver.position + receiver.velocity * (travel * 0.8), 0.5)
		var to_point := flat(point - ball.position)
		var distance := maxf(to_point.length(), 0.5)
		direction = to_point / distance
		var arrival := lerpf(4.0, 8.0, power) * p.attributes.pass_firmness()
		speed = clampf(Kicks.ground_pass_speed(distance, arrival,
				pitch.surface, PASS_SPIN), 5.0, 24.0)
		pass_receiver = receiver.id
		_hand_over(receiver.id, seat_of(p.id))
	var sigma := deg_to_rad(p.attributes.pass_error()) * (1.0 + p.velocity.length() / 8.0)
	direction = SameMath.turned(direction, SameMath.bell(rng, 0.0, sigma))
	speed *= maxf(0.4, 1.0 + SameMath.bell(rng, 0.0, p.attributes.pass_weight_error()))
	var ground := direction * speed
	if cross:
		# A corner comes in high enough to be headed.
		var landing := ball.position + direction * flat_distance(ball.position, receiver.position)
		landing.y = CROSS_HEIGHT
		ball.velocity = Kicks.velocity_through(ball.position, landing, CROSS_SPEED)
		ball.spin = Vector3.ZERO
	else:
		ball.velocity = Vector3(ground.x, 0.5 + 0.03 * speed, ground.z)
		ball.spin = Ball.rolling_spin(ground) * PASS_SPIN
	passes[p.team] += 1
	events.append({"type": &"pass", "player": p.id, "receiver": pass_receiver})


func _kick_shot(p: PlayerSim, aim: Vector3, power: float) -> void:
	var goal_x := attack_dir[p.team] * pitch.half_length
	var speed := lerpf(16.0, 28.0, power) * p.attributes.shot_speed()
	var towards_goal := aim.x * attack_dir[p.team]
	var cross_z := INF
	if towards_goal > 0.2:
		cross_z = ball.position.z + aim.z * (goal_x - ball.position.x) / aim.x
	if absf(cross_z) > pitch.goal_half_width + 4.0:
		# Not aimed at the goal: a hard, rising kick where he points.
		ball.velocity = aim * speed + Vector3(0.0, 2.0 + 6.0 * power, 0.0)
		ball.spin = Vector3.ZERO
		events.append({"type": &"clearance", "player": p.id})
		return
	var inside := pitch.goal_half_width - 0.35
	var target := Vector3(goal_x, 0.2 + 1.5 * power * power, clampf(cross_z, -inside, inside))
	var distance := flat_distance(ball.position, target)
	# The harder he hits it, the faster he runs and the closer an opponent is,
	# the less he knows where it will go.
	var sigma := deg_to_rad(lerpf(SHOT_ERROR_SOFT, SHOT_ERROR_HARD, power)
			* p.attributes.shot_error()) \
			* (1.0 + p.velocity.length() / 10.0) * (1.0 + 0.5 * pressure_on(p))
	target.z += attack_dir[p.team] * distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma))
	target.y = maxf(Ball.RADIUS,
			target.y + distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma * 0.6)))
	ball.velocity = Kicks.velocity_through(ball.position, target, speed)
	ball.spin = Vector3(0.0, SameMath.bell(rng, 0.0, 6.0), 0.0)
	_shot_tick = tick_count
	_shot_side = attack_dir[p.team]
	shots[p.team] += 1
	events.append({"type": &"shot", "player": p.id})


## A penalty always goes at the goal. Aiming to one side picks that corner,
## no direction the middle; more power is faster, higher and less accurate.
func _kick_penalty(p: PlayerSim, aim: Vector3, power: float) -> void:
	var dir := attack_dir[p.team]
	var goal_x := dir * pitch.half_length
	var inside := pitch.goal_half_width - 0.5
	var across := 0.0
	if aim.length() > 0.1:
		var forward := aim.x * dir
		if forward > 0.2:
			across = clampf(ball.position.z + aim.z * absf(goal_x - ball.position.x) / forward,
					-inside, inside)
		elif absf(aim.z) > 0.3:
			across = signf(aim.z) * inside
	var target := Vector3(goal_x, 0.2 + 1.5 * power * power, across)
	var distance := flat_distance(ball.position, target)
	var speed := lerpf(15.0, 27.0, power) * p.attributes.shot_speed()
	var sigma := deg_to_rad(lerpf(1.0, 4.0, power) * lerpf(1.6, 0.7, p.attributes.shooting))
	target.z += attack_dir[p.team] * distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma))
	target.y = maxf(Ball.RADIUS,
			target.y + distance * SameMath.tangent(SameMath.bell(rng, 0.0, sigma * 0.6)))
	ball.velocity = Kicks.velocity_through(ball.position, target, speed)
	ball.spin = Vector3.ZERO
	penalty_kick_tick = tick_count
	_shot_tick = tick_count
	_shot_side = dir
	if not shootout:
		shots[p.team] += 1
	events.append({"type": &"shot", "player": p.id, "penalty": true})


# --- goalkeeper -----------------------------------------------------------------

func _keeper_may_handle(p: PlayerSim) -> bool:
	# No hands after a ball played to him by a team-mate.
	if last_touch_team == p.team and _last_touch_deliberate:
		return false
	if controller >= 0 and players[controller].team == p.team:
		return false
	return pitch.in_penalty_area(p.position, -attack_dir[p.team])


func _keeper_save(p: PlayerSim) -> void:
	var relative_speed := (ball.velocity - p.velocity).length()
	var limit := p.attributes.max_catch_speed() * (0.8 if p.dive_time > 0.0 else 1.0)
	# The further he has to stretch and the harder the shot, the more likely
	# it is that he does not get a hand on it. How far he has to stretch is
	# how close the ball will pass him, not how far away it is right now.
	var reach := KEEPER_DIVE_REACH if p.dive_time > 0.0 else KEEPER_REACH
	var to_keeper := flat(p.position - ball.position)
	var passing := to_keeper.length()
	var approach := flat(ball.velocity - p.velocity)
	if approach.length() > 1.0:
		var along := maxf(0.0, to_keeper.dot(approach.normalized()))
		passing = sqrt(maxf(0.0, to_keeper.length_squared() - along * along))
	var high := maxf(0.0, ball.position.y - p.attributes.easy_catch_height())
	var stretch := sqrt(passing * passing + high * high) / reach
	var miss := (stretch - KEEPER_SURE_STRETCH) * clampf((relative_speed - 8.0) / 15.0, 0.0, 1.5) \
			* p.attributes.save_error()
	if rng.randf() < miss:
		p.touch_lock = 0.3
		events.append({"type": &"keeper_beaten", "player": p.id})
		return
	if not shootout:
		saves[p.team] += 1
	if relative_speed <= limit:
		held_by = p.id
		hold_time = 0.0
		ball.velocity = Vector3.ZERO
		ball.spin = Vector3.ZERO
		_register_touch(p, true)
		events.append({"type": &"catch", "player": p.id})
		return
	# Too hard to hold: push it away from the goal and to the side.
	var away := flat(ball.position - p.position)
	if away.length() < 0.01:
		away = Vector3(attack_dir[p.team], 0.0, 0.0)
	var normal := (away.normalized() + Vector3(attack_dir[p.team] * 0.6, 0.0, 0.0)).normalized()
	var normal_speed := ball.velocity.dot(normal)
	if normal_speed < 0.0:
		ball.velocity -= normal * (1.35 * normal_speed)
	ball.velocity = ball.velocity * 0.6 + Vector3(
			0.0, rng.randf_range(1.0, 3.0), rng.randf_range(-2.0, 2.0)) * _mirror(p.team)
	ball.spin = Vector3.ZERO
	p.touch_lock = 0.5
	_register_touch(p, false, false)
	events.append({"type": &"parry", "player": p.id})


func _update_held_ball() -> void:
	var keeper := players[held_by]
	ball.position = keeper.position + keeper.heading * 0.35 + Vector3(0.0, 1.1, 0.0)
	ball.velocity = keeper.velocity
	ball.spin = Vector3.ZERO
	hold_time += DT
	if phase != Phase.IN_PLAY:
		return
	if keeper.pending_action == PlayerCommand.Action.NONE and hold_time < KEEPER_MAX_HOLD_SECONDS:
		return
	var action := keeper.pending_action
	var aimed := action != PlayerCommand.Action.NONE and keeper.pending_aim.length() > 0.1
	var aim := keeper.pending_aim if aimed else keeper.heading
	var target_id := keeper.pending_target
	keeper.cancel_action()
	var receiver: PlayerSim = null
	if action == PlayerCommand.Action.PASS:
		if target_id >= 0 and players[target_id].team == keeper.team \
				and not players[target_id].sent_off:
			receiver = players[target_id]
		else:
			receiver = find_pass_target(keeper, aim, aimed)
	if receiver != null:
		# Throw it to his feet.
		var point := receiver.position + receiver.velocity * 0.6
		var distance := flat_distance(ball.position, point)
		ball.velocity = Kicks.velocity_through(ball.position,
				Vector3(point.x, 0.3, point.z), clampf(6.0 + distance * 0.55, 8.0, 20.0))
		pass_receiver = receiver.id
		_hand_over(receiver.id)
	else:
		# Kick it long.
		var direction := Vector3(1.0, 0.0, rng.randf_range(-0.4, 0.4)) * attack_dir[keeper.team]
		ball.velocity = direction.normalized() * 17.0 + Vector3(0.0, 9.0, 0.0)
		pass_receiver = -1
	held_by = -1
	keeper.touch_lock = 0.6
	_register_touch(keeper, false)
	events.append({"type": &"release", "player": keeper.id})


# --- ball and rules ---------------------------------------------------------------

func _step_ball() -> void:
	if held_by >= 0 or phase == Phase.RESTART:
		return
	for p in players:
		var c := _body_colliders[p.id]
		# The lower body is handled by touches, so only the upper body blocks.
		# A player who is sliding, lying on the ground or sent off blocks nothing.
		var low := 0.75 if p.touch_lock <= 0.0 else -100.0
		if p.sent_off or p.slide_time > 0.0 or (p.down_time > 0.0 and not p.is_keeper()):
			low = -100.0
		c.a = Vector3(p.position.x, low, p.position.z)
		c.b = Vector3(p.position.x, low + 0.8, p.position.z)
	var hits_before := ball.hit_count
	ball.step(DT, pitch, _body_colliders)
	if ball.hit_count != hits_before:
		_prediction_dirty = true
		if ball.last_hit_tag == &"body" and phase == Phase.IN_PLAY:
			var nearest := players[0]
			for p in players:
				if not p.sent_off and flat_distance(p.position, ball.position) \
						< flat_distance(nearest.position, ball.position):
					nearest = p
			_register_touch(nearest, false, false)
			events.append({"type": &"block", "player": nearest.id})
		elif ball.last_hit_tag != &"net" and ball.velocity.length() > 2.0:
			events.append({"type": &"hit", "tag": ball.last_hit_tag})


func _update_control() -> void:
	if controller < 0:
		return
	var p := players[controller]
	if held_by < 0 and flat_distance(p.position, ball.position) > CONTROL_LOST_DISTANCE:
		controller = -1
		return
	control_time += DT
	if phase == Phase.IN_PLAY:
		possession_ticks[p.team] += 1
	_hand_over(p.id)


func _check_rules() -> void:
	match phase:
		Phase.IN_PLAY:
			if shootout:
				_check_shootout_kick()
				return
			clock = minf(clock + DT, _period_seconds())
			for p in players:
				p.tire(DT / (half_seconds * 2.0))
			_update_advantage()
			if phase != Phase.IN_PLAY:
				return
			if held_by < 0:
				var side := pitch.goal_side(ball.position, Ball.RADIUS)
				if side != 0:
					_goal(side)
					return
				if pitch.is_over_touchline(ball.position, Ball.RADIUS):
					_ball_out_side()
					return
				if pitch.is_over_goal_line(ball.position, Ball.RADIUS):
					_ball_out_end()
					return
			if _time_is_up() and not _shot_on_its_way():
				_end_half()
		Phase.OUT:
			if phase_time >= _stoppage_seconds:
				if forfeited_by >= 0:
					_call_match_off()
				elif shootout:
					_after_shootout_kick()
				else:
					_start_restart(_next_restart_type, _next_restart_team, _next_restart_spot)
		Phase.GOAL:
			if phase_time >= GOAL_SECONDS:
				if forfeited_by >= 0:
					_call_match_off()
				elif _time_is_up():
					# It was the last shot of the half: no kick-off after it.
					_end_half()
				else:
					_start_restart(Restart.KICK_OFF, _next_restart_team, Vector3.ZERO)
		Phase.HALF_TIME:
			if phase_time >= HALF_TIME_SECONDS:
				if half >= 4 or (half == 2 and extra_half_seconds <= 0.0):
					_start_shootout()
					return
				half += 1
				clock = 0.0
				attack_dir[0] = -attack_dir[0]
				attack_dir[1] = -attack_dir[1]
				var first := _kick_off_team_first_half
				_start_restart(Restart.KICK_OFF, first if half % 2 == 1 else 1 - first,
						Vector3.ZERO)


## Real seconds of play in the period that is being played.
func _period_seconds() -> float:
	return half_seconds if half <= 2 else extra_half_seconds


## True once the time of the period has run out. It ends as soon as the ball
## that was on its way to the goal has got there or has been stopped.
func _time_is_up() -> bool:
	return half <= 4 and clock >= _period_seconds()


## True while a penalty or a shot may still go in: nobody has the ball or has
## played it on purpose since, and it comes nearer to the goal. A save, a
## block or the post sends it back; one that is only turned on its way still
## counts.
func _shot_on_its_way() -> bool:
	return _shot_tick >= 0 and controller < 0 and held_by < 0 \
			and (tick_count - _shot_tick) * DT < LAST_SHOT_SECONDS \
			and ball.velocity.x * _shot_side > LAST_SHOT_MIN_SPEED


func _team_attacking(side: int) -> int:
	return 0 if attack_dir[0] == float(side) else 1


func _goal(side: int) -> void:
	var team := _team_attacking(side)
	score[team] += 1
	phase = Phase.GOAL
	phase_time = 0.0
	controller = -1
	advantage_team = -1
	_next_restart_team = 1 - team
	var scorer := last_touch_player
	var own_goal := last_touch_team != team
	if own_goal and not _last_touch_deliberate and _last_played_by >= 0 \
			and players[_last_played_by].team == team:
		# A defender or the goalkeeper only got a touch on it: the goal belongs
		# to the attacker who played it.
		scorer = _last_played_by
		own_goal = false
	events.append({"type": &"goal", "team": team, "player": scorer, "own_goal": own_goal})
	var last_minute := half * 45 if half <= 2 else 90 + (half - 2) * 15
	goals.append({"minute": mini(floori(display_minutes()) + 1, last_minute), "team": team,
			"player": scorer, "own_goal": own_goal})
	_show_cards()


func _leave_play(type: Restart, team: int, spot: Vector3) -> void:
	if advantage_team >= 0 and team != advantage_team and type == Restart.KICK_IN:
		# The fouled team lost the ball over the line: the foul is given after all.
		_stop_for_foul(_advantage_offender, _advantage_spot, true)
		return
	if _time_is_up():
		# The last shot of the half has missed.
		_end_half()
		return
	advantage_team = -1
	phase = Phase.OUT
	phase_time = 0.0
	controller = -1
	pass_receiver = -1
	_stoppage_seconds = OUT_SECONDS
	_next_restart_type = type
	_next_restart_team = team
	_next_restart_spot = spot
	events.append({"type": &"out", "restart": type, "team": team})
	_show_cards()


func _ball_out_side() -> void:
	var team := 1 - last_touch_team if last_touch_team >= 0 else 0
	var limit := pitch.half_length - 0.5
	_leave_play(Restart.KICK_IN, team, Vector3(clampf(ball.position.x, -limit, limit), 0.0,
			signf(ball.position.z) * pitch.half_width))


func _ball_out_end() -> void:
	var side := signf(ball.position.x)
	var defending := 1 - _team_attacking(int(side))
	if last_touch_team == defending:
		var z_sign := 1.0 if ball.position.z >= 0.0 else -1.0
		_leave_play(Restart.CORNER, 1 - defending, Vector3(
				side * (pitch.half_length - 0.15), 0.0, z_sign * (pitch.half_width - 0.15)))
	else:
		_leave_play(Restart.GOAL_KICK, defending,
				Vector3(side * (pitch.half_length - 3.0), 0.0, 0.0))


func _end_half() -> void:
	controller = -1
	advantage_team = -1
	phase_time = 0.0
	_show_cards()
	if forfeited_by >= 0:
		_call_match_off()
	elif half == 1 or half == 3:
		phase = Phase.HALF_TIME
		events.append({"type": &"half_time"})
	elif needs_winner and score[0] == score[1]:
		# Level, and somebody has to win: on to extra time, or to penalties.
		phase = Phase.HALF_TIME
		var extra_time := half == 2 and extra_half_seconds > 0.0
		events.append({"type": &"extra_time" if extra_time else &"shootout"})
	else:
		phase = Phase.FULL_TIME
		events.append({"type": &"full_time"})


# --- penalty shoot-out ----------------------------------------------------------

func _start_shootout() -> void:
	shootout = true
	half = 5
	clock = 0.0
	_shootout_first = rng.randi_range(0, 1)
	_next_shootout_kick()


## The teams take turns, and every penalty is taken at the same goal.
func _next_shootout_kick() -> void:
	var team := _shootout_first if shootout_taken[0] == shootout_taken[1] \
			else 1 - _shootout_first
	attack_dir[team] = 1.0
	attack_dir[1 - team] = -1.0
	_start_restart(Restart.PENALTY, team, pitch.penalty_spot(1.0))


## Who takes the penalties of a team, in order: the outfield players from the
## best shot down, then the goalkeeper, then the first again.
func _shootout_takers(team: int) -> Array[PlayerSim]:
	var order: Array[PlayerSim] = []
	for i in range(team * TEAM_SIZE + 1, (team + 1) * TEAM_SIZE):
		if not players[i].sent_off:
			order.append(players[i])
	order.sort_custom(func(a: PlayerSim, b: PlayerSim) -> bool:
		return a.attributes.shooting > b.attributes.shooting \
				if a.attributes.shooting != b.attributes.shooting else a.id < b.id)
	order.append(keeper_of(team))
	return order


## A penalty of the shoot-out ends when the ball is in the goal, out of play
## or in the goalkeeper's hands, when anybody but the goalkeeper plays it
## again, or when its time is up.
func _check_shootout_kick() -> void:
	var team := restart_team
	var scored := held_by < 0 and pitch.goal_side(ball.position, Ball.RADIUS) == 1
	var over := scored or held_by >= 0 \
			or pitch.is_over_touchline(ball.position, Ball.RADIUS) \
			or pitch.is_over_goal_line(ball.position, Ball.RADIUS) \
			or phase_time >= SHOOTOUT_KICK_SECONDS \
			or (last_touch_tick > _restart_kick_tick
			and last_touch_player != keeper_of(1 - team).id)
	if not over:
		return
	shootout_taken[team] += 1
	if scored:
		shootout_score[team] += 1
	events.append({"type": &"shootout_kick", "team": team, "player": restart_taker,
			"scored": scored})
	phase = Phase.OUT
	phase_time = 0.0
	controller = -1
	_stoppage_seconds = SHOOTOUT_PAUSE_SECONDS


func _after_shootout_kick() -> void:
	# It is decided as soon as one team cannot be caught any more. After five
	# penalties each that is the first pair of which only one goes in.
	var kicks := maxi(SHOOTOUT_KICKS, maxi(shootout_taken[0], shootout_taken[1]))
	for team in 2:
		var other := 1 - team
		if shootout_score[team] > shootout_score[other] + kicks - shootout_taken[other]:
			held_by = -1
			phase = Phase.FULL_TIME
			phase_time = 0.0
			events.append({"type": &"full_time"})
			return
	_next_shootout_kick()


func _roll_attributes(p: PlayerSim) -> void:
	var a := p.attributes
	a.pace = 0.6 + rng.randf_range(-0.12, 0.12)
	a.acceleration = 0.6 + rng.randf_range(-0.12, 0.12)
	a.control = 0.6 + rng.randf_range(-0.12, 0.12)
	a.passing = 0.6 + rng.randf_range(-0.12, 0.12)
	a.shooting = 0.6 + rng.randf_range(-0.12, 0.12)
	a.stamina = 0.6 + rng.randf_range(-0.12, 0.12)
	a.handling = 0.6 + rng.randf_range(-0.12, 0.12)
	if Formation.is_forward(p.role):
		a.shooting += 0.1
		a.pace += 0.05
	# These follow from what has been rolled.
	a.strength = a.stamina
	a.jumping = a.acceleration
	a.heading = (a.control + a.shooting) * 0.5
