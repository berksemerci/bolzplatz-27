# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerFace
extends RefCounted
## What a player looks like from the neck up: how his head is shaped, his skin,
## hair, brows and beard, and what the years have done to them.
##
## All of it follows from two numbers, his look (see PlayerLook) and his age,
## so nothing else has to be saved, and it is the same on every machine. The
## shape is a mixture of the traits that blender/players/traits.py has made for
## the head; FaceMaker builds the mesh from it.

## The traits every face has, each from -1 to 1. Faces depend on their order:
## new ones go to the end.
const TRAITS: PackedStringArray = [
	"head_wide", "head_deep", "head_high", "head_flat", "forehead_back",
	"face_long", "nose_long", "chin_long", "chin_out", "chin_wide", "jaw_wide", "jaw_low",
	"cheekbones", "cheeks", "under_chin", "temples", "forehead_round",
	"brow_ridge", "brow_high", "brow_tilt", "eyes_apart", "eyes_high", "eyes_deep",
	"eye_size", "eye_open", "eye_tilt", "lid_heavy", "bags",
	"nose_wide", "nose_bridge", "nose_out", "nose_root", "nose_up", "nose_hump", "nose_ball",
	"mouth_wide", "lip_upper", "lip_lower", "mouth_corners", "mouth_high", "mouth_out",
	"ear_size", "ear_out", "neck_wide", "throat", "nose_bent", "jaw_aside", "uneven",
	"hair_full", "hair_top"]
## So many traits of everybody are stronger than usual: they are what one
## remembers of a face.
const STRIKING := 4
const STRIKING_SIZE := 1.25
## These would look odd if they went as far as nose and chin do.
const CALM: Dictionary[String, float] = {
	"head_wide": 0.7, "head_deep": 0.7, "head_high": 0.7, "eyes_apart": 0.9, "nose_bent": 0.7,
	"jaw_aside": 0.5, "uneven": 0.7, "eye_open": 0.7, "mouth_corners": 0.8, "neck_wide": 0.8}

## The ages between which a beard comes.
const BEARD_FROM := 17.0
const BEARD_FULL := 23.0
## The age at which hair begins to turn grey, and the years until most of it
## is. Some are quicker than others.
const GREY_FROM := 30.0
const GREY_YEARS := 6.0
const LINES_FROM := 24.0
const LINES_YEARS := 11.0
const MOST_LINED := 0.62

## Faces are compared as they are at this age, before beard and grey hair
## have changed.
const YOUNG := 24.0
## Two faces that differ by less than this could be taken for each other.
const LEAST_DIFFERENCE := 0.85

## Some with fair skin have hair of these colours.
const FAIR := Color(0.72, 0.55, 0.3)
const RED := Color(0.5, 0.22, 0.09)

enum Beard { NONE, STUBBLE, MOUSTACHE, CHIN, SHORT, FULL }
## How many of a hundred men wear their beard like that.
const BEARDS: Array[int] = [30, 27, 5, 12, 16, 10]

var look := 0
var age := 25.0
## Trait to strength.
var shape: Dictionary[String, float] = {}
var skin: Color
var hair: Color
var eyes: Color
## How much of the hair is grey, from 0 to 1.
var grey := 0.0
## How far the hair has drawn back at the temples, in metres.
var receding := 0.0
var beard := Beard.NONE
## How much of a beard there is above the lip, on the chin and at the sides.
var beard_parts := Vector3.ZERO
## How dark a shaved beard shows.
var stubble := 0.0
## How thick the brows are, from 0 to 1.
var brows := 0.5
var freckles := 0.0
## How red the lips are, and the cheeks and the nose.
var lips := 0.5
var lined := 0.0


## The face that goes with a look at an age.
static func of(wanted_look: int, wanted_age: float) -> PlayerFace:
	var face := PlayerFace.new()
	face.look = wanted_look
	face.age = wanted_age
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([PlayerLook.face(wanted_look), "face"])
	face._choose_shape(rng)
	face._choose_colours(rng)
	face._choose_beard(rng)
	face._grow_old(rng)
	return face


## Gives new faces to those who look like somebody else among `players`, so that
## no two of them do. Skin, hair and boots stay. Returns how many were changed.
static func tell_apart(players: Array[PlayerData]) -> int:
	# Only those with the same skin and hair can be taken for each other.
	var alike: Dictionary[int, Array] = {}
	var changed := 0
	for player in players:
		var pair := posmod(player.look, PlayerLook.COUNT)
		if not alike.has(pair):
			alike[pair] = []
		var others: Array = alike[pair]
		var face := PlayerFace.of(player.look, YOUNG)
		var before := player.look
		while face.resembles(others):
			player.look = PlayerLook.with_face(player.look,
					hash([PlayerLook.face(player.look), others.size()]))
			face = PlayerFace.of(player.look, YOUNG)
		others.append(face)
		changed += int(player.look != before)
	return changed


## Whether somebody could take him for one of the others.
func resembles(others: Array) -> bool:
	for other: PlayerFace in others:
		if difference(other) < LEAST_DIFFERENCE:
			return true
	return false


## How different two faces are: 0 for the same one, about 1 for two strangers.
func difference(other: PlayerFace) -> float:
	var sum := 0.0
	for trait_name in TRAITS:
		var apart: float = shape.get(trait_name, 0.0) - other.shape.get(trait_name, 0.0)
		sum += apart * apart
	var far := sqrt(sum / TRAITS.size()) * 1.15
	far += _apart(skin, other.skin) + _apart(hair, other.hair)
	far += 0.12 * float(beard != other.beard) + 0.2 * absf(brows - other.brows)
	far += 0.4 * float(PlayerLook.hair_style(look) != PlayerLook.hair_style(other.look))
	return far


func _choose_shape(rng: RandomNumberGenerator) -> void:
	for trait_name in TRAITS:
		shape[trait_name] = rng.randf_range(-1.0, 1.0)
	for i in STRIKING:
		var trait_name := TRAITS[rng.randi_range(0, TRAITS.size() - 1)]
		shape[trait_name] = STRIKING_SIZE if shape[trait_name] > 0.0 else -STRIKING_SIZE
	for trait_name in CALM:
		shape[trait_name] *= CALM[trait_name]
	# Wide open eyes stare.
	shape["eye_open"] -= 0.15 + 0.2 * maxf(shape["eye_size"], 0.0)


func _choose_colours(rng: RandomNumberGenerator) -> void:
	var tone := PlayerLook.skin(look)
	skin = tone.lerp(Color(tone.r * 1.09, tone.g * 1.02, tone.b * 0.97)
			if rng.randf() < 0.5 else Color(tone.r * 0.95, tone.g * 0.96, tone.b * 0.99), rng.randf())
	skin = skin.darkened(maxf(0.0, rng.randf_range(-0.10, 0.16)))
	var colour := PlayerLook.hair(look)
	var light := smoothstep(0.55, 0.75, tone.get_luminance())
	var kind := rng.randf()
	if kind < 0.2 * light:
		hair = colour.lerp(FAIR, rng.randf_range(0.5, 1.0))
	elif kind < 0.32 * light:
		hair = colour.lerp(RED, rng.randf_range(0.5, 1.0))
	elif kind < 0.65:
		hair = colour.darkened(rng.randf_range(0.0, 0.45))
	else:
		hair = colour.lightened(rng.randf_range(0.0, 0.06))
	eyes = PlayerLook.eyes(look).lightened(rng.randf_range(0.0, 0.15))
	brows = rng.randf_range(0.15, 1.0)
	lips = rng.randf_range(0.2, 1.0)
	freckles = maxf(0.0, rng.randf_range(-1.2, 1.0)) * smoothstep(0.3, 0.7, tone.get_luminance())


func _choose_beard(rng: RandomNumberGenerator) -> void:
	var drawn := rng.randi_range(0, 99)
	for kind in BEARDS.size():
		drawn -= BEARDS[kind]
		if drawn < 0:
			beard = kind as Beard
			break
	var there := smoothstep(BEARD_FROM, BEARD_FULL, age)
	var strong := rng.randf_range(0.75, 1.0) * there
	stubble = rng.randf_range(0.05, 0.35) * there
	match beard:
		Beard.STUBBLE:
			beard_parts = Vector3(0.42, 0.45, 0.36) * strong
			stubble = 0.7 * there
		Beard.MOUSTACHE:
			beard_parts = Vector3(1.0, 0.0, 0.0) * strong
		Beard.CHIN:
			beard_parts = Vector3(1.0 if rng.randf() < 0.7 else 0.0, 1.0, 0.0) * strong
		Beard.SHORT:
			beard_parts = Vector3(0.72, 0.78, 0.66) * strong
			stubble = there
		Beard.FULL:
			beard_parts = Vector3(1.0, 1.0, 1.0) * strong
			stubble = there
	shape["beard"] = [0.0, 0.0, 0.12, 0.25, 0.3, 1.0][beard] * strong


func _grow_old(rng: RandomNumberGenerator) -> void:
	var pace := rng.randf_range(0.75, 1.15)
	grey = clampf((age - GREY_FROM + 0.7) / GREY_YEARS * pace, 0.0, 0.95)
	lined = clampf((age - LINES_FROM) / LINES_YEARS * rng.randf_range(0.7, 1.1), 0.0, 1.0) \
			* MOST_LINED
	shape["old"] = lined
	receding = maxf(0.0, rng.randf_range(-0.010, 0.012)) * smoothstep(20.0, 34.0, age)


static func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()
