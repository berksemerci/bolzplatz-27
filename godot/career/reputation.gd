# SPDX-License-Identifier: GPL-2.0-or-later
class_name Reputation
extends RefCounted
## What the town thinks of the person's team in a career, from 0 to 100. A
## win and a promotion raise it, a defeat and a relegation lower it.
##
## It cannot be bought, and neither can what it brings: with a good name
## somebody opens a kiosk at the ground, then a better one, and businesses
## put up advertising boards. All of them bring money in, and all of them
## leave again when the name is gone. So a team that wins is helped to win
## more, and one that loses falls further behind.

const MOST := 100
const WIN := 6
const DRAW := 1
const DEFEAT := -5
const PROMOTION := 15
const RELEGATION := -30
## The reputation at which each kiosk opens and each advertiser comes.
const KIOSKS: Array[int] = [25, 50, 80]
const ADVERTS: Array[int] = [35, 50, 65, 85]
## They go again when it has fallen this far below that.
const PATIENCE := 10
const KIOSK_NAMES: PackedStringArray = ["None", "Tea table", "Wooden hut", "Proper kiosk"]

var value := 0
## Which kiosk there is, and how many advertising boards.
var kiosk := 0
var adverts := 0
## What came or went with the last change, a sentence each.
var news: Array[String] = []
## The kiosk and the boards as they were when a match was last played at home.
var seen_kiosk := 0
var seen_adverts := 0


## A match that was won (1), drawn (0) or lost (-1).
func take_match(outcome: int) -> void:
	_change([DEFEAT, DRAW, WIN][signi(outcome) + 1])


## The end of a season with a promotion (1), a relegation (-1) or neither.
func take_season(move: int) -> void:
	if move != 0:
		_change(PROMOTION if move > 0 else RELEGATION)


## What could come next and at what reputation, in a sentence, or "".
func outlook() -> String:
	var found: Array[Array] = []
	if kiosk < KIOSKS.size():
		found.append([KIOSKS[kiosk], "A kiosk opens" if kiosk == 0 else "A better kiosk opens"])
	if adverts < ADVERTS.size():
		found.append([ADVERTS[adverts], "An advertiser comes" if adverts == 0
				else "Another advertiser comes"])
	if found.is_empty():
		return ""
	var next: Array = found[0]
	if found.size() > 1 and found[1][0] < next[0]:
		next = found[1]
	return "%s at %d." % [next[1], next[0]]


func to_dict() -> Dictionary:
	return {"value": value, "kiosk": kiosk, "adverts": adverts, "news": news,
			"seen_kiosk": seen_kiosk, "seen_adverts": seen_adverts}


static func from_dict(values: Dictionary) -> Reputation:
	var made := Reputation.new()
	made.value = clampi(SavedValues.whole(values, "value"), 0, MOST)
	made.kiosk = clampi(SavedValues.whole(values, "kiosk"), 0, KIOSKS.size())
	made.adverts = clampi(SavedValues.whole(values, "adverts"), 0, ADVERTS.size())
	made._settle()
	made.news.clear()
	made.seen_kiosk = SavedValues.whole(values, "seen_kiosk")
	made.seen_adverts = SavedValues.whole(values, "seen_adverts")
	var said: Variant = values.get("news", [])
	if said is Array:
		for line: Variant in said:
			made.news.append(str(line))
	return made


func _change(by: int) -> void:
	value = clampi(value + by, 0, MOST)
	news.clear()
	_settle()


## Lets come and go what this reputation brings.
func _settle() -> void:
	var had_kiosk := kiosk
	var had_adverts := adverts
	kiosk = _reached(KIOSKS, kiosk)
	adverts = _reached(ADVERTS, adverts)
	if kiosk > had_kiosk:
		news.append("A kiosk opens at your ground." if had_kiosk == 0
				else "Your ground gets a better kiosk.")
	elif kiosk < had_kiosk:
		news.append("The kiosk at your ground closes." if kiosk == 0
				else "Your ground has to make do with a smaller kiosk.")
	if adverts > had_adverts:
		news.append("A new advertiser puts up a board.")
	elif adverts < had_adverts:
		news.append("An advertiser takes down a board.")


func _reached(marks: Array[int], had: int) -> int:
	var now := had
	while now < marks.size() and value >= marks[now]:
		now += 1
	while now > 0 and value < marks[now - 1] - PATIENCE:
		now -= 1
	return now
