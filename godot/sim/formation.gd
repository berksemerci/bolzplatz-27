# SPDX-License-Identifier: GPL-2.0-or-later
class_name Formation
extends RefCounted
## How the five in front of the goalkeeper stand. There are three formations,
## and all of them share two defenders and two forwards: what differs is the
## fifth man, who is a midfielder, a third defender or a third forward, and
## where the others stand next to him.
##
## The six who play have a slot each, from 0 to 5: the goalkeeper, the two
## defenders, the fifth man (`FIFTH`) and the two forwards. A squad keeps its
## first six players in that order, whatever the formation.

enum Kind { TWO_ONE_TWO, THREE_TWO, TWO_THREE }

## What each is called, on a screen and in saved files.
const NAMES: Array[String] = ["2-1-2", "3-2", "2-3"]
## A few words on each, for where it is picked.
const ABOUT: Array[String] = [
	"A midfielder links defence and attack.",
	"Hard to get past, with less in front.",
	"Always a man to pass to up front, and room behind."]
## The slot of the man who makes the difference.
const FIFTH := 3
## The position of every slot.
const ROLES: Array[Array] = [
	[PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT,
	PlayerSim.Role.MIDFIELDER, PlayerSim.Role.FORWARD_LEFT, PlayerSim.Role.FORWARD_RIGHT],
	[PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT,
	PlayerSim.Role.DEFENDER_MIDDLE, PlayerSim.Role.FORWARD_LEFT, PlayerSim.Role.FORWARD_RIGHT],
	[PlayerSim.Role.KEEPER, PlayerSim.Role.DEFENDER_LEFT, PlayerSim.Role.DEFENDER_RIGHT,
	PlayerSim.Role.FORWARD_MIDDLE, PlayerSim.Role.FORWARD_LEFT, PlayerSim.Role.FORWARD_RIGHT]]

## Where everybody stands when the ball is on the centre spot, as (towards the
## opponent's goal, to the right): while the other team has it, and while his
## own has.
const DEFEND: Array[Array] = [
	[Vector2(-19.0, 0.0), Vector2(-12.0, -4.0), Vector2(-12.0, 4.0),
	Vector2(-7.0, 0.0), Vector2(-2.5, -5.0), Vector2(-2.5, 5.0)],
	[Vector2(-19.0, 0.0), Vector2(-10.5, -5.5), Vector2(-10.5, 5.5),
	Vector2(-12.5, 0.0), Vector2(-3.5, -4.0), Vector2(-3.5, 4.0)],
	[Vector2(-19.0, 0.0), Vector2(-11.5, -4.0), Vector2(-11.5, 4.0),
	Vector2(-4.5, 0.0), Vector2(-2.0, -6.0), Vector2(-2.0, 6.0)]]
const ATTACK: Array[Array] = [
	[Vector2(-19.0, 0.0), Vector2(-6.0, -4.5), Vector2(-6.0, 4.5),
	Vector2(1.5, 0.0), Vector2(8.0, -6.0), Vector2(9.0, 5.0)],
	[Vector2(-19.0, 0.0), Vector2(-4.0, -6.0), Vector2(-4.0, 6.0),
	Vector2(-1.5, 0.0), Vector2(8.0, -5.5), Vector2(9.0, 4.5)],
	[Vector2(-19.0, 0.0), Vector2(-5.5, -4.0), Vector2(-5.5, 4.0),
	Vector2(6.0, 0.0), Vector2(9.5, -7.0), Vector2(9.5, 7.0)]]
## Where they stand for a kick-off: the team that takes it and the other one.
## The place of the man who takes it follows from the ball.
const KICK_OFF_OWN: Array[Array] = [
	[Vector2(-19.0, 0.0), Vector2(-10.0, -4.5), Vector2(-10.0, 4.5),
	Vector2(-5.5, -1.5), Vector2(-0.5, 0.0), Vector2(-1.5, 2.5)],
	[Vector2(-19.0, 0.0), Vector2(-9.0, -5.5), Vector2(-9.0, 5.5),
	Vector2(-11.0, 0.0), Vector2(-0.5, 0.0), Vector2(-1.5, 2.5)],
	[Vector2(-19.0, 0.0), Vector2(-9.5, -4.0), Vector2(-9.5, 4.0),
	Vector2(-2.5, -4.5), Vector2(-0.5, 0.0), Vector2(-1.5, 4.0)]]
const KICK_OFF_OTHER: Array[Array] = [
	[Vector2(-19.0, 0.0), Vector2(-11.0, -4.0), Vector2(-11.0, 4.0),
	Vector2(-7.5, 0.0), Vector2(-5.0, -3.5), Vector2(-5.0, 3.5)],
	[Vector2(-19.0, 0.0), Vector2(-10.0, -5.0), Vector2(-10.0, 5.0),
	Vector2(-11.5, 0.0), Vector2(-5.0, -3.0), Vector2(-5.0, 3.0)],
	[Vector2(-19.0, 0.0), Vector2(-10.5, -4.0), Vector2(-10.5, 4.0),
	Vector2(-4.5, 0.0), Vector2(-5.5, -5.0), Vector2(-5.5, 5.0)]]


## The position of a slot in this formation.
static func role_at(kind: int, slot: int) -> PlayerSim.Role:
	return ROLES[kind][slot] as PlayerSim.Role


## The position somebody is at home in who plays in this one. Nobody is at home
## between two others: he is a defender or a forward like them.
static func home_role(role: PlayerSim.Role) -> PlayerSim.Role:
	match role:
		PlayerSim.Role.DEFENDER_MIDDLE:
			return PlayerSim.Role.DEFENDER_LEFT
		PlayerSim.Role.FORWARD_MIDDLE:
			return PlayerSim.Role.FORWARD_RIGHT
	return role


## The formation of this name, or the usual one if there is none.
static func named(text: String) -> Kind:
	return maxi(NAMES.find(text), 0) as Kind


static func is_defender(role: PlayerSim.Role) -> bool:
	return role == PlayerSim.Role.DEFENDER_LEFT or role == PlayerSim.Role.DEFENDER_RIGHT \
			or role == PlayerSim.Role.DEFENDER_MIDDLE


static func is_forward(role: PlayerSim.Role) -> bool:
	return role == PlayerSim.Role.FORWARD_LEFT or role == PlayerSim.Role.FORWARD_RIGHT \
			or role == PlayerSim.Role.FORWARD_MIDDLE


## True if two positions are of one kind, whatever the side.
static func are_alike(one: PlayerSim.Role, other: PlayerSim.Role) -> bool:
	return one == other or (is_defender(one) and is_defender(other)) \
			or (is_forward(one) and is_forward(other))
