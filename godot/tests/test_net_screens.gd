# SPDX-License-Identifier: GPL-2.0-or-later
extends TestCase
## The screens of a match of two machines: the entry in the main menu, the
## screen on which one hosts and the other joins, the one on which the two
## agree on the match, and what lies over the match itself. Where two screens
## talk to each other they do it over 127.0.0.1 or over a way inside the
## program.

const VERSION := "test"


## The names of the controls that can take the focus but cannot be got to
## from where the focus starts.
func _stranded(screen: UiScreen) -> Array[String]:
	var reached := Ui.reachable(screen.first_focus())
	var stranded: Array[String] = []
	for control in Ui.focusable(screen):
		if not reached.has(control):
			stranded.append("%s %s" % [control.get_class(), str(control.get("text"))])
	return stranded


## Every text a screen shows, in one piece.
func _words(root: Node) -> String:
	var words := ""
	if root is Label or root is Button:
		words += str(root.get("text")) + "\n"
	for child in root.get_children(true):
		words += _words(child)
	return words


## Lets the screens hear and answer until `done` says so. The way between
## them may be the real one, so a moment passes between two frames.
func _pump(lobbies: Array[NetLobbyScreen], done: Callable, frames := 3000) -> bool:
	for frame in frames:
		for lobby in lobbies:
			lobby.poll()
		if done.call():
			return true
		OS.delay_msec(1)
	return false


## What is said in the line of this name, out of all lines of a match.
func _said(lines: PackedStringArray, line: String) -> String:
	return lines[NetLobbyScreen.LINES.find(line)]


## What the other side, which only looks on, reads in all its lines.
func _shown(lobby: NetLobbyScreen) -> PackedStringArray:
	var shown := PackedStringArray()
	for value in lobby.values:
		shown.append(value.text)
	return shown


## Two screens on which a match is agreed, the host's first, joined by a way
## inside the program.
func _lobbies() -> Array[NetLobbyScreen]:
	NetLobbyScreen.remembered = {}
	var ways := MemoryTransport.pair()
	var lobbies: Array[NetLobbyScreen] = []
	for end in 2:
		var lobby := NetLobbyScreen.new()
		lobby.session = NetSession.new(ways[end], end == 0, VERSION)
		lobby.address = "192.0.2.7"
		lobby.port = 27270
		lobby.ensure_built()
		lobbies.append(lobby)
	return lobbies


func _met(lobbies: Array[NetLobbyScreen]) -> Callable:
	return func() -> bool:
		return lobbies[0].session.is_connected_to_other() \
				and lobbies[1].session.is_connected_to_other() \
				and lobbies[1].session.offer != null and lobbies[0].session.rtt_frames() >= 0


func _tidy(screens: Array) -> void:
	for screen: Node in screens:
		screen.free()
	NetPlay.current = null
	NetLobbyScreen.remembered = {}
	Ui.wanted_scene = ""
	Ui.settings.reset("network")


func test_the_main_menu_leads_to_the_network_match() -> void:
	var menu := MainMenu.new()
	menu.network = true
	menu.ensure_built()
	var entry := menu.entry_button("Network match")
	check(entry != null and not entry.disabled, "the main menu has an entry for it")
	check(_stranded(menu).is_empty(), "which the focus gets to")
	Ui.wanted_scene = ""
	entry.pressed.emit()
	check(Ui.wanted_scene == NetMenuScreen.SCENE and ResourceLoader.exists(NetMenuScreen.SCENE),
			"and which leads to its screen")
	var scene := (load(NetMenuScreen.SCENE) as PackedScene).instantiate()
	check(scene is NetMenuScreen, "that scene is the screen to host or to join")
	scene.free()
	menu.free()
	var without := MainMenu.new()
	without.network = false
	without.ensure_built()
	check(without.entry_button("Network match") == null and _stranded(without).is_empty(),
			"a build that cannot reach another machine leaves the entry out")
	check(EnetTransport.available(), "this one can reach it")
	without.free()
	Ui.wanted_scene = ""


func test_the_screen_says_what_a_network_match_takes() -> void:
	Ui.settings.reset("network")
	var screen := NetMenuScreen.new()
	screen.network = true
	screen.ensure_built()
	var words := _words(screen)
	for needed: String in ["two machines", "same network", "forwarded",
			"One person plays at each machine"]:
		check(words.contains(needed), "it says: %s" % needed)
	check(screen.port.text == str(EnetTransport.DEFAULT_PORT) and screen.address.text == "",
			"the port starts as the one of the game, the address empty")
	check(screen.first_focus() == screen.host_button and _stranded(screen).is_empty(),
			"every field and button can be reached: %s" % [_stranded(screen)])
	check(Ui.focusable(screen).has(screen.port) and Ui.focusable(screen).has(screen.address)
			and Ui.focusable(screen).has(screen.join_button), "the fields and both buttons")
	screen.free()
	var without := NetMenuScreen.new()
	without.network = false
	without.ensure_built()
	check(_words(without).contains(NetMenuScreen.NO_NETWORK),
			"a build that cannot reach another machine says so")
	check(Ui.focusable(without).size() == 1
			and (without.first_focus() as Button).text == "Back"
			and not without.port.editable, "and offers nothing but the way back")
	without.host()
	without.join()
	check(without.above() == null and without.message.text == NetMenuScreen.NO_NETWORK,
			"hosting and joining do nothing there")
	without.free()


func test_a_port_and_an_address_are_checked_before_they_are_used() -> void:
	Ui.settings.reset("network")
	var screen := NetMenuScreen.new()
	screen.network = true
	screen.bind_address = "127.0.0.1"
	screen.ensure_built()
	for wrong: String in ["", "80", "1023", "65536", "70000", "abc", "2727x", "-5", "2 7"]:
		screen.port.text = wrong
		screen.message.text = ""
		screen.host()
		check(screen.above() == null and screen.message.text == NetMenuScreen.BAD_PORT
				and screen.port_number() == -1, "'%s' is not taken for a port" % wrong)
	screen.port.text = " 2727"
	check(screen.port_number() == 2727, "a port with a blank before it is one")
	screen.address.text = "  "
	screen.join()
	check(screen.above() == null and screen.message.text == NetMenuScreen.NO_ADDRESS,
			"joining asks for an address first")
	for wrong: String in ["not an address", "http://example", "a/b", "x@y", ".local", "-x",
			"a..b", "b.", "a".repeat(64), "192.168.1.20:27270"]:
		screen.address.text = wrong
		screen.join()
		check(screen.above() == null and screen.message.text == NetMenuScreen.BAD_ADDRESS
				and not NetMenuScreen.is_address(wrong),
				"'%s' is not taken for an address" % wrong.left(24))
	for right: String in ["192.168.1.20", "10.0.0.2", "localhost", "my-pc.local", "::1",
			"fe80::1", "PC7"]:
		check(NetMenuScreen.is_address(right), "'%s' can be an address" % right)
	check(not NetMenuScreen.is_address("a".repeat(300)) and screen.address.max_length == 253,
			"an address has an end")
	check(Ui.settings.value("network", "address") == ""
			and Ui.settings.value("network", "port") == EnetTransport.DEFAULT_PORT,
			"nothing of all that was remembered")
	var settings := GameSettings.new()
	settings.set_value("network", "port", 99)
	check(settings.value("network", "port") == 1024, "a remembered port stays in its range")
	settings.set_value("network", "address", 12)
	check(settings.value("network", "address") == "", "and an address is a text or nothing")
	screen.free()


## Where a session stands, for the message of a test that fails.
func _account(session: NetSession) -> String:
	var ways: Array = NetTransport.State.keys()
	return "%s %s, end %s, way %s, frame %d, quiet for %d, waiting %d, ready %s %s, garbage %d" % [
			"host" if session.hosting else "guest", NetSession.State.keys()[session.state],
			NetSession.End.keys()[session.end], ways[session.transport.state()], session._frame,
			session._quiet, session.waiting, session.ready, session.other_ready, session.garbage]


func test_one_hosts_and_the_other_joins() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	Ui.settings.reset("network")
	NetLobbyScreen.remembered = {}
	var port := free_port()
	var hosting := NetMenuScreen.new()
	hosting.bind_address = "127.0.0.1"
	hosting.ensure_built()
	hosting.port.text = str(port)
	hosting.host()
	var host := hosting.above() as NetLobbyScreen
	check(host != null and host.session.hosting and hosting.message.text == "",
			"hosting opens the port and leads to the screen of the match")
	check(Ui.settings.value("network", "port") == port, "the port is remembered")
	var again := NetMenuScreen.new()
	again.bind_address = "127.0.0.1"
	again.ensure_built()
	again.host()
	check(again.above() == null
			and again.message.text == NetSession.text(NetSession.End.FAILED),
			"a port that is in use is said to be: %s" % again.message.text)
	again.free()
	var joining := NetMenuScreen.new()
	joining.ensure_built()
	check(joining.port.text == str(port), "the screen offers the port used last")
	joining.address.text = "127.0.0.1"
	joining.join()
	var other := joining.above() as NetLobbyScreen
	check(other != null and not other.session.hosting, "joining leads to the same screen")
	check(Ui.settings.value("network", "address") == "127.0.0.1", "the address is remembered")
	if host == null or other == null:
		return
	host.ensure_built()
	other.ensure_built()
	check(_words(host).contains("port %d" % port) and _words(host).contains("router"),
			"the host is told his port and what somebody outside his network needs")
	check(_words(other).contains("127.0.0.1") and _words(other).contains("Looking for the host"),
			"the other one is told where he is looking")
	check(not Ui.focusable(host).has(host.ready_button)
			and not Ui.focusable(other).has(other.ready_button),
			"nobody can be ready before the two have met")
	var lobbies: Array[NetLobbyScreen] = [host, other]
	check(_pump(lobbies, _met(lobbies)), "the two meet over 127.0.0.1")
	check(_words(host).contains("The other side is here") and _words(host).contains(" ms"),
			"both are told so, and how long the line is: %s" % host.status.text)
	var read := _shown(other)
	check(_said(read, "Home team") == host.database.teams[host.home.index].name
			and _said(read, "Away team") == host.database.teams[host.away.index].name,
			"the other one sees the teams the host picked")
	host.toggle_ready()
	other.toggle_ready()
	var both_started := func() -> bool:
		return host.started and other.started
	check(_pump(lobbies, both_started), "when both are ready the match starts on both: %s; %s"
			% [_account(host.session), _account(other.session)])
	check(NetPlay.current != null and Ui.wanted_scene == NetMatchScene.SCENE
			and ResourceLoader.exists(NetMatchScene.SCENE), "in the scene of a network match")
	check(host.session.delay == other.session.delay and host.session.delay >= NetSession.MIN_DELAY,
			"with the same delay on both (%d ticks)" % host.session.delay)
	host.session.leave()
	other.session.leave()
	_tidy([hosting, joining])


func test_nobody_at_the_address_is_said_in_plain_words() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	Ui.settings.reset("network")
	var screen := NetMenuScreen.new()
	screen.ensure_built()
	screen.port.text = str(free_port())
	screen.address.text = "127.0.0.1"
	screen.join()
	var lobby := screen.above() as NetLobbyScreen
	check(lobby != null, "joining sets out")
	if lobby == null:
		return
	lobby.ensure_built()
	for frame in NetSession.LOST_FRAMES + 5:
		lobby.poll()
	check(screen.above() == null and screen.page.visible, "ten seconds later it has given up")
	check(screen.message.text == NetSession.text(NetSession.End.NOBODY)
			and screen.message.text.contains("Nobody answers"),
			"and says that nobody answers: %s" % screen.message.text)
	var named := EnetTransport.join("a..b", 27270)
	var session := NetSession.new(named, false, VERSION)
	for frame in 400:
		session.update()
		if session.state == NetSession.State.OVER:
			break
		OS.delay_msec(5)
	check(session.end == NetSession.End.NOBODY,
			"a name no machine has is nobody as well (end %d)" % session.end)
	_tidy([screen])


func test_a_host_is_found_by_the_name_of_his_machine() -> void:
	if not EnetTransport.available():
		check(true, "this build has no ENet: nothing to try")
		return
	var own := IP.resolve_hostname("localhost")
	if not own.is_valid_ip_address():
		check(true, "this machine does not know itself by name: nothing to try")
		return
	var port := free_port()
	var host := NetSession.new(EnetTransport.host(port, own), true, VERSION)
	var other := NetSession.new(EnetTransport.join("localhost", port), false, VERSION)
	check(host.transport.state() != NetTransport.State.CLOSED, "the host opens its port")
	var met := false
	for frame in 3000:
		host.update()
		other.update()
		met = host.is_connected_to_other() and other.is_connected_to_other()
		if met or other.state == NetSession.State.OVER:
			break
		OS.delay_msec(1)
	check(met, "the name is looked up and the two meet (end %d)" % other.end)
	host.leave()
	other.leave()


func test_the_host_picks_the_match_and_the_other_side_sees_it() -> void:
	var lobbies := _lobbies()
	var host := lobbies[0]
	var other := lobbies[1]
	check(_stranded(host).is_empty() and _stranded(other).is_empty(),
			"every control of both screens can be reached")
	check(host.first_focus() == host.home and (other.first_focus() as Button).text == "Leave",
			"before the two have met, the host starts at his teams")
	check(Ui.focusable(other).size() == 1, "and the other side can only leave")
	check(_pump(lobbies, _met(lobbies), 200), "the two meet")
	check(other.values.size() == NetLobbyScreen.LINES.size(), "the other side has every line")
	var first := NetLobbyScreen.describe(host.session.offer, 1)
	var shown := _shown(other)
	check(shown == first and _said(shown, "You play") == "The away team"
			and _said(shown, "Other side") == "Against you"
			and _said(shown, "Computer") == NetLobbyScreen.NO_COMPUTER,
			"and reads the match from them: %s" % [shown])
	check(not Ui.focusable(host).has(host.level),
			"with a person in each team there is no computer to set")
	other.toggle_ready()
	var heard_ready := func() -> bool:
		return host.session.other_ready
	_pump(lobbies, heard_ready, 200)
	check(host.readiness.text.contains("the other side is ready")
			and host.readiness.text.contains("You are not ready yet"),
			"the host sees that the other side is ready: %s" % host.readiness.text)
	check(other.ready_button.text == "Not ready after all", "who is ready can take it back")
	host.home.step(1)
	host.ground.step(3)
	host.side.step(1)
	host.other.step(1)
	host.half.step(1)
	host.decider.step(1)
	check(Ui.focusable(host).has(host.level) and _stranded(host).is_empty(),
			"two who play together set how well the computer plays")
	host.level.step(1)
	var seen := func() -> bool:
		var now := _shown(other)
		return _said(now, "Home team") == host.database.teams[host.home.index].name \
				and _said(now, "Half length") == host.half.text() and not other.session.ready
	_pump(lobbies, seen, 200)
	shown = _shown(other)
	check(_said(shown, "Home team") == host.database.teams[host.home.index].name
			and _said(shown, "You play") == "The away team"
			and _said(shown, "Ground") == host.ground.text()
			and _said(shown, "Other side") == "With you"
			and _said(shown, "Computer") == host.level.text()
			and _said(shown, "Half length") == host.half.text()
			and _said(shown, "If it is level") == host.decider.text(),
			"what the host changes, the other side sees: %s" % [shown])
	check(not other.session.ready and not host.session.other_ready
			and other.ready_button.text == "Ready",
			"and whoever was ready for the old match is asked again")
	var offer := host.session.offer
	check(offer.sides == PackedInt32Array([1, 1]) and offer.machines == PackedInt32Array([0, 1])
			and offer.levels[0] == host.level.index and offer.needs_winner,
			"the offer is the match of the controls")
	check(NetLobbyScreen.remembered.get("other") == 1, "the host's choice is remembered")
	host.toggle_ready()
	other.toggle_ready()
	var both_started := func() -> bool:
		return host.started and other.started
	check(_pump(lobbies, both_started, 300), "both ready: the match starts")
	var play := NetPlay.current
	check(play.setup.ground != null and play.setup.ground.name == host.ground.text(),
			"at the ground the host picked")
	check(play != null and play.sim.people_count(1) == 2 and play.sim.people_count(0) == 0
			and play.setup.title == "Network match", "and is the match that was agreed")
	_tidy(lobbies)


func test_the_host_picks_the_formations_as_well() -> void:
	var lobbies := _lobbies()
	var host := lobbies[0]
	var other := lobbies[1]
	check(_pump(lobbies, _met(lobbies), 200), "the two meet")
	var teams := host.database.teams
	var before := teams.map(func(team: TeamData) -> Dictionary: return team.to_dict())
	var choosers: Array[UiChooser] = [host.home_formation, host.away_formation]
	for side in 2:
		var usual := Formation.NAMES[teams[[host.home, host.away][side].index].formation]
		check(choosers[side].text() == usual and Ui.reachable(host.home).has(choosers[side]),
				"side %d starts in the formation its team is known for, %s" % [side, usual])
	other.toggle_ready()
	_pump(lobbies, func() -> bool: return host.session.other_ready, 200)
	for side in 2:
		choosers[side].step(1 + side)
	var seen := func() -> bool:
		return _said(_shown(other), "Home formation") == choosers[0].text() \
				and _said(_shown(other), "Away formation") == choosers[1].text()
	check(_pump(lobbies, seen, 200),
			"the other side sees what the host picks: %s" % [_shown(other)])
	check(not other.session.ready and not host.session.other_ready,
			"and is asked again, because it is another match")
	check(NetLobbyScreen.remembered.get("home_formation") == choosers[0].index
			and NetLobbyScreen.remembered.get("away_formation") == choosers[1].index,
			"the formations are remembered")
	var again := NetLobbyScreen.new()
	again.session = NetSession.new(MemoryTransport.pair()[0], true, VERSION)
	again.ensure_built()
	check(again.home_formation.index == choosers[0].index
			and again.away_formation.index == choosers[1].index, "and offered the next time")
	again.free()

	host.toggle_ready()
	other.toggle_ready()
	var started := {}
	var both_started := func() -> bool:
		for lobby in lobbies:
			if lobby.started and not started.has(lobby):
				started[lobby] = NetPlay.current
		return started.size() == 2
	check(_pump(lobbies, both_started, 300), "both ready: the match starts")
	for side in 2:
		var wanted := teams[[host.home, host.away][side].index].in_formation(
				choosers[side].index as Formation.Kind)
		for lobby in lobbies:
			var team := lobby.session.offer.teams[side]
			check(team.formation == wanted.formation and range(MatchSim.TEAM_SIZE).all(
					func(slot: int) -> bool:
						return team.players[slot].name == wanted.players[slot].name),
					"side %d: both play the six of %s" % [side, choosers[side].text()])
	for i in teams.size():
		check(teams[i].to_dict() == before[i], "%s themselves are as they were" % teams[i].name)
	_tidy(lobbies)

	lobbies = _lobbies()
	host = lobbies[0]
	teams = host.database.teams
	host.home_formation.step(1)
	host.away_formation.step(1)
	var away := host.away_formation.index
	host.home.step(-1)
	check(host.home_formation.index == teams[host.home.index].formation
			and host.away_formation.index == away,
			"another team plays as it always does, and the other side as it was told")
	host.home.step(1)
	host.home.step(1)
	check(host.home.index != host.away.index
			and host.away_formation.index == teams[host.away.index].formation,
			"so does the team that makes way because nobody plays himself")
	_tidy(lobbies)


func test_a_match_for_more_people_than_sit_there_is_not_started() -> void:
	var ways := MemoryTransport.pair()
	var host := NetSession.new(ways[0], true, VERSION)
	var lobby := NetLobbyScreen.new()
	lobby.session = NetSession.new(ways[1], false, VERSION)
	lobby.ensure_built()
	var database := TeamDatabase.new()
	var offer := NetOffer.new()
	offer.teams.append(database.teams[0])
	offer.teams.append(database.teams[1])
	offer.machines = PackedInt32Array([0, 1, 1])
	offer.sides = PackedInt32Array([0, 1, 1])
	check(host.propose(offer), "a host proposes a match for two people at the other machine")
	for frame in 80:
		host.update()
		lobby.poll()
	check(lobby.session.offer != null and lobby.values[0].text == database.teams[0].name,
			"the screen shows it")
	check(lobby.readiness.text == NetLobbyScreen.CROWDED
			and not Ui.focusable(lobby).has(lobby.ready_button),
			"but says that it cannot start it, and nobody can be ready for it")
	lobby.toggle_ready()
	host.set_ready(true)
	for frame in 80:
		host.update()
		lobby.poll()
	check(not lobby.started and NetPlay.current == null, "so it does not start")
	_tidy([lobby])


func test_a_match_is_described_as_each_side_sees_it() -> void:
	var database := TeamDatabase.new()
	var offer := NetOffer.new()
	offer.teams.append(database.teams[2])
	offer.teams.append(database.teams[3])
	offer.half_seconds = 45.0
	offer.machines = PackedInt32Array([0, 1])
	offer.sides = PackedInt32Array([1, 0])
	var host := NetLobbyScreen.describe(offer, 0)
	var other := NetLobbyScreen.describe(offer, 1)
	check(host.size() == NetLobbyScreen.LINES.size()
			and _said(host, "Home team") == database.teams[2].name
			and _said(host, "Away team") == database.teams[3].name, "the teams are named")
	check(_said(host, "Home formation") == Formation.NAMES[database.teams[2].formation]
			and _said(host, "Away formation") == Formation.NAMES[database.teams[3].formation]
			and database.teams[2].formation != database.teams[3].formation,
			"each with the formation it plays in")
	check(_said(host, "You play") == "The away team"
			and _said(other, "You play") == "The home team",
			"each side reads which team is its own")
	check(_said(host, "Other side") == "Against you"
			and _said(other, "Other side") == "Against you"
			and _said(host, "Computer") == "Does not play",
			"and that the other one plays against it")
	check(_said(host, "Half length") == "0:45"
			and _said(host, "If it is level") == QuickMatchScreen.DECIDER_NAMES[0],
			"a length without a name is given in minutes and seconds")
	offer.sides = PackedInt32Array([0, 0])
	offer.levels = [2, 4]
	offer.half_seconds = QuickMatchScreen.HALF_SECONDS[0]
	offer.needs_winner = true
	other = NetLobbyScreen.describe(offer, 1)
	check(_said(other, "You play") == "The home team" and _said(other, "Other side") == "With you"
			and _said(other, "Computer") == QuickMatchScreen.LEVEL_NAMES[4]
			and _said(other, "Half length") == QuickMatchScreen.HALF_NAMES[0]
			and _said(other, "If it is level") == QuickMatchScreen.DECIDER_NAMES[1],
			"two who play together read how well the computer plays: %s" % [other])
	var own := NetLobbyScreen.own_addresses()
	var plain := own.size() <= NetLobbyScreen.MOST_ADDRESSES
	for address in own:
		plain = plain and address.is_valid_ip_address() and not address.begins_with("127.")
	check(plain, "the addresses a host is shown are those other machines can use")


func test_leaving_the_screen_of_the_match_is_heard_by_the_other_side() -> void:
	var lobbies := _lobbies()
	check(_pump(lobbies, _met(lobbies), 200), "the two meet")
	lobbies[1].back()
	check(lobbies[1].ending == "" and lobbies[1].session.state == NetSession.State.OVER,
			"the one who leaves needs no words for it")
	var told := func() -> bool:
		return lobbies[0].ending != ""
	var heard := _pump([lobbies[0]], told, 100)
	check(heard and lobbies[0].ending == NetSession.text(NetSession.End.LEFT),
			"the other one is told: %s" % lobbies[0].ending)
	check(not lobbies[0].started and NetPlay.current == null, "and no match starts")
	_tidy(lobbies)
	var ways := MemoryTransport.pair()
	var host := NetLobbyScreen.new()
	host.session = NetSession.new(ways[0], true, VERSION)
	host.ensure_built()
	var newer := NetSession.new(ways[1], false, "newer")
	for frame in 60:
		host.poll()
		newer.update()
	check(host.ending == NetSession.text(NetSession.End.VERSION)
			and host.ending.contains("another version"),
			"another version of the game is said to be one: %s" % host.ending)
	_tidy([host])


func test_what_lies_over_the_match_follows_the_session() -> void:
	var ways := MemoryTransport.pair()
	var session := NetSession.new(ways[0], true, VERSION)
	var layer := NetMatchLayer.new(session)
	layer._ready()
	layer.show_state()
	check(layer.banner_text() == "" and not layer.holds_match() and not layer.has_notice(),
			"a session that is not playing has nothing to say")
	session.state = NetSession.State.PLAYING
	session.waiting = NetMatchLayer.PATIENCE
	check(layer.banner_text() == "", "a short wait for the other side goes unsaid")
	session.waiting = NetMatchLayer.PATIENCE + 1
	layer.show_state()
	check(layer.banner.text == NetMatchLayer.WAITING and layer.banner.get_parent().visible,
			"a longer one is said")
	session.other_paused = true
	layer.show_state()
	check(layer.banner.text == NetMatchLayer.OTHER_PAUSED, "and so is a pause of the other side")
	session.other_paused = false
	session.waiting = 0
	layer.show_state()
	check(layer.banner.text == "" and not layer.banner.get_parent().visible,
			"the line goes when there is nothing to say any more")
	layer.pause()
	var menu: PauseMenu = null
	for child in layer.get_children():
		if child is PauseMenu:
			menu = child
	check(layer.holds_match() and menu != null and not menu.restart_allowed,
			"a pause holds the match and shows the menu, without a way to start again")
	layer.resume()
	check(layer.holds_match(), "the match is held until the button that left the menu is up")
	layer.pause()
	session.state = NetSession.State.OVER
	session.end = NetSession.End.DONE
	layer.show_state()
	check(not layer.has_notice(), "a match that ended as it should needs no words")
	session.end = NetSession.End.DISAGREE
	layer.show_state()
	var notice: NetNoticeScreen = null
	for child in layer.get_children():
		if child is NetNoticeScreen:
			notice = child
	check(layer.has_notice() and notice != null
			and notice.text == NetSession.text(NetSession.End.DISAGREE)
			and notice.text.contains("no longer agree"),
			"one that broke off says why, in plain words")
	check(not layer.holds_match() and layer.banner_text() == "", "and nothing else is left over")
	notice.ensure_built()
	check(notice.first_focus() == notice.button and _stranded(notice).is_empty()
			and _words(notice).contains("no longer agree"), "the one way on is the way back")
	layer.free()


func test_every_way_a_session_ends_has_its_words() -> void:
	var said := {}
	for end: NetSession.End in [NetSession.End.LEFT, NetSession.End.LOST, NetSession.End.NOBODY,
			NetSession.End.REFUSED, NetSession.End.VERSION, NetSession.End.NONSENSE,
			NetSession.End.DISAGREE, NetSession.End.FAILED]:
		var text := NetSession.text(end)
		check(text.length() > 20 and text.ends_with(".") and not said.has(text),
				"end %d has words of its own: %s" % [end, text])
		said[text] = true
	check(NetSession.text(NetSession.End.NOBODY).contains("Nobody")
			and NetSession.text(NetSession.End.REFUSED).contains("Refused")
			and NetSession.text(NetSession.End.VERSION).contains("another version")
			and NetSession.text(NetSession.End.DISAGREE).contains("no longer agree"),
			"nobody there, refused, another version and no longer agreeing are told apart")
	check(NetSession.text(NetSession.End.DONE) == "" and NetSession.text(NetSession.End.NONE) == "",
			"a match that ends as it should needs none")
