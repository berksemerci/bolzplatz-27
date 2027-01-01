# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Quick match report: plays real AI-against-AI matches between teams of
## different strength and prints, for each gap in rating, what came of them
## next to what QuickMatch makes of the same pairings. The constants of
## QuickMatch are fitted to this report.
##
## Run it from the godot folder:
##
##   godot --headless --path . --script res://tools/quick_match_report.gd -- [matches] [options]
##
## `matches` is the number of real matches per gap, 120 if left out; with 0
## only the quick model is run. A real match takes some seconds, so a report
## worth fitting to takes an hour. The options:
##
##   --threads=N     play on N threads at a time; 4 if left out
##   --first=N       start every row with its match number N, not with 0: a
##                   second run then plays matches the first one did not
##   --save=FILE     also write every real match to FILE, one line of JSON each
##   --load=A,B,...  do not play: read the real matches from files written
##                   with --save, and print the report for all of them
##
## The rows up to a gap of 0.20 are played by the teams that come with the
## game: every pair whose ratings lie that far apart, in turn, one match at
## home and one away. For the wider gaps a team of the upper half and one of
## the lower half are moved apart, all ratings of all players by the same
## amount, until the gap is the one wanted. Match m of a row is played with a
## seed of its own, and the simulation is deterministic: two runs print the
## same report unless the simulation or the teams changed in between.

const GAPS: Array[float] = [0.0, 0.05, 0.10, 0.15, 0.20, 0.30, 0.40]
## How far the gap of a pair may be from the gap of its row.
const TOLERANCE := 0.0125
## The widest gap for which there are pairs among the teams of the game.
const WIDEST_OWN_GAP := 0.20
const HALF_SECONDS := 150.0
const SEED_STEP := 101
## Quick results per gap. They cost next to nothing.
const QUICK_MATCHES := 20000
const QUICK_SEED := 2027
## A guard against a match that never ends. No real one takes this many ticks.
const MAX_TICKS := 400000
## A line of progress is printed every time each thread has played this many.
const PROGRESS_STEP := 25
const ROLE_NAMES: Array[String] = ["goalkeeper", "defenders", "midfielders", "forwards"]


## One real match to play, and what came of it.
class Job:
	var row := 0
	var pair := 0
	var strong: TeamData
	var weak: TeamData
	var strong_at_home := true
	var seed_value := 0
	var result: MatchResult


## What is counted over the matches of one row, seen from the stronger team:
## index 0 is the stronger team, 1 the weaker one.
class Tally:
	var matches := 0
	var gap_sum := 0.0
	var goals: Array[int] = [0, 0]
	var outcomes: Array[int] = [0, 0, 0]     # won, drawn, lost by the stronger team
	var difference_squares := 0.0
	var total_squares := 0.0
	var scores := {}                         # "2:1" -> how often
	var shots: Array[int] = [0, 0]
	var passes: Array[int] = [0, 0]
	var fouls: Array[int] = [0, 0]
	var yellow_cards: Array[int] = [0, 0]
	var red_cards: Array[int] = [0, 0]
	var possession := 0.0
	## The matches in which the stronger team was at home and those in which
	## it was away, and the goals it won them by, added up.
	var matches_at: Array[int] = [0, 0]
	var difference_at: Array[int] = [0, 0]
	## By kind of position: who scored, how often they won the ball, and how
	## many played there.
	var by_role: Array[int] = [0, 0, 0, 0]
	var won_by_role: Array[int] = [0, 0, 0, 0]
	var played_by_role: Array[int] = [0, 0, 0, 0]
	var own_goals := 0
	var by_quarter: Array[int] = [0, 0, 0, 0, 0, 0]

	func add(result: MatchResult, strong: TeamData, weak: TeamData, strong_at_home: bool) -> void:
		var side := 0 if strong_at_home else 1
		var sides: Array[int] = [side, 1 - side]
		var teams: Array[TeamData] = [strong, weak]
		matches += 1
		gap_sum += strong.rating() - weak.rating()
		var scored: Array[int] = [result.score[sides[0]], result.score[sides[1]]]
		for i in 2:
			goals[i] += scored[i]
			shots[i] += result.shots[sides[i]]
			passes[i] += result.passes[sides[i]]
			fouls[i] += result.fouls[sides[i]]
			yellow_cards[i] += result.yellow_cards[sides[i]]
			red_cards[i] += result.red_cards[sides[i]]
		outcomes[0 if scored[0] > scored[1] else (1 if scored[0] == scored[1] else 2)] += 1
		difference_squares += float((scored[0] - scored[1]) * (scored[0] - scored[1]))
		total_squares += float((scored[0] + scored[1]) * (scored[0] + scored[1]))
		var key := "%d:%d" % scored
		scores[key] = scores.get(key, 0) + 1
		possession += result.possession[sides[0]]
		matches_at[side] += 1
		difference_at[side] += scored[0] - scored[1]
		for goal in result.goals:
			@warning_ignore("integer_division")
			by_quarter[clampi((int(goal["minute"]) - 1) / 15, 0, 5)] += 1
			if goal["own_goal"]:
				own_goals += 1
				continue
			var scorer := teams[0 if goal["team"] == sides[0] else 1]
			for slot in MatchSim.TEAM_SIZE:
				if scorer.line_up()[slot].name == goal["scorer"]:
					by_role[kind_of(scorer.role_at(slot))] += 1
		for i in 2:
			for slot in MatchSim.TEAM_SIZE:
				var kind := kind_of(teams[i].role_at(slot))
				played_by_role[kind] += 1
				won_by_role[kind] += result.balls_won[sides[i]][slot]

	## Which of ROLE_NAMES a position is.
	static func kind_of(role: PlayerSim.Role) -> int:
		if role == PlayerSim.Role.KEEPER:
			return 0
		if Formation.is_defender(role):
			return 1
		return 3 if Formation.is_forward(role) else 2

	func mean_gap() -> float:
		return gap_sum / maxi(matches, 1)

	## By how many goals per match the stronger team did better at home than
	## away.
	func home_advantage() -> float:
		return float(difference_at[0]) / maxi(matches_at[0], 1) \
				- float(difference_at[1]) / maxi(matches_at[1], 1)

	func per_match(count: float) -> float:
		return count / maxi(matches, 1)

	func share(count: int) -> float:
		return 100.0 * count / maxi(matches, 1)

	## How far the goal difference scatters around its mean.
	func difference_spread() -> float:
		var mean := per_match(goals[0] - goals[1])
		return sqrt(maxf(per_match(difference_squares) - mean * mean, 0.0))

	## How far the number of goals in a match scatters around its mean.
	func total_spread() -> float:
		var mean := per_match(goals[0] + goals[1])
		return sqrt(maxf(per_match(total_squares) - mean * mean, 0.0))

	## The most frequent scores, the most frequent one first.
	func common_scores(count: int) -> String:
		var keys := scores.keys()
		keys.sort_custom(func(a: String, b: String) -> bool:
			return scores[a] > scores[b] or (scores[a] == scores[b] and a < b))
		var parts: Array[String] = []
		for key: String in keys.slice(0, count):
			parts.append("%s %.0f%%" % [key, share(scores[key])])
		return ", ".join(parts)


var matches := 120
var threads := 4
var first := 0
var save_file := ""
var load_files: Array[String] = []
## For each row the pairs that play it: [stronger team, weaker team].
var pairs: Array[Array] = []


func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--threads="):
			threads = clampi(int(argument.get_slice("=", 1)), 1, 32)
		elif argument.begins_with("--first="):
			first = maxi(0, int(argument.get_slice("=", 1)))
		elif argument.begins_with("--save="):
			save_file = argument.get_slice("=", 1)
		elif argument.begins_with("--load="):
			load_files.assign(argument.get_slice("=", 1).split(",", false))
		elif argument.is_valid_int():
			matches = maxi(0, int(argument))
	for gap in GAPS:
		pairs.append(pairs_for(gap))
	var real: Array[Tally] = []
	if not load_files.is_empty():
		var jobs := _read_files()
		real = _tallies_of(jobs)
		print("Quick match report: %d real matches read from %d files" % [
				jobs.size(), load_files.size()])
	elif matches > 0:
		var started := Time.get_ticks_msec()
		var jobs := _jobs()
		_play_all(jobs)
		real = _tallies_of(jobs)
		if save_file != "":
			_write_file(jobs)
		print("Quick match report: matches %d to %d of every gap, 2 x %.0f s, %d threads, %.0f s"
				% [first, first + matches - 1, HALF_SECONDS, threads,
				(Time.get_ticks_msec() - started) / 1000.0])
	else:
		print("Quick match report: the quick model only")
	var quick := _quick_tallies()
	_print_results(real, quick)
	_print_figures(real, quick)
	_print_goals(real, quick)
	quit()


## The pairs of teams whose ratings lie `gap` apart, the stronger one first.
## The tests of QuickMatch use the same pairs.
static func pairs_for(gap: float) -> Array[Array]:
	var teams := TeamDatabase.built_in_teams()
	teams.sort_custom(func(a: TeamData, b: TeamData) -> bool: return a.rating() > b.rating())
	var result: Array[Array] = []
	@warning_ignore("integer_division")
	var half := teams.size() / 2
	if gap <= WIDEST_OWN_GAP + 0.001:
		for i in teams.size():
			for j in range(i + 1, teams.size()):
				if absf(teams[i].rating() - teams[j].rating() - gap) <= TOLERANCE:
					result.append([teams[i], teams[j]])
		return result
	for i in half:
		for j in range(half, teams.size()):
			var apart := (gap - (teams[i].rating() - teams[j].rating())) / 2.0
			result.append([shifted(teams[i], apart), shifted(teams[j], -apart)])
	return result


## A copy of a team with every rating of every player moved by `shift`.
static func shifted(source: TeamData, shift: float) -> TeamData:
	var team := TeamData.from_dict(source.to_dict())
	team.id = "%s%+.3f" % [source.id, shift]
	for player in team.players:
		for rating in PlayerAttributes.NAMES:
			player.attributes.set(rating, clampf(player.attributes.get(rating) + shift, 0.0, 1.0))
	return team


func _jobs() -> Array[Job]:
	var jobs: Array[Job] = []
	for row in GAPS.size():
		for m in range(first, first + matches):
			jobs.append(_job(row, m))
	return jobs


## Match number `m` of a row: the pairs take turns, and every other time
## round the stronger team is the away team.
func _job(row: int, m: int) -> Job:
	var count := pairs[row].size()
	var job := Job.new()
	job.row = row
	job.pair = m % count
	job.strong = pairs[row][job.pair][0]
	job.weak = pairs[row][job.pair][1]
	@warning_ignore("integer_division")
	job.strong_at_home = (m / count) % 2 == 0
	job.seed_value = (row * 100000 + m + 1) * SEED_STEP
	return job


## Plays all matches, every thread taking each `threads`-th one. A match only
## touches its own objects, so the threads do not get in each other's way and
## the results do not depend on how many there are.
func _play_all(jobs: Array[Job]) -> void:
	# The engine can crash when two threads are the first to run a line of a
	# script at the same time, so one short match is played before they start.
	var first_match := MatchSim.new(1)
	first_match.half_seconds = 20.0
	while first_match.phase != MatchSim.Phase.FULL_TIME:
		first_match.tick()
	var running: Array[Thread] = []
	for t in threads:
		var thread := Thread.new()
		thread.start(_play_share.bind(jobs, t))
		running.append(thread)
	for thread in running:
		thread.wait_to_finish()


func _play_share(jobs: Array[Job], offset: int) -> void:
	for i in range(offset, jobs.size(), threads):
		var job := jobs[i]
		var setup := MatchSetup.new(job.strong, job.weak) if job.strong_at_home \
				else MatchSetup.new(job.weak, job.strong)
		setup.half_seconds = HALF_SECONDS
		setup.seed_value = job.seed_value
		var sim := setup.create_sim()
		while sim.phase != MatchSim.Phase.FULL_TIME and sim.tick_count < MAX_TICKS:
			sim.tick()
		job.result = MatchResult.from_sim(sim, setup)
		var done := i + threads
		if offset == 0 and done % (PROGRESS_STEP * threads) == 0 and done < jobs.size():
			print("  %d of %d matches" % [done, jobs.size()])


func _tallies_of(jobs: Array[Job]) -> Array[Tally]:
	var tallies: Array[Tally] = []
	for gap in GAPS:
		tallies.append(Tally.new())
	for job in jobs:
		tallies[job.row].add(job.result, job.strong, job.weak, job.strong_at_home)
	return tallies


## The same pairings, in the same turn, as quick results.
func _quick_tallies() -> Array[Tally]:
	var rng := RandomNumberGenerator.new()
	rng.seed = QUICK_SEED
	var tallies: Array[Tally] = []
	for row in GAPS.size():
		var tally := Tally.new()
		for m in QUICK_MATCHES:
			var job := _job(row, m)
			var result := QuickMatch.play(job.strong, job.weak, rng) if job.strong_at_home \
					else QuickMatch.play(job.weak, job.strong, rng)
			tally.add(result, job.strong, job.weak, job.strong_at_home)
		tallies.append(tally)
	return tallies


## One line of JSON per real match: its row, its pair, the two teams and
## their ratings, who was at home, the seed and the result.
func _write_file(jobs: Array[Job]) -> void:
	var file := FileAccess.open(save_file, FileAccess.WRITE)
	if file == null:
		print("%s could not be written" % save_file)
		return
	for job in jobs:
		file.store_line(JSON.stringify({
				"gap": GAPS[job.row], "row": job.row, "pair": job.pair,
				"strong": job.strong.id, "weak": job.weak.id,
				"strong_rating": snappedf(job.strong.rating(), 0.0001),
				"weak_rating": snappedf(job.weak.rating(), 0.0001),
				"strong_at_home": job.strong_at_home, "seed": job.seed_value,
				"result": job.result.to_dict()}))
	file.close()


## The matches of files written by _write_file. A line whose teams are not
## the ones this report would let play is left out: the teams have changed
## since.
func _read_files() -> Array[Job]:
	var jobs: Array[Job] = []
	var strangers := 0
	for file_name in load_files:
		var file := FileAccess.open(file_name, FileAccess.READ)
		if file == null:
			print("%s could not be read" % file_name)
			continue
		while not file.eof_reached():
			var line := file.get_line()
			if line.strip_edges() == "":
				continue
			var parsed: Variant = JSON.parse_string(line)
			if not parsed is Dictionary:
				continue
			var row := int(parsed.get("row", -1))
			var pair := int(parsed.get("pair", -1))
			if row < 0 or row >= GAPS.size() or pair < 0 or pair >= pairs[row].size() \
					or pairs[row][pair][0].id != parsed.get("strong") \
					or pairs[row][pair][1].id != parsed.get("weak"):
				strangers += 1
				continue
			var job := Job.new()
			job.row = row
			job.pair = pair
			job.strong = pairs[row][pair][0]
			job.weak = pairs[row][pair][1]
			job.strong_at_home = bool(parsed.get("strong_at_home", true))
			job.seed_value = int(parsed.get("seed", 0))
			job.result = MatchResult.from_dict(parsed.get("result", {}))
			jobs.append(job)
	if strangers > 0:
		print("%d matches left out: their teams are not the teams of this report" % strangers)
	return jobs


func _print_results(real: Array[Tally], quick: Array[Tally]) -> void:
	print("\nRESULTS (the stronger team first; spread: standard deviation)")
	print("%-5s %-6s %5s %7s %6s %8s %5s %5s %5s %7s %7s" % ["gap", "", "pairs", "matches",
			"goals", "against", "won", "drawn", "lost", "spread", "spread"])
	print("%-5s %-6s %5s %7s %6s %8s %5s %5s %5s %7s %7s" % ["", "", "", "", "", "", "", "",
			"", "of diff", "of sum"])
	for row in GAPS.size():
		for kind in 2:
			if kind == 0 and real.is_empty():
				continue
			var tally := real[row] if kind == 0 else quick[row]
			print("%-5s %-6s %5d %7d %6.2f %8.2f %4.0f%% %4.0f%% %4.0f%% %7.2f %7.2f" % [
					("%.2f" % GAPS[row]) if kind == 0 or real.is_empty() else "",
					"real" if kind == 0 else "quick", pairs[row].size(), tally.matches,
					tally.per_match(tally.goals[0]), tally.per_match(tally.goals[1]),
					tally.share(tally.outcomes[0]), tally.share(tally.outcomes[1]),
					tally.share(tally.outcomes[2]), tally.difference_spread(),
					tally.total_spread()])
	print("\nMOST FREQUENT SCORES (the stronger team first)")
	for row in GAPS.size():
		if not real.is_empty():
			print("%.2f real   %s" % [GAPS[row], real[row].common_scores(6)])
		print("%.2f quick  %s" % [GAPS[row], quick[row].common_scores(6)])


func _print_figures(real: Array[Tally], quick: Array[Tally]) -> void:
	print("\nFIGURES PER MATCH (the stronger team : the weaker team)")
	print("%-5s %-6s %8s %13s %11s %11s %11s %11s" % ["gap", "", "mean gap", "shots",
			"passes", "fouls", "yellow", "red"])
	for row in GAPS.size():
		for kind in 2:
			if kind == 0 and real.is_empty():
				continue
			var t := real[row] if kind == 0 else quick[row]
			print(("%-5s %-6s %8.3f %6.1f : %-4.1f %5.0f : %-3.0f %5.2f : %-4.2f %5.2f : %-4.2f "
					+ "%5.2f : %-4.2f  ball %2.0f%%") % [
					("%.2f" % GAPS[row]) if kind == 0 or real.is_empty() else "",
					"real" if kind == 0 else "quick", t.mean_gap(),
					t.per_match(t.shots[0]), t.per_match(t.shots[1]),
					t.per_match(t.passes[0]), t.per_match(t.passes[1]),
					t.per_match(t.fouls[0]), t.per_match(t.fouls[1]),
					t.per_match(t.yellow_cards[0]), t.per_match(t.yellow_cards[1]),
					t.per_match(t.red_cards[0]), t.per_match(t.red_cards[1]),
					100.0 * t.per_match(t.possession)])


## Who scores and when, and whether it helps to be the home team, over all
## rows together. The home advantage is measured row by row, because the
## stronger team is not at home equally often in all of them; a row in which it
## never played away, because there are more pairs than matches, says nothing.
func _print_goals(real: Array[Tally], quick: Array[Tally]) -> void:
	print("\nGOALS (all gaps together)")
	for kind in 2:
		if kind == 0 and real.is_empty():
			continue
		var goals := 0
		var own_goals := 0
		var by_role: Array[int] = [0, 0, 0, 0]
		var won: Array[int] = [0, 0, 0, 0]
		var played: Array[int] = [0, 0, 0, 0]
		var by_quarter: Array[int] = [0, 0, 0, 0, 0, 0]
		var home_advantage := 0.0
		var told := 0
		for t in (real if kind == 0 else quick):
			goals += t.goals[0] + t.goals[1]
			own_goals += t.own_goals
			if t.matches_at[0] > 0 and t.matches_at[1] > 0:
				home_advantage += t.home_advantage()
				told += 1
			for i in ROLE_NAMES.size():
				by_role[i] += t.by_role[i]
				won[i] += t.won_by_role[i]
				played[i] += t.played_by_role[i]
			for i in 6:
				by_quarter[i] += t.by_quarter[i]
		goals = maxi(goals, 1)
		var roles: Array[String] = []
		var winners: Array[String] = []
		for i in ROLE_NAMES.size():
			roles.append("%s %.1f%%" % [ROLE_NAMES[i], 100.0 * by_role[i] / goals])
			winners.append("%s %.3f and %.2f" % [ROLE_NAMES[i],
					float(by_role[i]) / maxi(played[i], 1), float(won[i]) / maxi(played[i], 1)])
		var quarters: Array[String] = []
		for i in 6:
			quarters.append("%.0f%%" % (100.0 * by_quarter[i] / goals))
		print("%-6s scored by: %s, own goals %.1f%%" % ["real" if kind == 0 else "quick",
				", ".join(roles), 100.0 * own_goals / goals])
		print("%-6s goals and balls won of one player in a match: %s" % ["", ", ".join(winners)])
		print("%-6s by quarter of an hour: %s" % ["", " ".join(quarters)])
		print("%-6s at home the stronger team wins by %+.2f goals more than away" % ["",
				home_advantage / maxi(told, 1)])
