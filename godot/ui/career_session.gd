# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerSession
extends SeasonSession
## A career as somebody plays it through the screens. To the hub it is a
## season like any other, with two sheets more, the squad and the club, and
## with a summer in place of the next season. Every change is saved at once.
##
## `career.season` is another season after every summer; `season` follows it.

var career: Career
## Where the career is saved, or null for one that is not.
var store: CareerStore
## What went wrong when the career was saved last, or "".
var problem := ""


func _init(of: Career = null, kept_in: CareerStore = null) -> void:
	super(of.season if of != null else null)
	career = of
	store = kept_in
	on_changed = _on_season_changed
	if career != null:
		half_seconds = career.half_seconds
		level = career.level


## Saves the career. Called after everything that changes it, the squad and
## the steps of the summer included.
func save() -> void:
	if store != null:
		problem = store.save_career(career)


## True from the end of a season to the start of the next one.
func is_summer() -> bool:
	return career.due() != Career.Stage.SEASON


## Finishes the step of the summer that is due, see Career.advance().
func next_step(with_defaults := true) -> void:
	career.advance(with_defaults)
	_follow()


## Finishes the summer in one go. The seasons of a career are never made any
## other way.
func advance() -> bool:
	if not career.finish_summer():
		return false
	_follow()
	return true


func extra_sheets() -> Array[HubSheet]:
	return [CareerSquadSheet.new(self), CareerClubSheet.new(self)]


## The target of the season and how it stands, or that the career could not
## be saved.
func note() -> String:
	if problem != "":
		return "Not saved: %s" % problem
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
		return "No match has been played yet"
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


func _on_season_changed(_changed: Season) -> void:
	save()


## Shows the season the career plays now, and saves.
func _follow() -> void:
	if season != career.season:
		season = career.season
		_forget_last_match()
	_tell_changed()
