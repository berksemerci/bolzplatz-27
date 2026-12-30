# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
## Takes pictures of a ground, for judging how it looks. Needs a window:
##
##     godot --path godot --resolution 1280x720 --script res://tools/show_ground.gd -- \
##         [ground=old-harbour] [time=day] [weather=snow] [to=user://] [views=match,eye]
##         [bare] [hide=Fence,FenceWire] [set=trees:1.0,cars:1.0]
##
## `views` picks from the groups below, or single pictures by name. `bare`
## leaves the pitch and the cage out, `hide` only some of their parts. With
## each picture it says how much there was to draw and how long that took.

## Name, where the camera stands, what it looks at, its angle of view.
const VIEWS := {
	"match": [
		["match_middle", Vector3(0.0, 7.6, 20.5), Vector3(0.0, 1.3, 0.0), 36.0],
		["match_left", Vector3(-12.0, 7.6, 20.5), Vector3(-12.0, 1.3, 0.0), 36.0],
		["match_right", Vector3(12.0, 7.6, 20.5), Vector3(12.0, 1.3, 0.0), 36.0]],
	"eye": [
		["eye_left", Vector3(-8.0, 1.8, -14.0), Vector3(-24.0, 0.8, -21.0), 55.0],
		["eye_right", Vector3(8.0, 1.8, -14.0), Vector3(24.0, 0.8, -21.0), 55.0],
		["eye_barge", Vector3(8.5, 2.2, -15.5), Vector3(-6.0, 1.0, -25.0), 55.0],
		["eye_jetty", Vector3(12.0, 2.0, -15.5), Vector3(19.0, 0.3, -30.0), 55.0],
		["eye_street", Vector3(-4.0, 1.9, 20.6), Vector3(9.0, 0.6, 26.0), 50.0],
		["eye_stores", Vector3(-16.0, 1.9, 17.0), Vector3(-36.0, 3.2, 4.0), 55.0],
		["eye_right_end", Vector3(27.0, 1.8, 14.0), Vector3(34.0, 2.6, -14.0), 60.0],
		["eye_pitch", Vector3(-15.0, 1.7, 6.0), Vector3(12.0, 1.6, -14.0), 60.0]],
	"lot": [
		["lot_far_side", Vector3(-2.0, 1.75, -11.0), Vector3(-3.0, 1.9, -28.0), 60.0],
		["lot_tree", Vector3(4.6, 1.6, -20.5), Vector3(-0.4, 1.7, -28.0), 58.0],
		["lot_gardens", Vector3(-13.0, 2.6, -18.5), Vector3(-19.5, 1.2, -30.0), 58.0],
		["lot_gable", Vector3(17.0, 1.7, -16.5), Vector3(28.5, 4.3, -30.0), 60.0],
		["lot_garages", Vector3(-24.0, 1.8, -15.0), Vector3(-41.0, 1.6, -27.0), 58.0],
		["lot_street", Vector3(38.0, 1.8, -10.0), Vector3(42.5, 5.0, -50.0), 58.0],
		["lot_pitch", Vector3(-15.0, 1.7, 6.0), Vector3(12.0, 1.6, -14.0), 60.0],
		["lot_near", Vector3(-6.0, 1.9, 13.6), Vector3(5.0, 1.2, 30.0), 60.0],
		["lot_grass", Vector3(-23.6, 0.8, -15.0), Vector3(-29.0, 0.0, -19.5), 50.0]],
	"far": [
		["far_front", Vector3(20.0, 44.0, 46.0), Vector3(0.0, 5.0, 0.0), 44.0],
		["far_left", Vector3(-54.0, 44.0, 5.0), Vector3(0.0, 5.0, 0.0), 44.0],
		["far_back", Vector3(-10.0, 44.0, -46.0), Vector3(0.0, 5.0, 0.0), 44.0],
		["far_right", Vector3(54.0, 44.0, 5.0), Vector3(0.0, 5.0, 0.0), 44.0]],
}
## Frames to wait before a picture is taken.
const SETTLE := 6
## Frames the time a picture takes is the mean of.
const MEASURED := 20

var _wanted := {"ground": "old-harbour", "time": "", "weather": "", "to": "user://",
		"views": "match,eye", "set": "", "hide": ""}
var _flags := PackedStringArray()


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=", true, 1)
		if parts.size() == 2:
			_wanted[parts[0]] = parts[1]
		else:
			_flags.append(argument)
	_run.call_deferred()


func _run() -> void:
	var ground := GroundDatabase.new().find(_wanted["ground"])
	if ground == null:
		printerr("There is no ground \"%s\"." % _wanted["ground"])
		quit(1)
		return
	ground = ground.copy()
	for change in String(_wanted["set"]).split(",", false):
		var values := ground.to_dict()
		var pair := change.split(":")
		values[pair[0]] = str_to_var(pair[1]) if pair[1].is_valid_float() else pair[1]
		ground = GroundData.from_dict(values)
	var time := int(ground.time_of_day)
	if _wanted["time"] != "":
		time = int(MatchLighting.time_from_name(_wanted["time"]))
	var pitch := Pitch.new()
	var weather := Weather.from_name(_wanted["weather"])
	ground.lay_out(pitch, weather)
	var lighting := MatchLighting.new()
	lighting.weather = weather
	root.add_child(lighting)
	lighting.show_ground(ground, time)
	var stadium := StadiumView.new()
	root.add_child(stadium)
	var began := Time.get_ticks_msec()
	stadium.build(pitch, ground)
	stadium.set_weather(weather)
	var weather_view := WeatherView.new()
	root.add_child(weather_view)
	weather_view.show_weather(weather, ground, lighting.cloud_light(), stadium.shelter)
	print("built in %d ms" % (Time.get_ticks_msec() - began))
	stadium.set_lights(lighting.lamps(), lighting.floodlights())
	if not _flags.has("bare"):
		var cage := PitchView.new()
		root.add_child(cage)
		cage.build(pitch, ground)
		for part in String(_wanted["hide"]).split(",", false):
			var found := cage.find_child(part, true, false) as Node3D
			if found == null:
				printerr("The cage has no part \"%s\"." % part)
			else:
				found.hide()
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var camera := Camera3D.new()
	camera.near = 0.3
	camera.far = 600.0
	root.add_child(camera)
	camera.current = true
	DirAccess.make_dir_recursive_absolute(_wanted["to"])
	var wanted := String(_wanted["views"]).split(",")
	for group: String in VIEWS:
		for view: Array in VIEWS[group]:
			if not wanted.has(group) and not wanted.has(view[0]):
				continue
			camera.fov = view[3]
			camera.look_at_from_position(view[1], view[2])
			var took := 0.0
			for i in SETTLE:
				await process_frame
			for i in MEASURED:
				await process_frame
				took += RenderingServer.viewport_get_measured_render_time_gpu(
						root.get_viewport_rid()) / MEASURED
			var picture := root.get_texture().get_image()
			picture.save_png(String(_wanted["to"]).path_join(view[0] + ".png"))
			print("%s: %d draw calls, %d triangles, %.2f ms" % [view[0],
					RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), took])
	quit()
