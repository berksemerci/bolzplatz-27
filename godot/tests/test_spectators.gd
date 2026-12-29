# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The people who watch: that they sit where Seating has places, as many as
## have come, that the match moves them, and that they cost no more than they
## may.

const SHIRTS: Array[Color] = [Color("1f6fb2"), Color("c8452f")]
const FOLDER := "res://art/models/spectators/"
## The most that may be drawn during a match, and read from the disk.
const TRIANGLES := 260_000
const DRAW_CALLS := 14
const BYTES := 4 * 1024 * 1024


func test_everybody_who_comes_has_a_place() -> void:
	var ground := _ground(3, 3)
	var room := Seating.capacity(ground)
	for crowd: int in [0, 1, 6, 12, 150, room, room + 50, -1]:
		var view := _view(ground, crowd, false)
		var wanted := room if crowd < 0 else mini(crowd, room)
		check(_count(view, "Body") == wanted, "%d bodies for %d people" % [wanted, crowd])
		check(_count(view, "Head") == wanted, "and as many heads")
		check(_count(view, "Shade") == wanted, "and spots of shade")
		check(_count(view, "Scarf") <= SpectatorsView.SCARVES, "not too many scarves")
		view.free()
	var elsewhere := GroundDatabase.new().find("old-harbour")
	var nobody := _view(elsewhere, 100, false)
	check(nobody.get_child_count() == 0, "a cage in the town has no room for anybody")
	nobody.free()


func test_they_are_on_their_places() -> void:
	var ground := _ground(3, 1)
	var crowd := 90
	var places := Seating.places(ground).slice(0, crowd)
	var found := 0
	for at: Transform3D in _people(ground, crowd):
		for place: Seating.Place in places:
			var off := at.origin - place.at.origin
			# Big and small people sit at the same height, not on the same floor.
			if Vector2(off.x, off.z).length() < 0.001 and absf(off.y) < 0.1:
				found += 1
				check(at.basis.z.normalized().dot(place.at.basis.z) > 0.9,
						"who sits there looks at the pitch")
				check_near((at * Vector3(0.0, Seating.SEAT_HEIGHT, 0.0)).y,
						place.at.origin.y + Seating.SEAT_HEIGHT,
						0.04 if place.kind == Seating.Kind.STANDING else 0.001,
						"and is as high as the seat")
				break
	check(found == crowd, "all %d are where Seating has them (%d)" % [crowd, found])
	check_near(SpectatorsView.CLIPS.data["seat"], Seating.SEAT_HEIGHT, 0.0001,
			"the models sit as high as the seats are")


func test_they_are_the_same_people_every_time() -> void:
	var ground := _ground(2, 2)
	var view := SpectatorsView.new()
	var other := SpectatorsView.new()
	var some := view._write_all(ground, 200)
	check(not (some[0] as Dictionary).is_empty(), "there are people")
	check(some == other._write_all(ground, 200), "they are the same another time")
	view.free()
	other.free()


func test_a_match_leaves_out_the_south_side() -> void:
	var ground := _ground(3, 3)
	var view := _view(ground, -1, true)
	var parts := view.get_children()
	var elsewhere := Seating.places(ground).filter(func(p: Seating.Place) -> bool:
		return p.side != Seating.Stand.SOUTH).size()
	check(_count(view, "Body") == elsewhere, "nobody on the south side is drawn")
	view.set_in_match(false)
	check(_count(view, "Body") == Seating.capacity(ground), "another camera sees them")
	check(view.get_children() == parts, "and nothing was built again for that")
	view.set_in_match(true)
	check(_count(view, "Body") == elsewhere, "and back")
	view.free()


func test_they_stay_cheap() -> void:
	for ground: GroundData in [_ground(3, 3), _full(Seating.Shape.ANGULAR),
			_full(Seating.Shape.ROUND)]:
		var full := _view(ground, -1, true)
		var all := _triangles(full)
		check(all <= TRIANGLES, "a full ground has %d triangles" % all)
		var calls := full.get_children().filter(func(part: Node3D) -> bool:
			return part.visible).size()
		check(calls <= DRAW_CALLS, "in %d draw calls" % calls)
		full.free()
	# Few people may have all the triangles there are, during a match too.
	var ground := _full(Seating.Shape.ROUND)
	var view: SpectatorsView
	for crowd: int in [12, 60, 150, 200, 300, 450, 700, 900, 1300]:
		view = _view(ground, crowd, true)
		var near := _triangles(view)
		check(near <= TRIANGLES, "%d people have %d triangles" % [crowd, near])
		if crowd <= 60:
			check(near > crowd * 1000, "%d people are drawn as good as they are" % crowd)
		view.free()
	var bytes := 0
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() in ["glb", "webp", "exr", "json"]:
			bytes += FileAccess.open(FOLDER + file, FileAccess.READ).get_length()
	check(bytes <= BYTES, "the files have %d bytes" % bytes)


func test_visitors_sit_together() -> void:
	var visitors: Array[Vector3] = []
	var people := _people(_ground(3, 2), 300)
	for at in people:
		if people[at] & SpectatorsView.Mark.AWAY:
			visitors.append(at.origin)
	check_between(visitors.size(), 10, SpectatorsView.VISITORS, "a handful have come along")
	var middle := Vector3.ZERO
	for at in visitors:
		middle += at / visitors.size()
	for at in visitors:
		check(at.distance_to(middle) < 6.0, "they sit together (%.1f m)" % at.distance_to(middle))
	# With a stand in the corner on the far side they have that one.
	people = _people(_full(Seating.Shape.ROUND), -1)
	var corner := Seating.corner_frame(Seating.Quarter.NORTH_EAST).origin
	var count := 0
	for at in people:
		if people[at] & SpectatorsView.Mark.AWAY:
			count += 1
			check(at.origin.distance_to(corner) < 8.0, "all of them are in the corner")
	check(count == SpectatorsView.VISITORS_IN_CORNER, "%d visitors" % count)


func test_the_match_moves_them() -> void:
	var view := _view(_ground(3, 1), 100, true)
	var sim := MatchSim.new()
	view._process(1.0)
	check(_moods(view) == ([0, 0] as Array[int]), "at first nothing has happened")
	view.handle_event({"type": &"goal", "team": 1, "player": 7, "own_goal": false}, sim)
	check(_moods(view) == ([SpectatorsView.Mood.DISMAY, SpectatorsView.Mood.JOY] as Array[int]),
			"a goal pleases one side and hurts the other")
	view._process(6.0)
	sim.ball.velocity = Vector3(22.0, 1.0, 0.0)
	view.handle_event({"type": &"shot", "player": 0}, sim)
	view._process(0.5)
	check(_moods(view)[0] == SpectatorsView.Mood.DISMAY, "a shot alone does not move them")
	view.handle_event({"type": &"parry", "player": 5}, sim)
	check(_moods(view)[0] == SpectatorsView.Mood.SUSPENSE, "one that was kept out does")
	view.handle_event({"type": &"half_time"}, sim)
	check(_moods(view) == ([SpectatorsView.Mood.APPLAUSE, SpectatorsView.Mood.APPLAUSE] as Array[int]),
			"at half time all of them clap")
	view.handle_event({"type": &"shot", "player": 0}, sim)
	view._process(5.0)
	view.handle_event({"type": &"hit", "tag": &"post"}, sim)
	check(_moods(view)[0] == SpectatorsView.Mood.APPLAUSE, "a shot from long ago is forgotten")
	sim.ball.velocity = Vector3(5.0, 0.0, 0.0)
	view.handle_event({"type": &"shot", "player": 0}, sim)
	view.handle_event({"type": &"out", "restart": MatchSim.Restart.GOAL_KICK, "team": 1}, sim)
	check(_moods(view)[0] == SpectatorsView.Mood.APPLAUSE, "and a weak one too")
	view.welcome()
	check(_moods(view) == ([SpectatorsView.Mood.WELCOME, SpectatorsView.Mood.WELCOME] as Array[int]),
			"both sides greet the teams")
	view.free()


func test_people_sit_in_the_corners() -> void:
	for shape: Seating.Shape in Seating.Shape.values():
		var ground := _full(shape)
		var people := _people(ground, -1)
		var spots: Dictionary[Vector2i, bool] = {}
		for at in people:
			spots[_spot(at.origin)] = true
		var there := 0
		for place in Seating.places(ground):
			if place.corner >= 0:
				there += int(spots.has(_spot(place.at.origin)))
		var wanted := 0
		for corner: Seating.Quarter in Seating.Quarter.values():
			for tier in range(1, Seating.TIERS + 1):
				wanted += Seating.corner_seats(corner, tier)
		check(there == wanted, "%d people for %d seats in the corners" % [there, wanted])
		for at in people:
			if people[at] & SpectatorsView.Mark.ASIDE:
				continue
			# Nobody looks away from the pitch, whichever way his row turns.
			var middle := Vector3(-at.origin.x, 0.0, -at.origin.z)
			check(at.basis.z.dot(middle) > 0.0, "who sits at %v looks at the pitch" % at.origin)


func test_who_talks_has_somebody_to_talk_to() -> void:
	var ground := _full(Seating.Shape.ROUND)
	var view := SpectatorsView.new()
	var guests := view._guests(ground, Seating.places(ground))
	view.free()
	var left: Array[SpectatorsView.Guest] = []
	var right: Array[SpectatorsView.Guest] = []
	for guest in guests:
		if guest.talks == SpectatorsView.Mark.LEFT:
			left.append(guest)
		elif guest.talks == SpectatorsView.Mark.RIGHT:
			right.append(guest)
	check(left.size() == right.size(), "they talk two by two")
	check(left.size() > guests.size() / 5, "many talk (%d pairs)" % left.size())
	var in_wedges := 0
	for one in left:
		var here := one.place.at.affine_inverse()
		var found := 0
		for other in right:
			var off := here * other.place.at.origin
			found += int(one.pair == other.pair and off.x > 0.3
					and off.length() < SpectatorsView.NEIGHBOURS)
		check(found == 1, "who turns to his left finds somebody there who turns to him")
		var way := one.place.at.basis.z
		in_wedges += int(one.place.corner >= 0 and minf(absf(way.x), absf(way.z)) > 0.1)
	check(in_wedges > 10, "in round rows, too (%d pairs)" % in_wedges)


func test_vendors_and_guests_of_the_kiosk() -> void:
	for step in range(0, 4):
		var ground := _full(Seating.Shape.ANGULAR)
		ground.kiosk = step
		var room := Seating.capacity(ground)
		var guests: int = [0, 3, 5, 8][step]
		var view := _view(ground, -1, true)
		var marks := _people(ground, -1)
		var selling := 0
		var drinking := 0
		var kiosk := Seating.kiosk_place(ground).affine_inverse()
		for at in marks:
			selling += int(marks[at] & SpectatorsView.Mark.SELLS != 0)
			drinking += int(marks[at] & SpectatorsView.Mark.DRINKS != 0)
			if marks[at] & SpectatorsView.Mark.ASIDE and not marks[at] & SpectatorsView.Mark.SELLS:
				var where := kiosk * at.origin
				check(where.z > 0.6 and where.z < 3.7, "at the kiosk the lane stays free")
		check(selling == Seating.vendors(ground).size(), "%d sell" % selling)
		check(drinking == [0, 2, 2, 4][step], "%d have a cup" % drinking)
		check(marks.size() == room + selling + guests, "they come on top of those who watch")
		var in_match := _count(view, "Body")
		check(_count(view, "Kiosk") == 0, "during a match nobody is at the kiosk")
		view.set_in_match(false)
		check(_count(view, "Body") == room + selling, "everybody is there before it")
		check(_count(view, "KioskBody") == guests, "and so are the guests of the kiosk")
		var south := Seating.places(ground).filter(func(p: Seating.Place) -> bool:
			return p.side == Seating.Stand.SOUTH).size()
		check(in_match == room + selling - south, "during a match the south side is left out")
		view.free()
	# Where the kiosk stands beside the pitch the ball may come, so nobody is there.
	var open := _ground(3, 3)
	open.kiosk = 3
	check(_people(open, -1).size() == Seating.capacity(open), "no corner, no guests")
	var few := _full(Seating.Shape.ANGULAR)
	few.kiosk = 3
	check(_people(few, 12).size() == 12 + 3 + 1, "if few have come, few are at the kiosk")


## The shader knows what people do by numbers, the picture by names.
func test_the_shader_knows_every_movement() -> void:
	var rows: int = SpectatorsView.CLIPS.data["rows"]
	var bones: int = SpectatorsView.CLIPS.data["bones"]
	check(SpectatorsView.POSES.get_width() == bones * 4, "two pixels for each bone, twice")
	check(SpectatorsView.POSES.get_height() == rows, "a row for each moment")
	var code := SpectatorsView.SHADER.code
	var clips: Array = SpectatorsView.CLIPS.data["clips"]
	check(code.contains("const int CLIPS = %d;" % clips.size()), "it knows all of them")
	var other_names := {"head": "HANDS_TO_HEAD"}
	var next := 0
	for i in clips.size():
		var title: String = clips[i]["name"]
		var known: String = other_names.get(title, title.to_upper())
		check(code.contains("const int %s = %d;" % [known, i]), "%s is number %d" % [title, i])
		check(clips[i]["start"] == next, "%s follows the one before" % title)
		next += int(clips[i]["attack"] + clips[i]["loop"] + clips[i]["release"])
	check(next == rows, "and the last ends with the picture")


func test_every_body_and_head_is_there_three_times() -> void:
	for title: String in Array(SpectatorsView.BODIES + SpectatorsView.HEADS) \
			+ [SpectatorsView.SCARF]:
		var near := SpectatorsView._triangles(SpectatorsView._mesh(title))
		var far := SpectatorsView._triangles(SpectatorsView._mesh(title + SpectatorsView.LEVELS[1]))
		var least := SpectatorsView._triangles(SpectatorsView._mesh(title + SpectatorsView.LEVELS[2]))
		check(near > far * 2 and far > least and least > 0,
				"%s has %d triangles, %d and %d" % [title, near, far, least])


## An empty lot with so many steps of benches and stands on all sides.
func _ground(benches: int, tiers: int) -> GroundData:
	var ground := GroundData.new()
	ground.setting = GroundData.Setting.LOT
	ground.side_benches = benches
	for key in Seating.SIDE_KEYS:
		ground.set(key, tiers)
	return ground


## The same with everything there can be in the corners, and a kiosk.
func _full(shape: Seating.Shape) -> GroundData:
	var ground := _ground(3, 3)
	for key in Seating.CORNER_KEYS:
		ground.set(key, Seating.TIERS)
	ground.corner_shape = shape
	ground.kiosk = 3
	return ground


## A place seen from above: how high people are differs a little with their size.
func _spot(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x * 50.0), roundi(at.z * 50.0))


## Where everybody is, and the marks he has (`SpectatorsView.Mark`).
func _people(ground: GroundData, crowd: int) -> Dictionary[Transform3D, int]:
	var view := SpectatorsView.new()
	var found: Dictionary[Transform3D, int] = {}
	for written: Array in [view._write_all(ground, crowd),
			view._write(view._at_kiosk(ground, crowd), 0)]:
		var lines: Dictionary = written[0]
		for title: String in lines:
			if not title.begins_with("body"):
				continue
			var all: PackedFloat32Array = lines[title]
			for i in range(0, all.size(), SpectatorsView.FLOATS):
				var at := Transform3D(Vector3(all[i], all[i + 4], all[i + 8]),
						Vector3(all[i + 1], all[i + 5], all[i + 9]),
						Vector3(all[i + 2], all[i + 6], all[i + 10]),
						Vector3(all[i + 3], all[i + 7], all[i + 11]))
				found[at] = roundi(all[i + 17])
	view.free()
	return found


func _view(ground: GroundData, crowd: int, in_match: bool) -> SpectatorsView:
	var view := SpectatorsView.new()
	view.build(ground, crowd, SHIRTS, in_match)
	return view


## How many are drawn in all parts whose name begins like this.
func _count(view: SpectatorsView, title: String) -> int:
	var count := 0
	for part: MultiMeshInstance3D in view.get_children():
		if part.name.begins_with(title):
			count += part.multimesh.visible_instance_count
	return count


func _triangles(view: SpectatorsView) -> int:
	var count := 0
	for part: MultiMeshInstance3D in view.get_children():
		count += part.multimesh.visible_instance_count * (2 if part.name.ends_with("Shade") else
				SpectatorsView._triangles(part.multimesh.mesh))
	return count


## What moved the home and the away team's people last.
func _moods(view: SpectatorsView) -> Array[int]:
	return [int(view._moments[0].y), int(view._moments[2].y)]
