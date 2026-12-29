# SPDX-License-Identifier: GPL-2.0-or-later
class_name TeamBoard
extends VBoxContainer
## A board of teams to pick from: a tile for each, four in a row, with a line
## of text above every group of rows that belongs together.

const COLUMNS := 4
## With more teams than this the tiles stand closer together.
const MANY := 16

## The tiles from the top left to the bottom right.
var tiles: Array[TeamTile] = []
## The lines of text above the groups.
var captions: Array[Label] = []


## A board of these teams. `groups` names the groups the rows fall into, each
## `group_size` teams large; without them the board is one group. With
## `one_only`, pressing a tile lets go of the one that was down.
func _init(teams: Array[TeamData] = [], groups: PackedStringArray = [], group_size := 8,
		one_only := false) -> void:
	var many := teams.size() > MANY
	add_theme_constant_override(&"separation", 4 if many else 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var group := ButtonGroup.new() if one_only else null
	var row: HBoxContainer = null
	for i in teams.size():
		if not groups.is_empty() and i % group_size == 0:
			@warning_ignore("integer_division")
			var caption := Ui.label(Ui.caps(groups[mini(i / group_size, groups.size() - 1)]),
					UiTheme.CAPTION)
			add_child(caption)
			captions.append(caption)
			row = null
		if row == null or row.get_child_count() == COLUMNS:
			row = Ui.row(5 if many else 6)
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
			add_child(row)
		var tile := TeamTile.new(teams[i])
		tile.button_group = group
		if many:
			tile.custom_minimum_size.y = TeamTile.LEAST
		row.add_child(tile)
		tiles.append(tile)
	_link()


## The tile of the team with this id, or null.
func tile_of(team_id: String) -> TeamTile:
	for tile in tiles:
		if tile.team.id == team_id:
			return tile
	return null


## The teams whose tiles are down, in the order of the board.
func picked() -> Array[TeamData]:
	var teams: Array[TeamData] = []
	for tile in tiles:
		if tile.button_pressed:
			teams.append(tile.team)
	return teams


## The tiles of the last row, from left to right.
func last_row() -> Array[TeamTile]:
	@warning_ignore("integer_division")
	var start := ((tiles.size() - 1) / COLUMNS) * COLUMNS if not tiles.is_empty() else 0
	return tiles.slice(start)


## The tiles of the first row.
func first_row() -> Array[TeamTile]:
	return tiles.slice(0, COLUMNS)


## The last tile of every row, from the top down.
func right_edge() -> Array[TeamTile]:
	var edge: Array[TeamTile] = []
	for i in tiles.size():
		if i % COLUMNS == COLUMNS - 1 or i == tiles.size() - 1:
			edge.append(tiles[i])
	return edge


## Makes the arrow keys walk over the board, and Tab through it tile by
## tile. At the edges the focus stays where it is, until a screen leads it
## on from there.
func _link() -> void:
	for i in tiles.size():
		var tile := tiles[i]
		var column := i % COLUMNS
		for step: Array in [[SIDE_LEFT, i - 1, column > 0],
				[SIDE_RIGHT, i + 1, column < COLUMNS - 1],
				[SIDE_TOP, i - COLUMNS, true], [SIDE_BOTTOM, i + COLUMNS, true]]:
			var target: int = step[1]
			var there: bool = step[2] and target >= 0 and target < tiles.size()
			tile.set_focus_neighbor(step[0], tile.get_path_to(tiles[target]) if there else ^".")
		tile.focus_previous = tile.get_path_to(tiles[maxi(i - 1, 0)])
		tile.focus_next = tile.get_path_to(tiles[mini(i + 1, tiles.size() - 1)])
