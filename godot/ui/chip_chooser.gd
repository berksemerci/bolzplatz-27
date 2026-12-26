# SPDX-License-Identifier: GPL-2.0-or-later
class_name ChipChooser
extends UiChooser
## A chooser whose values are shown as a few chips of colour instead of a
## word, such as the skin, the hair and the boots of a player.

const CHIP := Vector2(26.0, 18.0)
const GAP := 6.0

## For each value the colours of its chips.
var chips: Array[Array] = []:
	set(value):
		chips = value
		var names := PackedStringArray()
		names.resize(chips.size())
		labels = names
		queue_redraw()


func _init(colours: Array[Array] = [], chosen := 0, width := 250.0) -> void:
	super(PackedStringArray(), 0, width)
	chips = colours
	index = chosen


func _draw() -> void:
	super()
	if index >= chips.size():
		return
	var shown: Array = chips[index]
	var width := shown.size() * CHIP.x + (shown.size() - 1) * GAP
	var left := (size.x - width) * 0.5
	var top := (size.y - CHIP.y) * 0.5
	for i in shown.size():
		var x := left + i * (CHIP.x + GAP)
		var corners := PackedVector2Array([Vector2(x + 5.0, top), Vector2(x + CHIP.x, top),
				Vector2(x + CHIP.x, top + CHIP.y - 5.0), Vector2(x + CHIP.x - 5.0, top + CHIP.y),
				Vector2(x, top + CHIP.y), Vector2(x, top + 5.0)])
		var colour: Color = shown[i]
		draw_colored_polygon(corners, colour if not disabled else colour.darkened(0.35))
		corners.append(corners[0])
		draw_polyline(corners, Color(UiTheme.CHALK, 0.6) if colour.get_luminance() < 0.2
				else Color(UiTheme.TAR, 0.8), 1.5, true)
