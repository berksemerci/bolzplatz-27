# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerLook
extends RefCounted
## What the one number `PlayerData.look` stands for on the pitch, so that the
## editor can name it and step through it.
##
## Skin, hair colour and boots come from the number's remainder by five, the
## hair style from its remainder by eight. So there are five complexions and
## eight hair styles, and every pair of them is one number from 0 to 39. How
## often 40 goes into a look is the number of its face: from that, PlayerFace
## shapes a head that nobody else has. The figure of the match
## (PlayerView.setup) asks this class.

const COMPLEXIONS := 5
const HAIR_STYLES := PlayerMesh.Hair.COUNT
## How many pairs of complexion and hair there are.
const COUNT := COMPLEXIONS * HAIR_STYLES
## Faces are numbered from 0 up to this.
const FACES := 30000000
## The highest number a look can be.
const LAST := COUNT * FACES - 1
## How often each hair style is seen, of twenty men with each complexion. (Not
## as packed arrays: the engine misreads those inside a constant.)
const HAIR_SHARES: Array[Array] = [
	[6, 4, 2, 1, 1, 5, 0, 1], [6, 4, 3, 1, 1, 4, 0, 1], [4, 6, 3, 1, 1, 1, 2, 2],
	[2, 7, 3, 1, 1, 0, 4, 2], [6, 4, 2, 1, 1, 5, 0, 1]]
## The hair styles in the order of PlayerMesh.Hair.
const HAIR_NAMES: PackedStringArray = [
	"Short", "Cropped", "Curls", "Bun", "Long", "Parted", "Afro", "Bald"]


## Which of the five sets of skin, hair colour and boots a look has.
static func complexion(look: int) -> int:
	return posmod(look, COMPLEXIONS)


## The PlayerMesh.Hair of a look.
static func hair_style(look: int) -> int:
	return posmod(look * 5 + 2, HAIR_STYLES)


## The number of the face of a look.
static func face(look: int) -> int:
	@warning_ignore("integer_division")
	return absi(look) / COUNT


static func skin(look: int) -> Color:
	return PlayerView.SKIN_TONES[posmod(look, PlayerView.SKIN_TONES.size())]


static func hair(look: int) -> Color:
	return PlayerView.HAIR_COLOURS[posmod(look, PlayerView.HAIR_COLOURS.size())]


static func eyes(look: int) -> Color:
	return PlayerView.EYE_COLOURS[posmod(look * 2 + 1, PlayerView.EYE_COLOURS.size())]


static func boots(look: int) -> Color:
	return PlayerView.BOOT_COLOURS[posmod(look * 2 + 3, PlayerView.BOOT_COLOURS.size())]


## The look with this complexion, this hair style and this face.
static func of(wanted_complexion: int, wanted_hair: int, wanted_face := 0) -> int:
	for look in COUNT:
		if complexion(look) == posmod(wanted_complexion, COMPLEXIONS) \
				and hair_style(look) == posmod(wanted_hair, HAIR_STYLES):
			return look + COUNT * posmod(wanted_face, FACES)
	return 0


## A look for somebody new, from a number between 0 and 99 for skin and hair and
## any number at all for the face.
static func drawn(pair: int, chance: int) -> int:
	@warning_ignore("integer_division")
	var left := pair / COMPLEXIONS % 20
	var shares: Array = HAIR_SHARES[posmod(pair, COMPLEXIONS)]
	for style in shares.size():
		left -= int(shares[style])
		if left < 0:
			return of(pair, style, chance)
	return of(pair, 0, chance)


## The same hair and face on another complexion.
static func with_complexion(look: int, wanted: int) -> int:
	return of(wanted, hair_style(look), face(look))


## The same complexion and face with other hair.
static func with_hair_style(look: int, wanted: int) -> int:
	return of(complexion(look), wanted, face(look))


## The same skin and hair with another face.
static func with_face(look: int, wanted: int) -> int:
	return posmod(look, COUNT) + COUNT * posmod(wanted, FACES)
