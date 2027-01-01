# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Takes the pictures of the game that the README of the repository shows, in
## a window, and saves them as JPEG files in the folder that is given:
##
##   godot --path . --resolution 1280x720 --script res://tools/take_pictures.gd -- ../docs/screenshots
##
## Names after the folder take only those pictures:
##
##   ... -- ../docs/screenshots night season
##
## The pictures are the same every time as far as the game is: every match
## and every season has a fixed seed. Nothing is written to the game's own
## user data.

const QUALITY := 0.88
const SEED := 27
## Where the squad stands among the sheets of a career.
const SQUAD_SHEET := 5
## The matches: which teams, by their id, where, when (a GroundData.Daytime),
## the seed, and after how many seconds of play the picture is taken.
const MATCHES := {
	"match": {"home": "harbour-herons", "away": "gasworks-comets", "ground": "",
			"time": 0, "seed": 4, "seconds": 41.0},
	"evening": {"home": "canalside-otters", "away": "brickyard-badgers", "ground": "",
			"time": 1, "seed": 9, "seconds": 30.0},
	"night": {"home": "rooftop-pigeons", "away": "station-road-rockets", "ground": "",
			"time": 2, "seed": 12, "seconds": 52.0},
	"lot": {"home": "canalside-otters", "away": "tannery-row-slippers", "steps": 0, "crowd": 12,
			"time": 0, "seed": 9, "seconds": 30.0},
	"ground": {"home": "canalside-otters", "away": "brickyard-badgers", "steps": 9, "crowd": 1500,
			"time": 2, "seed": 9, "seconds": 30.0},
}
const SCREENS: Array[String] = ["menu", "season", "career", "building", "teams", "grounds"]

var _folder := ""
var _scratch: Array[String] = []


func _init() -> void:
	Ui.settings.path = _scratch_file("settings.cfg")
	SeasonStore.default_path = _scratch_file("season.json")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Say which folder the pictures go to, and run this with a window.")
		quit(1)
		return
	_folder = args[0]
	_take.call_deferred(args.slice(1))


func _take(only: PackedStringArray) -> void:
	for name: String in MATCHES:
		if only.is_empty() or only.has(name):
			await _take_match(name, MATCHES[name])
	for name in SCREENS:
		if only.is_empty() or only.has(name):
			await call("_show_" + name)
			await _save(name, 40)
	for file in _scratch:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	quit()


func _take_match(name: String, wanted: Dictionary) -> void:
	var database := TeamDatabase.new()
	var setup := MatchSetup.new(database.find(wanted["home"]), database.find(wanted["away"]))
	setup.seed_value = wanted["seed"]
	if wanted.has("steps"):
		setup.ground = _built_up(wanted["steps"], setup.teams[0])
		setup.crowd = wanted["crowd"]
	else:
		setup.ground = GroundDatabase.new().find(wanted["ground"])
	setup.time_of_day = wanted["time"]
	if current_scene != null:
		current_scene.free()
	var scene: Node = (load(Ui.MATCH) as PackedScene).instantiate()
	scene.set("setup", setup)
	root.add_child(scene)
	current_scene = scene
	var sim: MatchSim = scene.get("sim")
	# Straight to the moment; the last second is played as it is seen, so
	# that camera, figures and messages have come to rest.
	for i in roundi((wanted["seconds"] - 1.0) * Engine.physics_ticks_per_second):
		sim.tick()
	var hud: MatchHud = scene.get("_hud")
	hud.clear_message()
	hud.toggle_help()
	await create_timer(1.0).timeout
	await _save(name, 1)


## The ground of a career with every part at this step, or at its last one.
func _built_up(steps: int, team: TeamData) -> GroundData:
	var home := HomeGround.new()
	for part in HomeGround.PARTS.size():
		home.steps[part] = mini(steps, HomeGround.step_count(part as HomeGround.Part))
	home.floor = HomeGround.Floor.TURF
	home.corners = Seating.Shape.ROUND
	var ground := home.ground(team)
	if steps > 0:
		ground.kiosk = Reputation.KIOSKS.size()
		ground.adverts = Reputation.ADVERTS.size()
	return ground


func _show_menu() -> void:
	change_scene_to_file(Ui.START)


func _show_season() -> void:
	var season := Season.create(TeamDatabase.new().teams, "canalside-otters", SEED)
	var session := SeasonSession.new(season)
	while season.day < 8:
		if session.quick_result() == null:
			session.go_on()
	session.open()


## The squad in the fourth season of a career, some matchdays in.
func _show_career() -> void:
	var career := Career.create(SeasonStartScreen.teams_for_a_season(TeamDatabase.new()),
			"canalside-otters", SEED)
	while career.season.number < 4 or career.season.day < 6:
		if career.due() != Career.Stage.SEASON:
			career.finish_summer()
		else:
			career.play_matchday(career.quick_result())
	career.pick_best_five()
	CareerSession.new(career).open()
	await _frames(20)
	(current_scene as SeasonHubScreen).show_sheet(SQUAD_SHEET)


## The ground of the same career, with stands picked and not yet paid for.
func _show_building() -> void:
	await _show_career()
	var hub := current_scene as SeasonHubScreen
	hub.show_sheet(hub.sheets.size() - 1)
	var sheet := hub.sheets[-1] as CareerGroundSheet
	var career := sheet.session.career
	career.home.steps.assign([6, 4, 3, 3, 1, 3, 1, 1, 0, 1, 0, 0, 0, 0, 2, 1])
	career.money = 3150
	sheet.refresh()
	sheet.show_page(1)
	for part: HomeGround.Part in [HomeGround.Part.STAND_SOUTH, HomeGround.Part.STAND_NORTH]:
		sheet.choosers[part].step(1)
	sheet.choosers[HomeGround.Part.STAND_NORTH].grab_focus()
	await _frames(60)


func _show_teams() -> void:
	change_scene_to_file(Ui.START)
	await _frames(20)
	var database := TeamDatabase.new()
	var editor := TeamEditorScreen.new(TeamDraft.copy_of(database, database.teams[4], SEED))
	(current_scene as UiScreen).open(editor)
	await _frames(5)
	Ui.show_tab(editor.tabs, TeamEditorScreen.SQUAD)


func _show_grounds() -> void:
	change_scene_to_file(Ui.START)
	await _frames(20)
	var database := GroundDatabase.new()
	var editor := GroundEditor.new()
	editor.grounds = database
	editor.edit(GroundEditor.copy_of(database.find("the-allotments"), database), false)
	(current_scene as UiScreen).open(editor)
	await _frames(60)


## Saves what the window shows after some more frames.
func _save(name: String, frames: int) -> void:
	await _frames(frames)
	await RenderingServer.frame_post_draw
	var path := _folder.path_join(name + ".jpg")
	var error := root.get_texture().get_image().save_jpg(path, QUALITY)
	print("%s: %s" % [path, error_string(error)])


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _scratch_file(name: String) -> String:
	var path := "user://take_pictures_" + name
	_scratch.append(path)
	return path
