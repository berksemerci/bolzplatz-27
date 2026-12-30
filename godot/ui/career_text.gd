# SPDX-License-Identifier: GPL-2.0-or-later
class_name CareerText
extends RefCounted
## How the screens of a career write down what it knows: ratings in points
## from 0 to 100, how much one has changed, and matches and goals.

const UP := Color("5cc99a")
const DOWN := Color("ee8a78")
## What stands for a change there has not been.
const NO_CHANGE := "–"
## What the years do to a player, for whoever has to choose between two.
const AGES_NOTE := "Players get better until %d. Their bodies hold until %d and then give " \
		+ "way. The season at %d is the last."
const WORTH_NOTE := "Worth: his overall, more for each year under %d, less for each year over."
const MONTHS: PackedStringArray = [
	"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


static func ages_note() -> String:
	return AGES_NOTE % [Development.GROWN_UP, Development.BODY_HOLDS, Development.LAST_AGE]


## What the worth of a player is made of.
static func worth_note() -> String:
	return WORTH_NOTE % Development.GROWN_UP


## What there is to say about the last summer of a player: how his season went,
## and what that did to what he learned.
static func form_note(member: CareerPlayer) -> String:
	# Whoever stops has nothing left to learn.
	if member.retiring:
		return ""
	match SeasonForm.title(member.form):
		"Good season":
			return "He had a good season and learned faster for it."
		"Poor season":
			return "He had a poor season and learned more slowly."
	return ""


## A rating as it is shown everywhere: whole points.
static func points(rating: float) -> String:
	return str(roundi(rating * 100.0))


## By how much a rating changed, in points with one decimal: "+1.6", "-0.8",
## or a dash for nothing worth naming.
static func change(by: float) -> String:
	return "%+.1f" % (by * 100.0) if absf(by) >= 0.0005 else NO_CHANGE


## Green for a gain, red for a loss, grey for neither.
static func change_colour(by: float) -> Color:
	if absf(by) < 0.0005:
		return UiTheme.DUST
	return UP if by > 0.0 else DOWN


## "1 match", "12 matches", "1 goal", "3 goals".
static func matches(count: int) -> String:
	return "%d match%s" % [count, "" if count == 1 else "es"]


static func goals(count: int) -> String:
	return "%d goal%s" % [count, "" if count == 1 else "s"]


static func seasons(count: int) -> String:
	return "%d season%s" % [count, "" if count == 1 else "s"]


## "Goalkeeper", "Defender" or "Forward".
static func kind(member: CareerPlayer) -> String:
	return TeamDraft.KIND_NAMES[int(member.group())]


## Who somebody is, in a line: "Forward  ·  17 years".
static func about(member: CareerPlayer) -> String:
	return "%s  ·  %d years" % [kind(member), member.age]


## "stay up" for "Stay up": a target within a sentence.
static func lower(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## The name of a division; one there is not counts as the nearest there is.
static func division(index: int) -> String:
	return Season.DIVISION_NAMES[clampi(index, 0, Season.DIVISION_NAMES.size() - 1)]


## "1st, First Division": where a team finished.
static func finish(entry: Dictionary) -> String:
	return "%s, %s" % [Season.ordinal(entry["position"]), division(entry["division"])]


## A moment as the clock of this machine shows it: "26 Dec 2026, 14:05".
static func moment(unix_time: int) -> String:
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	var when := Time.get_datetime_dict_from_unix_time(unix_time + bias * 60)
	return "%d %s %d, %02d:%02d" % [when["day"], MONTHS[clampi(int(when["month"]) - 1, 0, 11)],
			when["year"], when["hour"], when["minute"]]


## An amount of money: "2,450 coins". The town has a currency of its own.
static func money(amount: int) -> String:
	return "%s coin%s" % [thousands(amount), "" if amount == 1 else "s"]


## A whole number with a comma between the thousands.
static func thousands(amount: int) -> String:
	var digits := str(absi(amount))
	var written := ""
	while digits.length() > 3:
		written = "," + digits.right(3) + written
		digits = digits.left(-3)
	return ("-" if amount < 0 else "") + digits + written
