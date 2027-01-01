# SPDX-License-Identifier: GPL-2.0-or-later
class_name MenuStage
extends Node
## The live scene behind the menus: a ground of the game with players on it,
## in a world of its own. UiHost has one for the whole run, so the scene goes
## on while one screen follows another; UiBackdrop draws its picture.
##
## A screen says with a StageShot what it would like to see. Whatever is there
## already stays: another team on the same ground changes the players only.
## During a match there is no scene (`close`), and where the settings want no
## live scene it stands still after its first pictures.

## How much slower than in a match somebody runs here.
const SLOW := 0.2
## What he runs at, in metres per second of his own time.
const PACE := 7.3
## The ways he takes: where from and which way, as the turn of his heading.
## All of them lead towards the camera, with the far side behind him.
const LANES: Array[Array] = [
	[Vector3(7.6, 0.0, -9.6), -0.46], [Vector3(-3.0, 0.0, -9.4), -0.3],
	[Vector3(12.0, 0.0, -9.0), -0.62]]
const LANE_LENGTH := 14.0
## The camera beside him and what it looks at, as seen from him.
const RUN_EYE := Vector3(-2.15, 0.75, 5.2)
const RUN_AIM := Vector3(-1.45, 1.05, -1.0)
const RUN_FIELD := 34.0
## Where the other one is, as seen from him.
const CHASER := Vector3(1.9, 0.0, -3.1)
## Where a team stands, from the left, and the camera in front of it.
const LINE: Array[Vector3] = [Vector3(-2.09, 0.0, 2.55), Vector3(-1.22, 0.0, 2.8),
	Vector3(-0.4, 0.0, 2.95), Vector3(0.4, 0.0, 2.95), Vector3(1.22, 0.0, 2.8),
	Vector3(2.09, 0.0, 2.55)]
const LINE_EYE := Vector3(0.0, 1.45, 11.2)
const LINE_AIM := Vector3(0.0, 0.16, 2.0)
const LINE_FIELD := 26.0
## The same for two captains, who stand in the right half of the picture.
const PAIR: Array[Vector3] = [Vector3(0.08, 0.0, 2.9), Vector3(1.6, 0.0, 2.9)]
const PAIR_BALL := Vector3(0.84, 0.0, 3.2)
const PAIR_EYE := Vector3(-0.3, 1.25, 10.2)
const PAIR_AIM := Vector3(-0.1, 0.37, 2.0)
const PAIR_FIELD := 24.0
## In a window lower than this, in units of the interface, those who stand are
## drawn smaller and further up: what is written below them needs more of it.
const ROOMY_HEIGHT := 680.0
const SMALLEST_SHARE := 0.78
## What stays where it is then, as a share of the way from the middle of the
## picture to its upper edge: the heads, close below the name of the screen.
const HEADS := 0.78
## The camera over an empty ground.
const EMPTY_EYE := Vector3(-11.0, 1.7, 8.0)
const EMPTY_AIM := Vector3(8.0, 2.4, -14.0)
const EMPTY_FIELD := 50.0
## How far the camera drifts to and fro, in metres, and how long that takes.
const DRIFT := Vector3(0.22, 0.05, 0.1)
const DRIFT_SECONDS := 23.0
## What lies this much further off than the players is out of focus.
const BLUR_BEHIND := 1.6
const BLUR_GROWS := 9.0
const BLUR := 0.11
## Seconds the picture takes to go dark and to come back.
const FADE := 0.35
## Seconds without another wish before a ground is built, for somebody who
## walks through the whole list of them.
const PATIENCE := 0.3
## The most pixels the picture is drawn with along its longer side.
const MOST_PIXELS := 2560
## Pictures after which a scene that is to stand still has settled.
const SETTLED := 8

## Whether the scene moves. Without that it is a picture.
var live := true:
	set(value):
		live = value
		_drawn = 0
var viewport := SubViewport.new()
var camera := Camera3D.new()
## The ground, or null while there is none.
var world: GroundWorld
## What is on, or null.
var shot: StageShot
## How much of the picture can be seen: less than 1 while it changes.
var light := 0.0

var _next: StageShot
var _patience := 0.0
var _figures: Array[PlayerView] = []
var _walkers: Array[PlayerSim] = []
var _cast := Node3D.new()
var _ball := BallView.new()
var _lens := CameraAttributesPractical.new()
var _time := 0.0
## Which way the runner takes, how far he is and who of the two he is.
var _lane := 0
var _way := 0.0
var _runner := 0
var _users := 0
var _drawn := 0
## How much of the height of the window those who stand may take.
var _share := 1.0


func _init() -> void:
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.gui_disable_input = true
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	camera.near = 0.1
	camera.far = 600.0
	if not MatchLighting.in_compatibility_renderer():
		_lens.dof_blur_far_enabled = true
		_lens.dof_blur_far_transition = BLUR_GROWS
		_lens.dof_blur_amount = BLUR
		camera.attributes = _lens
	viewport.add_child(camera)
	camera.current = true
	_cast.add_child(_ball)
	viewport.add_child(_cast)


func _process(delta: float) -> void:
	if world == null and _next == null:
		return
	if _next != null:
		light = move_toward(light, 0.0, delta / FADE)
		_patience -= delta
		if light <= 0.0 and (_patience <= 0.0 or _next.is_at(shot)):
			_put_on()
	elif _act_is_ending():
		light = move_toward(light, 0.0, delta / FADE)
		if light <= 0.0:
			_start_lane()
	else:
		light = move_toward(light, 1.0, delta / FADE)
	_fit()
	var moves := _users > 0 and (live or _drawn < SETTLED)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if moves \
			else SubViewport.UPDATE_DISABLED
	if moves:
		_drawn += 1
		_play(minf(delta, 0.1))


## Puts a shot on: now, behind a closed curtain, or with `softly` as soon as
## the one that is on has gone dark.
func show_shot(wanted: StageShot, softly := false) -> void:
	if wanted == null or wanted.ground == null:
		return
	if wanted.is_at(shot) and wanted.has_cast_of(shot):
		_next = null
		return
	_next = wanted
	_patience = PATIENCE
	if not softly or world == null:
		_put_on()
		light = 1.0


## Takes everything down, to leave the graphics card to a match.
func close() -> void:
	shot = null
	_next = null
	light = 0.0
	_clear_cast()
	if world != null:
		world.queue_free()
		world = null
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Somebody shows the picture, or does no longer. It is drawn only for them.
func enter() -> void:
	_users += 1
	_drawn = 0


func leave() -> void:
	_users -= 1


## Where in the picture everybody stands, from the left: from 0 to 1 across
## and down.
func feet() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for figure in _figures:
		spots.append(camera.unproject_position(figure.global_position + Vector3(0.0, 0.0, 0.16))
				/ Vector2(viewport.size))
	return spots


func _put_on() -> void:
	var wanted := _next
	_next = null
	if world == null:
		world = GroundWorld.new()
		world.crowd = 0
		viewport.add_child(world)
		viewport.move_child(world, 0)
	if not wanted.is_at(shot):
		world.want(wanted.ground, wanted.time)
		world.refresh(true)
	if not wanted.has_cast_of(shot):
		_clear_cast()
		_make_cast(wanted)
	shot = wanted
	_drawn = 0
	_time = 0.0
	_lane = 0
	_start_lane()


func _make_cast(wanted: StageShot) -> void:
	var faces: Array[PlayerFace] = []
	for one in wanted.people:
		faces.append(PlayerFace.of((one[1] as PlayerData).look, (one[1] as PlayerData).age))
	FaceMaker.prepare(faces)
	for one in wanted.people:
		var kit: Dictionary = one[0]
		var player: PlayerData = one[1]
		var figure := PlayerView.new()
		if one[2]:
			figure.setup(kit["keeper_shirt"], kit["keeper_shorts"], player.look, player.number,
					true, PlayerView.AS_SHIRT, player.age)
		else:
			figure.setup(kit["shirt"], kit["shorts"], player.look, player.number, false,
					kit["socks"], player.age)
		_cast.add_child(figure)
		_figures.append(figure)
		_walkers.append(PlayerSim.new())


func _clear_cast() -> void:
	for figure in _figures:
		figure.queue_free()
	_figures.clear()
	_walkers.clear()


## Moves everybody and the camera on by `delta` seconds.
func _play(delta: float) -> void:
	_time += delta
	_ball.visible = false
	match shot.act:
		StageShot.Act.RUN:
			_play_run(delta)
		StageShot.Act.LINE_UP:
			_stand(LINE, LINE_EYE, delta)
			_look(LINE_EYE, LINE_AIM, LINE_FIELD, LINE_EYE.z - LINE[2].z)
			_make_room_below()
		StageShot.Act.DUEL:
			_stand(PAIR, PAIR_EYE, delta)
			_ball.visible = true
			_ball.position = PAIR_BALL + Vector3(0.0, Ball.RADIUS * BallView.DRAWN_SCALE, 0.0)
			_look(PAIR_EYE, PAIR_AIM, PAIR_FIELD, PAIR_EYE.z - PAIR[0].z)
			_make_room_below()
		_:
			_look(EMPTY_EYE, EMPTY_AIM, EMPTY_FIELD, 60.0)


## Everybody stands on his place, turned a little towards the middle, and looks
## past the camera, now here and now there.
func _stand(places: Array[Vector3], eye: Vector3, delta: float) -> void:
	for i in _figures.size():
		var at := places[i % places.size()]
		var middle := (places[0].x + places[-1].x) * 0.5
		var walker := _walkers[i]
		walker.heading = Vector3((middle - at.x) * 0.12, 0.0, 1.0).normalized()
		var glance := sin(_time * 0.31 + i * 2.1) + 0.5 * sin(_time * 0.83 + i * 1.3)
		_figures[i].watch(eye + Vector3(glance * 2.2, 0.2, 3.0))
		_figures[i].show_player(at, walker.heading, walker, delta)


## One runs along his lane with the ball at his feet, the other tries to get
## there, and the camera goes along with them.
func _play_run(delta: float) -> void:
	var slow := delta * SLOW
	var turn: float = LANES[_lane][1]
	var heading := Vector3(sin(turn), 0.0, cos(turn))
	_way += PACE * slow
	var at: Vector3 = LANES[_lane][0] + heading * _way
	for i in _figures.size():
		var walker := _walkers[i]
		walker.heading = heading
		walker.velocity = heading * PACE
		_figures[i].watch(_ball.position)
		_figures[i].show_player(at if i == _runner else at + CHASER, heading, walker, slow)
	# The ball runs away from the foot that has touched it and is caught up
	# with a stride later.
	var gone := fposmod(_figures[_runner].stride_phase - 0.42, 1.0)
	var ahead := 0.62 + 1.9 * gone * (1.0 - gone)
	var before := _ball.position
	_ball.visible = true
	_ball.position = at + heading * ahead + heading.cross(Vector3.UP) * 0.1 \
			+ Vector3(0.0, Ball.RADIUS * BallView.DRAWN_SCALE, 0.0)
	var rolled := (_ball.position - before).limit_length(0.5)
	_ball.spin_by(Vector3.UP.cross(rolled) / (Ball.RADIUS * delta), delta)
	_look(at + RUN_EYE, at + RUN_AIM, RUN_FIELD, RUN_EYE.z)


func _start_lane() -> void:
	if shot.act == StageShot.Act.RUN and _way > 0.0:
		_lane = (_lane + 1) % LANES.size()
		_runner = 1 - _runner
	_way = 0.0


func _act_is_ending() -> bool:
	return shot.act == StageShot.Act.RUN and _way > LANE_LENGTH


## Points the camera, which is held by hand and never quite still.
func _look(from: Vector3, at: Vector3, field: float, distance: float) -> void:
	var turn := TAU * _time / DRIFT_SECONDS
	camera.fov = field
	camera.look_at_from_position(from + Vector3(sin(turn), sin(turn * 2.3), cos(turn * 0.7))
			* DRIFT, at)
	_lens.dof_blur_far_distance = distance + BLUR_BEHIND


## Shrinks the picture towards the heads, by turning the camera down with a
## wider field.
func _make_room_below() -> void:
	if _share >= 1.0:
		return
	var half := tan(deg_to_rad(camera.fov) * 0.5) / _share
	camera.fov = rad_to_deg(atan(half)) * 2.0
	camera.rotate_object_local(Vector3.RIGHT, -atan((1.0 - _share) * half * HEADS))


## Gives the picture as many pixels as the window has.
func _fit() -> void:
	var share := clampf(get_viewport().get_visible_rect().size.y / ROOMY_HEIGHT,
			SMALLEST_SHARE, 1.0)
	if share != _share:
		_share = share
		_drawn = 0
	var wanted := Vector2(get_window().size)
	var longest := maxf(wanted.x, wanted.y)
	if longest > MOST_PIXELS:
		wanted *= MOST_PIXELS / longest
	var pixels := Vector2i(wanted.round()).max(Vector2i(16, 16))
	if viewport.size != pixels:
		viewport.size = pixels
		_drawn = 0
