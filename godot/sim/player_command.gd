# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerCommand
extends RefCounted
## What a player is asked to do during one tick. Written by a human
## controller or by the team AI, read by the simulation.

## TACKLE is a slide tackle along `aim`, or along `move` if `aim` is zero.
enum Action { NONE, PASS, SHOOT, TACKLE }

## Direction on the ground (x, z) with a length from 0 to 1.
var move := Vector3.ZERO
var sprint := false
var action := Action.NONE
## Strength of the pass or shot from 0 to 1.
var power := 0.0
## Direction of the pass or shot on the ground. Zero means "where I face".
var aim := Vector3.ZERO
## Id of the player to pass to, or -1 to pick the best one along `aim`.
var pass_target := -1
## Where to take the ball with the next touch, if that is not the way he is
## running: a player who runs to meet a pass and wants to turn with it. Zero
## means "the way I move".
var touch := Vector3.ZERO


func clear() -> void:
	move = Vector3.ZERO
	sprint = false
	action = Action.NONE
	power = 0.0
	aim = Vector3.ZERO
	pass_target = -1
	touch = Vector3.ZERO
