# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerLook
extends RefCounted
## What the one number `PlayerData.look` stands for on the pitch, so that the
## editor can name it and step through it.
##
## The figure of the match (PlayerView.setup) takes skin, hair colour and
## boots from the number's remainder by five and the hair style from its
## remainder by six. So there are five complexions and six hair styles, and
## every pair of them is one number from 0 to 29. This class follows the
## figure; if the figure ever reads the number differently, it has to follow.

const COMPLEXIONS := 5
const HAIR_STYLES := PlayerMesh.Hair.COUNT
## How many looks can be told apart.
const COUNT := COMPLEXIONS * HAIR_STYLES
## The hair styles in the order of PlayerMesh.Hair.
const HAIR_NAMES: PackedStringArray = ["Short", "Cropped", "Curls", "Bun", "Long", "Bald"]


## Which of the five sets of skin, hair colour and boots a look has.
static func complexion(look: int) -> int:
	return posmod(look, COMPLEXIONS)


## The PlayerMesh.Hair of a look.
static func hair_style(look: int) -> int:
	return posmod(look * 5 + 2, HAIR_STYLES)


static func skin(look: int) -> Color:
	return PlayerView.SKIN_TONES[posmod(look, PlayerView.SKIN_TONES.size())]


static func hair(look: int) -> Color:
	return PlayerView.HAIR_COLOURS[posmod(look * 3 + 1, PlayerView.HAIR_COLOURS.size())]


static func boots(look: int) -> Color:
	return PlayerView.BOOT_COLOURS[posmod(look * 2 + 3, PlayerView.BOOT_COLOURS.size())]


## The look with this complexion and this hair style.
static func of(wanted_complexion: int, wanted_hair: int) -> int:
	for look in COUNT:
		if complexion(look) == posmod(wanted_complexion, COMPLEXIONS) \
				and hair_style(look) == posmod(wanted_hair, HAIR_STYLES):
			return look
	return 0


## The same hair on another complexion.
static func with_complexion(look: int, wanted: int) -> int:
	return of(wanted, hair_style(look))


## The same complexion with other hair.
static func with_hair_style(look: int, wanted: int) -> int:
	return of(complexion(look), wanted)
