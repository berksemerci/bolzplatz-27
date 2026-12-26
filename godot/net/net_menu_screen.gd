# SPDX-License-Identifier: GPL-2.0-or-later
class_name NetMenuScreen
extends UiScreen
## Where a match of two machines begins: one of them hosts it on a port, the
## other one joins it at the host's address and that port. From here the two
## go on to the screen where they agree on the match (NetLobbyScreen).
##
## Nothing is sent to anybody but the other machine, and nothing but the
## match: there is no server, no account and no name.

const SCENE := "res://net/net_menu.tscn"
const ABOUT := "A network match takes two machines that can reach each other: both in " \
		+ "the same network, or the host with its port forwarded to it by the router. " \
		+ "One machine hosts the match, the other one joins it at the address of the " \
		+ "host. One person plays at each machine. The game talks to that one machine " \
		+ "only, and the Web build cannot do it at all."
const NO_NETWORK := "This build of the game cannot open a connection, so it cannot " \
		+ "play a network match."
const BAD_PORT := "A port is a number from 1024 to 65535."
const NO_ADDRESS := "Type the address of the host first, for example 192.168.1.20."
const BAD_ADDRESS := "That does not look like an address. It is a number such as " \
		+ "192.168.1.20, or the name of a machine."
const LOWEST_PORT := 1024
const HIGHEST_PORT := 65535
## The longest name of a machine there is, and the longest part of one
## between two dots.
const LONGEST_ADDRESS := 253
const LONGEST_PART := 63

## The address a host opens its port at: "*" for every address this machine
## has.
var bind_address := "*"
## False where the game cannot reach another machine.
var network := EnetTransport.available()
var port: LineEdit
var address: LineEdit
var host_button: Button
var join_button: Button
## What went wrong the last time, in words; empty if nothing did.
var message: Label

var _leave: Button


func _init() -> void:
	super()
	heading = "Network match"


func build() -> void:
	var above := Ui.spring()
	above.size_flags_stretch_ratio = 0.3
	body.add_child(above)
	var form := Ui.column(8)
	form.custom_minimum_size.x = 560.0
	form.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(form)
	var below := Ui.spring()
	below.size_flags_stretch_ratio = 0.7
	body.add_child(below)
	var about := Ui.paragraph(ABOUT if network else NO_NETWORK, UiTheme.DIM)
	about.custom_minimum_size.x = 560.0
	form.add_child(about)
	port = _field(str(Ui.settings.value("network", "port")), "27270", 5)
	address = _field(str(Ui.settings.value("network", "address")).left(LONGEST_ADDRESS),
			"192.168.1.20", LONGEST_ADDRESS)
	var rows: Array[UiRow] = [
		UiRow.new("Port", port), UiRow.new("Address of the host, to join", address)]
	for row in rows:
		form.add_child(row)
	message = Ui.paragraph("", UiTheme.STRONG)
	message.modulate = UiTheme.BRICK.lightened(0.25)
	message.custom_minimum_size = Vector2(560.0, 56.0)
	form.add_child(message)

	_leave = add_footer_button("Back", back)
	host_button = add_footer_button("Host a match", host, UiTheme.PRIMARY, true)
	join_button = add_footer_button("Join a match", join, UiTheme.PRIMARY, true)
	hint.text = "Enter in a field: type   ·   Escape or B: back"
	port.text_submitted.connect(_leave_field.bind(host_button).unbind(1))
	address.text_submitted.connect(_leave_field.bind(join_button).unbind(1))
	for row in rows:
		(row.control as LineEdit).editable = network
		row.set_enabled(network)
	Ui.set_enabled(host_button, network)
	Ui.set_enabled(join_button, network)
	var fields: Array[Control] = [port, address]
	var column: Array[Control] = [port, address, host_button]
	Ui.link_column(column)
	var buttons: Array[Control] = [_leave, host_button, join_button]
	Ui.link_row(buttons)
	for button in buttons:
		Ui.link(button, SIDE_TOP, address)
		Ui.link(button, SIDE_BOTTOM, port)
	_leave.focus_next = _leave.get_path_to(host_button)
	_leave.focus_previous = _leave.get_path_to(address)
	host_button.focus_next = host_button.get_path_to(join_button)
	host_button.focus_previous = host_button.get_path_to(_leave)
	join_button.focus_next = join_button.get_path_to(port)
	join_button.focus_previous = join_button.get_path_to(host_button)
	port.focus_previous = port.get_path_to(join_button)
	address.focus_next = address.get_path_to(_leave)
	Ui.close_sides(fields)
	Ui.close_sides(buttons)


func first_focus() -> Control:
	return host_button if network else _leave


func back() -> void:
	Ui.play(&"back")
	Ui.go(Ui.START)


## Opens the port and waits for the other machine on the next screen.
func host() -> void:
	var number := port_number()
	if not network or number < 0:
		message.text = BAD_PORT if network else NO_NETWORK
		return
	Ui.settings.set_value("network", "port", number)
	var way := EnetTransport.host(number, bind_address)
	if way.state() == NetTransport.State.CLOSED:
		message.text = NetSession.text(NetSession.End.FAILED)
		return
	_agree(NetSession.new(way, true), "", number)


## Sets out for the host at the address and port in the fields.
func join() -> void:
	var number := port_number()
	var where := address.text.strip_edges()
	var wrong := ""
	if not network:
		wrong = NO_NETWORK
	elif number < 0:
		wrong = BAD_PORT
	elif where == "":
		wrong = NO_ADDRESS
	elif not is_address(where):
		wrong = BAD_ADDRESS
	if wrong != "":
		message.text = wrong
		return
	Ui.settings.set_value("network", "port", number)
	Ui.settings.set_value("network", "address", where)
	var way := EnetTransport.join(where, number)
	if way.state() == NetTransport.State.CLOSED:
		message.text = NetSession.text(NetSession.End.FAILED)
		return
	_agree(NetSession.new(way, false), where, number)


## The port in its field, or -1 if what stands there is not one.
func port_number() -> int:
	var text := port.text.strip_edges()
	if not text.is_valid_int() or text.length() > 5:
		return -1
	var number := text.to_int()
	return number if number >= LOWEST_PORT and number <= HIGHEST_PORT else -1


## True for a text that can be the address of a machine: its number, with
## dots or with colons, or its name.
static func is_address(text: String) -> bool:
	if text == "" or text.length() > LONGEST_ADDRESS:
		return false
	if text.is_valid_ip_address():
		return true
	for letter in text:
		var code := letter.unicode_at(0)
		var plain := (code >= 0x30 and code <= 0x39) or (code >= 0x41 and code <= 0x5A) \
				or (code >= 0x61 and code <= 0x7A)
		if not plain and letter != "." and letter != "-":
			return false
	for part in text.split("."):
		if part == "" or part.length() > LONGEST_PART or part.begins_with("-"):
			return false
	return true


func _agree(session: NetSession, where: String, number: int) -> void:
	message.text = ""
	var lobby := NetLobbyScreen.new()
	lobby.session = session
	lobby.address = where
	lobby.port = number
	lobby.closed.connect(_on_lobby_closed.bind(lobby))
	open(lobby)


## Says what the screen of the match was left with.
func _on_lobby_closed(lobby: NetLobbyScreen) -> void:
	message.text = lobby.ending


func _field(text: String, example: String, longest: int) -> LineEdit:
	var field := LineEdit.new()
	field.text = text
	field.placeholder_text = example
	field.max_length = longest
	field.custom_minimum_size.x = 250.0
	field.select_all_on_focus = true
	field.caret_blink = true
	field.context_menu_enabled = false
	return field


## Enter in a field is done with it: on to the button it belongs to.
func _leave_field(button: Button) -> void:
	if button.is_inside_tree() and button.focus_mode == Control.FOCUS_ALL:
		button.grab_focus()
