# SPDX-License-Identifier: GPL-2.0-or-later
class_name SavedValues
extends RefCounted
## Reads the values of a saved career. JSON knows one kind of number and a
## file can hold anything, so every value is asked for by the kind it should
## be, and one of another kind gives the fallback and no error.


static func whole(values: Dictionary, key: String, fallback := 0) -> int:
	var value: Variant = values.get(key)
	return int(value) if value is float or value is int else fallback


static func number(values: Dictionary, key: String, fallback := 0.0) -> float:
	var value: Variant = values.get(key)
	return float(value) if value is float or value is int else fallback


static func text(values: Dictionary, key: String, fallback := "") -> String:
	var value: Variant = values.get(key)
	return value if value is String else fallback


static func flag(values: Dictionary, key: String, fallback := false) -> bool:
	var value: Variant = values.get(key)
	return value if value is bool else fallback


## The list under this key, or an empty one.
static func list(values: Dictionary, key: String) -> Array:
	var value: Variant = values.get(key)
	return value if value is Array else []


## The dictionary under this key, or an empty one.
static func object(values: Dictionary, key: String) -> Dictionary:
	var value: Variant = values.get(key)
	return value if value is Dictionary else {}


## The dictionaries of the list under this key; whatever else is in the list
## is left out.
static func objects(values: Dictionary, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in list(values, key):
		if entry is Dictionary:
			result.append(entry)
	return result


## A number as it comes back from a file: with three decimals. A rating that
## is kept this way is the same number before and after it was saved, which
## a number with all its decimals is not.
static func thousandth(value: float) -> float:
	return roundf(value * 1000.0) / 1000.0
