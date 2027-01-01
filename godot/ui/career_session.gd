# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerSession
extends SeasonSession
## A career as somebody plays it through the screens. To the hub it is a
## season like any other, with three sheets more, the squad, the club and the
## ground, and with a summer in place of the next season. Every change is saved
## at once.
##
## `career.season` is another season after every summer; `season` follows it.

var career: Career
## Where the career is saved, or null for one that is not.
var store: CareerStore


func _init(of: Career = null, kept_in: CareerStore = null) -> void:
	super(of.season if of != null else null)
	career = of
	store = kept_in
	if career != null:
		half_seconds = career.half_seconds
		level = career.level


## Saves the career. Called after everything that changes it, the squad and
## the steps of the summer included.
func save() -> void:
	if store != null:
		problem = store.save_career(career)


## Changes how long a half lasts and how well the computer plays, from the
## next match on.
func set_matches(seconds: float, computer: int) -> void:
	career.half_seconds = seconds
	career.level = computer
	half_seconds = seconds
	level = computer
	save()


## True from the end of a season to the start of the next one.
func is_summer() -> bool:
	return career.due() != Career.Stage.SEASON


## Finishes the step of the summer that is due, see Career.advance().
func next_step(with_defaults := true) -> void:
	career.advance(with_defaults)
	_follow()


## Finishes the summer in one go, see Career.finish_summer(). The seasons of
## a career are never made any other way.
func advance(with_defaults := true) -> bool:
	if not career.finish_summer(with_defaults):
		return false
	_follow()
	return true


## What the career would decide for the person if the summer was finished now,
## in a sentence, or "" if nothing is left to decide. `with_defaults` says
## whether it would take the newcomers it would take itself.
func left_to_career(with_defaults := true) -> String:
	if career.own_team() == null or not is_summer():
		return ""
	if career.due() == Career.Stage.OFFERS:
		var from := PackedStringArray()
		for offer in career.offers():
			from.append(career.team(offer.team_id).name)
		if from.is_empty():
			return ""
		return "The offer%s of %s %s turned down." % ["" if from.size() == 1 else "s",
				" and ".join(from), "is" if from.size() == 1 else "are"]
	if career.due() != Career.Stage.NEWCOMERS:
		return "The career chooses which newcomers join your team and for whom, and turns down " \
				+ "every offer of a swap."
	var come := PackedStringArray()
	var go := PackedStringArray()
	for signing in career.suggested_signings():
		if with_defaults:
			come.append(signing[0].data.name)
			go.append(signing[1].data.name)
	if come.is_empty():
		return "No newcomer joins your team, and every offer of a swap is turned down."
	return "%s join%s your team for %s, and every offer of a swap is turned down." % [
			" and ".join(come), "s" if come.size() == 1 else "", " and ".join(go)]


## At home is what the person has built.
func home_scene() -> StageShot:
	var own := career.own_team()
	return StageShot.line_up(own, career.home_ground()) if own != null else null


func take_formation(kind: Formation.Kind) -> void:
	career.set_formation(kind)
	save()


func purse() -> String:
	return CareerText.money(career.money) if career.own_team() != null else ""


func extra_sheets() -> Array[HubSheet]:
	var sheets: Array[HubSheet] = [CareerSquadSheet.new(self), CareerClubSheet.new(self)]
	if career.own_team() != null:
		sheets.append(CareerGroundSheet.new(self))
	return sheets


## At home the person's team plays on the ground it has built.
func make_setup() -> MatchSetup:
	var setup := super()
	if setup != null and setup.teams[0].id == career.own_id:
		setup.ground = career.home_ground()
		setup.crowd = career.crowd(season.day)
		setup.time_of_day = season.time_on(season.day, setup.ground.times())
		setup.news = _news_of_the_ground()
		setup.news_outside = _news_outside()
	return setup


## What the camera shows before the match: what has been built and what the
## reputation has brought since the last match at home.
func _news_of_the_ground() -> Array[Dictionary]:
	var home := career.home
	var found: Array[Dictionary] = []
	for part in home.fresh():
		# Where benches have made room for a stand there are none to show.
		var step := home.steps[part]
		if part == HomeGround.Part.BENCHES and Seating.benches(career.home_ground(), step).size() \
				< (Seating.BENCHES[step - 1] as Array).size():
			continue
		var view: Array = GroundTour.view(part, home.steps[part])
		found.append(GroundTour.stop(view[0], view[1], "%s: %s" % [HomeGround.PARTS[part]["name"],
				CareerText.lower(HomeGround.step_name(part, home.steps[part], home.floor))]))
	var fame := career.reputation
	if fame.adverts > fame.seen_adverts:
		found.push_front(GroundTour.stop(GroundTour.ADVERTS_VIEW[0], GroundTour.ADVERTS_VIEW[1],
				"Another advertiser" if fame.seen_adverts > 0 else "The first advertiser"))
	if fame.kiosk > fame.seen_kiosk and not Seating.is_kiosk_behind(career.home_ground()):
		found.push_front(GroundTour.stop(GroundTour.KIOSK_VIEW[0], GroundTour.KIOSK_VIEW[1],
				"Kiosk: %s" % CareerText.lower(Reputation.KIOSK_NAMES[fame.kiosk])))
	return found


## What is new behind the stands: the camera passes it as the teams come in.
func _news_outside() -> String:
	var fame := career.reputation
	if fame.kiosk <= fame.seen_kiosk or not Seating.is_kiosk_behind(career.home_ground()):
		return ""
	return CareerText.lower(Reputation.KIOSK_NAMES[fame.kiosk])


## Builds up the ground and saves, see Career.build().
func build(wanted: Array[int], floor := HomeGround.Floor.COURT,
		corners := Seating.Shape.ANGULAR) -> bool:
	if not career.build(wanted, floor, corners):
		return false
	save()
	return true


## What the match brought in.
func result_note() -> String:
	if last_result == null or career.own_team() == null:
		return ""
	if last_result.given_up:
		return "No money for a match that was given up."
	var said := PackedStringArray()
	var lines := career.latest_income()
	if not lines.is_empty():
		said.append("It brought in %s." % CareerText.money(Earnings.sum(lines)))
	said.append_array(PackedStringArray(career.reputation.news))
	return " ".join(said)


## Who has stopped and who has his place, and who plays his last season.
func opening_news() -> Array[String]:
	var lines: Array[String] = []
	for entry in career.retirements():
		if entry["team"] == career.own_id and entry["follower"] != "":
			lines.append("%s has stopped. %s, %d, from your own youth has his place." % [
					entry["name"], entry["follower"], Development.YOUNGEST])
	var last := PackedStringArray()
	for member in career.last_seasons():
		last.append(member.data.name)
	if not last.is_empty():
		var names := last[-1]
		if last.size() > 1:
			names = "%s and %s" % [", ".join(last.slice(0, -1)), names]
		lines.append("At %d, this is the last season of %s." % [Development.LAST_AGE, names])
	return lines


## The target of the season and how it stands.
func note() -> String:
	if career.target.is_empty():
		return ""
	return "Target: %s  ·  %s" % [CareerText.lower(career.target["text"]), CareerText.lower(
			standing())]


## How the person's team stands against its target: "Now 3rd, on course".
func standing() -> String:
	if career.target.is_empty():
		return ""
	var wanted: int = career.target["position"]
	if is_summer():
		var report := career.season_report()
		return "" if report.is_empty() else "Finished %s: %s" % [
				Season.ordinal(report["position"]), "met" if report["met"] else "missed"]
	if season.day == 0:
		return "No match played yet"
	var place := season.own_league().position_of(season.own_id)
	if place <= wanted:
		return "Now %s, on course" % Season.ordinal(place)
	return "Now %s, %d place%s short" % [Season.ordinal(place), place - wanted,
			"" if place - wanted == 1 else "s"]


## 1 if the team is on course for its target or has met it, -1 if it is
## behind or has missed it, and 0 before the first match.
func course() -> int:
	if career.target.is_empty():
		return 0
	if is_summer():
		var report := career.season_report()
		return 0 if report.is_empty() else (1 if report["met"] else -1)
	if season.day == 0:
		return 0
	return 1 if season.own_league().position_of(season.own_id) <= int(career.target["position"]) \
			else -1


func review_note() -> String:
	if career.due() == Career.Stage.SUMMARY:
		return "See how it ended, and go on to the summer."
	return "The next step of the summer: %s." % Career.stage_title(career.due()).to_lower()


## The first step of the summer is the end of the season; the others have a
## screen of their own.
func review_name() -> String:
	return super() if career.due() == Career.Stage.SUMMARY else "On with the summer"


## Whoever stopped in the middle of the summer goes on there.
func is_in_review() -> bool:
	return is_summer() and career.due() != Career.Stage.SUMMARY


func review() -> UiScreen:
	if career.due() == Career.Stage.SUMMARY:
		var end := CareerEndScreen.new()
		end.session = self
		return end
	return SummerScreen.new(self)


## Shows the season the career plays now, and saves.
func _follow() -> void:
	if season != career.season:
		season = career.season
		_forget_last_match()
	save()
