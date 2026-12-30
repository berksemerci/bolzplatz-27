# SPDX-License-Identifier: GPL-2.0-or-later
class_name GroundPreview
extends Control
## A live picture of a ground: its pitch, its cage and what stands around
## them, drawn by the views of the match in a small world of their own and
## seen by a camera that slowly circles the place from above the roofs.
##
## `show_ground` may be called whenever a value changes. The picture follows
## on the next frame, however many calls there were in between. The pitch and
## the light follow at once; the surroundings take a few hundredths of a
## second to build, so they are not built again before `REST` seconds have
## passed. A key held down on a control then runs on evenly, and the
## surroundings catch up a few times a second.

## Seconds the camera takes to go round once.
const ROUND_SECONDS := 90.0
## Where the camera looks, how high it circles and how far from there:
## beside the pitch, and a little further off behind the goals.
const CENTRE := Vector3(0.0, 5.0, 0.0)
const DISTANCE := 46.0
const END_DISTANCE := 54.0
const HEIGHT := 44.0
## The angle of view of the camera across and from top to bottom, in
## degrees. It is as wide as the first says and at least as tall as the
## second, whatever the shape of the picture.
const VIEW_ACROSS := 74.0
const VIEW_DOWN := 44.0
## The same across when the camera has been sent to look at one thing.
const VIEW_CLOSE := 52.0
## The least seconds between two times the surroundings are built.
const REST := 0.25
## What the visitors among the spectators wear.
const GUESTS := Color("d4ccbd")
## Seconds the camera takes to go to another place.
const WALK := 0.7
## The most pixels the picture is drawn with along its longer side.
const MOST_PIXELS := 1600
## The parts of a ground (the groups of GroundData.FIELDS) that the pitch
## and its cage are built from. The stands are built from the group below,
## the surroundings from the others.
const CAGE_GROUPS: PackedStringArray = ["Pitch", "Cage"]
## The part that is built for those who watch.
const STANDS_GROUP := "Stands on an empty lot"
## The properties that change the light and nothing that is built.
const LIGHT_KEYS: PackedStringArray = ["time_of_day"]
## Those the floodlights and the scoreboard are built from, and those only they
## are.
const FIXTURE_KEYS: PackedStringArray = ["lights", "scoreboard", "stand_north", "setting"]
const ONLY_FIXTURES: PackedStringArray = ["lights", "scoreboard"]

enum Part { CAGE, AROUND, STANDS, FIXTURES }

## How often a ground was asked for, and how often something was built.
var requests := 0
var builds := 0
## Where the camera stands on its round, in radians. 0 is the near side.
var angle := 0.4
## False keeps the camera where it is.
var turning := true
## How far off the camera circles: 1 shows all that stands around the ground,
## less comes closer to the pitch.
var reach := 1.0
## The world of the picture and what is in it.
var viewport := SubViewport.new()
var camera := Camera3D.new()
var lighting := MatchLighting.new()
var stadium := StadiumView.new()
var pitch_view := PitchView.new()
var stands := StandsView.new()
var spectators := SpectatorsView.new()
var floodlights := FloodlightsView.new()
var scoreboard := ScoreboardView.new()
## The colours the spectators wear: those of the home and the away team.
var shirts: Array[Color] = [Color("1f6fb2"), GUESTS]

var _pitch := Pitch.new()
## The ground and the time of day asked for last.
var _wanted: GroundData
var _time := -1
## The grounds whose cage, surroundings and stands are built, or null.
var _cage_of: GroundData
var _around_of: GroundData
var _stands_of: GroundData
var _fixtures_of: GroundData
var _pending := false
## Where the camera has been sent and where it comes from, how far it has got
## on the way (0 to 1), and whether it is to circle again.
var _sent := Transform3D.IDENTITY
var _from := Transform3D.IDENTITY
var _way := 1.0
var _circles := true
## When the surroundings were built last, in milliseconds since the start.
var _built_at := -100000


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.size = Vector2i(640, 400)
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	# The camera is further away than the one of a match: shadows have to
	# reach as far.
	lighting.key.directional_shadow_max_distance = 170.0
	viewport.add_child(lighting)
	viewport.add_child(stadium)
	viewport.add_child(pitch_view)
	viewport.add_child(stands)
	viewport.add_child(spectators)
	viewport.add_child(floodlights)
	viewport.add_child(scoreboard)
	camera.far = 600.0
	camera.near = 1.0
	viewport.add_child(camera)
	camera.current = true
	_place_camera()


## Shows this ground at a time of day as GroundData.Daytime counts it, or at
## the time it is usually played at. The ground is copied: changing it
## afterwards changes nothing here until it is shown again.
func show_ground(ground: GroundData, time := -1) -> void:
	requests += 1
	_wanted = ground.copy() if ground != null else GroundData.new()
	_time = time
	_pending = true


## The ground that was asked for last, or null. It is a copy.
func ground() -> GroundData:
	return _wanted


## The time of day that was asked for last, or -1 for the ground's own.
func time_of_day() -> int:
	return _time


## Sends the camera to `eye`, to look at `centre` from there, until
## `circle` is called.
func aim(eye: Vector3, centre: Vector3) -> void:
	var wanted := Transform3D(Basis.looking_at(centre - eye, Vector3.UP), eye)
	if not _circles and wanted.is_equal_approx(_sent):
		return
	_sent = wanted
	_leave(false)


## Lets the camera circle the ground again.
func circle() -> void:
	if not _circles:
		_leave(true)


## Puts the camera where it is going, without a walk.
func arrive() -> void:
	_way = 1.0
	_place_camera()


## Builds whatever is waiting to be built, now and all of it.
func refresh_now() -> void:
	_refresh(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_RESIZED, NOTIFICATION_ENTER_TREE:
			_fit()
		NOTIFICATION_VISIBILITY_CHANGED:
			_fit()


func _process(delta: float) -> void:
	if turning:
		angle = fposmod(angle + delta * TAU / ROUND_SECONDS, TAU)
	_way = minf(_way + delta / WALK, 1.0)
	_place_camera()
	if _pending and is_visible_in_tree():
		_refresh(false)


func _draw() -> void:
	var cut := float(UiTheme.CUT) + 2.0
	var outline := PackedVector2Array([Vector2(cut, 0.0), Vector2(size.x, 0.0),
			Vector2(size.x, size.y - cut), Vector2(size.x - cut, size.y), Vector2(0.0, size.y),
			Vector2(0.0, cut)])
	var places := PackedVector2Array()
	for point in outline:
		places.append(point / size.max(Vector2.ONE))
	draw_colored_polygon(outline, UiTheme.TAR)
	if _cage_of != null:
		draw_colored_polygon(outline, Color.WHITE, places, viewport.get_texture())
	outline.append(outline[0])
	draw_polyline(outline, Color(UiTheme.FENCE, 0.8), 2.0, true)


## Builds what differs from what is asked for. The surroundings wait until
## they have rested, unless `at_once` is true.
func _refresh(at_once: bool) -> void:
	if _wanted == null:
		_pending = false
		return
	var first := _cage_of == null
	if first or _differs(_cage_of, _wanted, Part.CAGE):
		_wanted.lay_out(_pitch)
		pitch_view.build(_pitch, _wanted)
		_cage_of = _wanted
		builds += 1
	var waits := false
	if _around_of == null or _differs(_around_of, _wanted, Part.AROUND):
		var now := Time.get_ticks_msec()
		if at_once or now - _built_at >= int(REST * 1000.0):
			stadium.build(_pitch, _wanted)
			_around_of = _wanted
			_built_at = now
			builds += 1
		else:
			waits = true
	if _stands_of == null or _differs(_stands_of, _wanted, Part.STANDS):
		stands.build(_wanted, false)
		spectators.build(_wanted, -1, shirts, false)
		_stands_of = _wanted
		builds += int(Seating.is_open(_wanted))
	if _fixtures_of == null or _differs(_fixtures_of, _wanted, Part.FIXTURES):
		floodlights.build(_wanted)
		scoreboard.build(_wanted)
		_fixtures_of = _wanted
	stadium.clear_away(_wanted)
	lighting.show_ground(_wanted, _time)
	for place: Node3D in [stadium, stands, spectators, scoreboard]:
		place.call(&"set_lights", lighting.lamps(), lighting.floodlights())
	floodlights.set_lights(lighting.lamps(), lighting.masts_on())
	_pending = waits
	if first:
		queue_redraw()


## True if the two grounds differ in what this part is built from.
func _differs(shown: GroundData, wanted: GroundData, part: Part) -> bool:
	for key in shown.differences(wanted):
		if part == Part.FIXTURES and FIXTURE_KEYS.has(key):
			return true
		if LIGHT_KEYS.has(key) or part == Part.FIXTURES or ONLY_FIXTURES.has(key):
			continue
		var group: String = GroundData.field(key).get("group", "")
		var of := Part.AROUND
		if CAGE_GROUPS.has(group):
			of = Part.CAGE
		elif group == STANDS_GROUP:
			of = Part.STANDS
		# The boards of the cage are edged in the paint of the place, the
		# stands are painted like the boards, and only an empty lot has any.
		if of == part or (key == "accent" and part != Part.AROUND) \
				or (part == Part.STANDS and key in ["board_colour", "setting", "details"]):
			return true
	return false


func _place_camera() -> void:
	var goal := _sent
	if _circles:
		var centre := CENTRE * reach
		var eye := centre + Vector3(sin(angle) * END_DISTANCE, HEIGHT, cos(angle) * DISTANCE) \
				* reach
		goal = Transform3D(Basis.looking_at(centre - eye, Vector3.UP), eye)
	camera.transform = goal if _way >= 1.0 \
			else _from.interpolate_with(goal, smoothstep(0.0, 1.0, _way))
	var narrow := smoothstep(0.0, 1.0, _way)
	if _circles:
		narrow = 1.0 - narrow
	_set_view(lerpf(VIEW_ACROSS, VIEW_CLOSE, narrow))


func _leave(circles: bool) -> void:
	_from = camera.transform
	_circles = circles
	_way = 0.0


## Gives the picture as many pixels as it takes up on the screen, and draws
## it only while it can be seen.
func _fit() -> void:
	var seen := is_inside_tree() and is_visible_in_tree()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen \
			else SubViewport.UPDATE_DISABLED
	if not is_inside_tree() or size.x < 1.0 or size.y < 1.0:
		return
	var pixels := size * get_viewport_transform().get_scale()
	var longest := maxf(pixels.x, pixels.y)
	if longest > MOST_PIXELS:
		pixels *= MOST_PIXELS / longest
	viewport.size = Vector2i(pixels.round()).max(Vector2i(16, 16))
	_place_camera()
	queue_redraw()


## Makes the camera see so many degrees across, and no less from top to
## bottom than the picture needs.
func _set_view(degrees: float) -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var least := VIEW_DOWN * degrees / VIEW_ACROSS
	var down := maxf(tan(deg_to_rad(least * 0.5)),
			tan(deg_to_rad(degrees * 0.5)) * size.y / size.x)
	camera.fov = rad_to_deg(atan(down)) * 2.0
