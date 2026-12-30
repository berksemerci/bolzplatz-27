# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Takes pictures of the players, for judging them and for later work on them.
## It needs a window, and so a graphics card:
##
##     godot --path godot --resolution 1600x900 --script res://tools/show_players.gd \
##         -- --out=C:/pictures [--what=turn,poses,...] [--time=day|evening|night]
##
## Without `--what` it takes every picture there is; see `_shots`.

const DT := 1.0 / 60.0
const RED := Color(0.72, 0.06, 0.08)
const BLUE := Color(0.05, 0.16, 0.5)
const WHITE := Color(0.93, 0.93, 0.91)
const YELLOW := Color(0.95, 0.74, 0.05)
const BLACK := Color(0.05, 0.05, 0.06)
const GREEN := Color(0.05, 0.42, 0.2)
## The hair the five heads are shown with.
const PORTRAIT_HAIR: Array[PlayerMesh.Hair] = [PlayerMesh.Hair.SHORT, PlayerMesh.Hair.CURLS,
		PlayerMesh.Hair.CROPPED, PlayerMesh.Hair.LONG, PlayerMesh.Hair.BALD]

var _stage := Node3D.new()
var _camera := Camera3D.new()
var _lighting := MatchLighting.new()
var _out := ""
var _shots := {
	"turn": _turn, "poses": _poses, "steps": _steps, "portraits": _portraits, "looks": _looks,
	"kits": _kits, "group": _group, "hands": _hands,
	"film_pass": _film.bind(["PASS", "TOUCH"], 0.05),
	"film_run": _film.bind(["run", "sprint", "walk"], 0.09),
	"film_kick": _film.bind(["SHOT", "PASS", "HEADER"], 0.075),
	"film_ball": _film.bind(["LUNGE", "BEATEN", "THROW"], 0.07),
	"film_body": _film.bind(["PUSH", "PULL", "STUMBLE"], 0.08),
	"film_slide": _film.bind(["slide", "fall_forward"], 0.19),
	"film_fall": _film.bind(["fall_back", "fall_side"], 0.24),
	"film_dive": _film.bind(["dive_low", "dive_high"], 0.13),
	"film_cheer": _film.bind(["LEAP", "ARMS_UP", "FIST"], 0.09),
	"film_mood": _film.bind(["DISMAY", "HEAD_IN_HANDS", "PROTEST"], 0.27),
	"film_referee": _film.bind(["SHOW_CARD", "POINT", "PLAY_ON"], 0.27)}


func _initialize() -> void:
	var wanted := PackedStringArray(_shots.keys())
	var time := "day"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		elif argument.begins_with("--what="):
			wanted = argument.trim_prefix("--what=").split(",")
		elif argument.begins_with("--time="):
			time = argument.trim_prefix("--time=")
	if _out == "":
		printerr("Say where the pictures go: --out=FOLDER")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	root.msaa_3d = Viewport.MSAA_4X
	root.add_child(_lighting)
	_lighting.set_time_of_day(MatchLighting.time_from_name(time))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	ground.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.43, 0.44)
	material.roughness = 0.95
	ground.material_override = material
	root.add_child(ground)
	root.add_child(_camera)
	root.add_child(_stage)
	_take_all(wanted, time)


func _take_all(wanted: PackedStringArray, time: String) -> void:
	for what in wanted:
		(_shots[what] as Callable).call()
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var path := _out.path_join("%s_%s.png" % [what, time])
		root.get_texture().get_image().save_png(path)
		print(path)
		for child in _stage.get_children():
			child.free()
	quit()


# --- what there is to see ------------------------------------------------------------

## One player from four sides.
func _turn() -> void:
	_look(Vector3(0.0, 0.98, 7.0), Vector3(0.0, 0.9, 0.0), 21.0)
	for i in 4:
		var angle: float = [0.0, 0.7, PI * 0.5, PI][i]
		_add(RED, WHITE, 2 + i, 7 + i, Vector3(-1.65 + i * 1.1, 0.0, 0.0), angle)


## Every pose of the game.
func _poses() -> void:
	_look(Vector3(0.0, 4.2, 11.5), Vector3(0.0, 0.62, -0.9), 30.0)
	var all := ["stand", "walk", "run", "sprint", "kick", "pass", "cheer", "slide", "dive", "fall",
			"hold", "throw", "tired", "wind_up"]
	for i in all.size():
		var row := i / 7
		var keeper: bool = all[i] in ["dive", "hold", "throw"]
		var at := Vector3((i % 7 - 3) * 1.45, 0.0, 0.8 - row * 3.4)
		_pose(_add(BLUE if not keeper else GREEN, WHITE, i, i + 1, at, 0.75, keeper), all[i], at,
				0.75)


## One stride of a sprint, seen from the side.
func _steps() -> void:
	_look(Vector3(0.0, 1.2, 10.0), Vector3(0.0, 0.85, 0.0), 28.0)
	for i in 7:
		var at := Vector3((i - 3) * 1.15, 0.0, 0.0)
		_pose(_add(YELLOW, BLACK, 2 + i * 6, 9, at, PI * 0.5), "sprint", at, PI * 0.5, i * 4)


## A movement in eight pictures, `gap` seconds apart: a row for each.
func _film(rows: Array, gap: float) -> void:
	_look(Vector3(0.0, 2.6 + rows.size() * 0.5, 12.5), Vector3(0.0, 0.75, -0.8), 28.0 + rows.size())
	for row in rows.size():
		var what: String = rows[row]
		for i in 8:
			var at := Vector3((i - 3.5) * 1.55, 0.0, 1.4 - row * 2.6)
			var view := _add([RED, BLUE, YELLOW][row], WHITE if row != 2 else BLACK, 2, 9, at,
					0.95, what.begins_with("dive") or what == "THROW")
			_play_film(view, what, at, 0.95, i * gap)


## Lets a player go through `seconds` of something.
func _play_film(view: PlayerView, what: String, at: Vector3, facing: float, seconds: float) -> void:
	var p := PlayerSim.new()
	p.heading = Vector3(sin(facing), 0.0, cos(facing))
	var side := Vector3(-p.heading.z, 0.0, p.heading.x)
	match what:
		"walk", "run", "sprint":
			p.velocity = p.heading * {"walk": 1.6, "run": 4.2, "sprint": 7.6}[what]
			view.stride_phase = 0.0
		"slide":
			p.velocity = p.heading * 5.0
			p.start_slide(p.heading)
		"fall_forward":
			p.knock_down(p.heading, 0.2)
		"fall_back":
			p.knock_down(-p.heading, 0.2)
		"fall_side":
			p.knock_down(side, 0.9)
		"dive_low", "dive_high":
			view.watch(at + side * 1.1 + Vector3(0.0, 0.3 if what == "dive_low" else 1.5, 0.0))
			p.start_dive(side * 4.0)
		"LEAP", "ARMS_UP", "FIST":
			view.play_celebration(9.0, true)
			view._cheer = PlayerMoves.named(what)
		_:
			view.play(what)
	for i in roundi(seconds / DT):
		if p.is_busy():
			p.step(DT)
		view.show_player(at, p.heading, p, DT)


func _portraits() -> void:
	_look(Vector3(0.0, 1.62, 3.4), Vector3(0.0, 1.58, 0.0), 20.0)
	for face in 5:
		# The first look with this head and this hair.
		var look := 0
		while PlayerLook.face(look) != face or PlayerLook.hair_style(look) != PORTRAIT_HAIR[face]:
			look += 1
		_add([RED, WHITE, BLUE, YELLOW, BLACK][face], WHITE, look, 4 + face,
				Vector3((face - 2) * 0.42, 0.0, 0.0), 0.35 - face * 0.12)


## Every look a player can have.
func _looks() -> void:
	_look(Vector3(0.0, 2.6, 9.4), Vector3(0.0, 1.05, -1.0), 30.0)
	for i in PlayerLook.COUNT:
		var column := i % 10
		var row := i / 10
		_add([RED, BLUE, YELLOW][row], WHITE, i, i + 1,
				Vector3((column - 4.5) * 0.85, row * 0.55, 0.6 - row * 1.5), 0.2)


func _kits() -> void:
	_look(Vector3(0.0, 1.0, 7.0), Vector3(0.0, 0.92, 0.0), 24.0)
	var kits := [[WHITE, WHITE, WHITE], [BLACK, BLACK, BLACK], [YELLOW, GREEN, WHITE],
			[Color(0.45, 0.75, 0.95), WHITE, BLUE], [Color(0.55, 0.05, 0.2), BLUE, BLACK],
			[Color(0.95, 0.4, 0.08), BLACK, WHITE]]
	for i in kits.size():
		_add(kits[i][0], kits[i][1], i * 7 + 3, 11 * (i + 1), Vector3((i - 2.5) * 0.85, 0.0, 0.0),
				PI + 0.35 if i % 2 == 1 else 0.3, false, kits[i][2])


## Two teams as the camera of a match sees them.
func _group() -> void:
	_look(Vector3(0.0, 7.6, 10.5), Vector3(0.0, 0.0, 0.0), 36.0)
	var states := ["run", "stand", "sprint", "walk", "kick", "run", "sprint", "stand", "slide"]
	for i in states.size():
		var at := Vector3(-6.0 + i * 1.5, 0.0, -4.5 + fmod(i * 3.7, 7.0))
		var facing := i * 2.1
		var first := i % 2 == 0
		_pose(_add(RED if first else WHITE, WHITE if first else BLUE, i * 5 + 1, i + 2, at,
				facing), states[i], at, facing, i * 3)


func _hands() -> void:
	_look(Vector3(0.0, 0.95, 1.6), Vector3(0.0, 0.85, 0.0), 34.0)
	_add(WHITE, BLACK, 0, 5, Vector3(-0.5, 0.0, 0.0), 0.3)
	_add(GREEN, BLACK, 1, 1, Vector3(0.5, 0.0, 0.0), -0.3, true)


# --- setting it up --------------------------------------------------------------------

func _look(from: Vector3, at: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(from, at)


## A player who stands at `at`; `facing` 0 looks at the camera.
func _add(shirt: Color, shorts: Color, look: int, number: int, at: Vector3, facing: float,
		keeper := false, socks := Color(0, 0, 0, 0)) -> PlayerView:
	var view := PlayerView.new()
	view.setup(shirt, shorts, look, number, keeper, socks)
	_stage.add_child(view)
	var p := PlayerSim.new()
	p.heading = Vector3(sin(facing), 0.0, cos(facing))
	for i in 30:
		view.show_player(at, p.heading, p, DT)
	return view


## Takes a player through the frames that lead to a pose.
func _pose(view: PlayerView, state: String, at: Vector3, facing: float, extra := 0) -> void:
	var p := PlayerSim.new()
	p.heading = Vector3(sin(facing), 0.0, cos(facing))
	var frames := 40 + extra
	match state:
		"walk":
			p.velocity = p.heading * 1.6
		"run":
			p.velocity = p.heading * 4.2
		"sprint":
			p.velocity = p.heading * 7.5
		"kick", "pass":
			view.play_kick(1.0, state == "pass")
			frames = 8
		"cheer":
			view.play_celebration(3.0, true)
		"throw":
			view.play_throw()
			frames = 9
		"hold":
			view.set_holding(true)
		"tired":
			p.stamina = 0.02
			frames = 200
		"wind_up":
			p.pending_action = PlayerCommand.Action.SHOOT
		"slide":
			p.start_slide(p.heading)
			frames = 22
		"dive":
			p.start_dive(Vector3(p.heading.z, 0.0, -p.heading.x) * 4.0)
			frames = 24
		"fall":
			p.knock_down()
			frames = 30
	for i in frames:
		if state in ["slide", "dive", "fall"]:
			p.step(DT)
		view.show_player(at, p.heading, p, DT)
