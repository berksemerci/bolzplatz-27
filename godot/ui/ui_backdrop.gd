# SPDX-License-Identifier: GPL-2.0-or-later
class_name UiBackdrop
extends Control
## What lies behind every screen: the court at night. Asphalt with its grain,
## the chalk of the centre circle and the halfway line, the fence along the
## top and the light of one floodlight. All of it is drawn here; there is no
## picture file.

const MESH := 34.0

## Draws only a dark veil, for a screen that lies over a running match.
var veil := false

static var _grain: ImageTexture
static var _light: GradientTexture2D


func _init(over_a_match := false) -> void:
	veil = over_a_match
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_STOP if veil else Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if veil:
		draw_rect(area, Color(UiTheme.TAR, 0.74))
		return
	draw_rect(area, UiTheme.ASPHALT)
	draw_texture_rect(_grain_texture(), area, true, Color(1.0, 1.0, 1.0, 0.5))
	_draw_fence()
	_draw_court()
	var reach := maxf(size.x, size.y) * 0.9
	draw_texture_rect(_light_texture(), Rect2(Vector2(size.x - reach * 0.62, -reach * 0.5),
			Vector2(reach, reach)), false, Color(1.0, 0.93, 0.74, 0.2))
	# The ground gets darker towards the bottom, where the buttons stand.
	var shade := PackedColorArray([Color(UiTheme.TAR, 0.0), Color(UiTheme.TAR, 0.0),
			Color(UiTheme.TAR, 0.7), Color(UiTheme.TAR, 0.7)])
	draw_polygon([Vector2(0.0, size.y * 0.45), Vector2(size.x, size.y * 0.45),
			Vector2(size.x, size.y), Vector2(0.0, size.y)], shade)


## The centre circle and the halfway line, seen from above and far too large
## to fit, drawn as with a lump of chalk.
func _draw_court() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var centre := Vector2(size.x * 0.74, size.y * 0.5)
	var radius := size.y * 0.31
	var colour := Color(UiTheme.CHALK, 0.1)
	_chalk([Vector2(centre.x, -10.0), Vector2(centre.x, size.y + 10.0)], colour, rng)
	var circle := PackedVector2Array()
	for i in 97:
		var angle := TAU * i / 96.0
		circle.append(centre + Vector2.from_angle(angle) * radius)
	_chalk(circle, colour, rng)
	draw_circle(centre, 9.0, colour)
	var edge := size.y * 0.915
	_chalk([Vector2(-10.0, edge), Vector2(size.x + 10.0, edge)], colour, rng)


## A line that is not quite even: two strokes that wander a little.
func _chalk(points: PackedVector2Array, colour: Color, rng: RandomNumberGenerator) -> void:
	for stroke in 2:
		var line := PackedVector2Array()
		for i in points.size():
			var next := points[mini(i + 1, points.size() - 1)]
			var previous := points[maxi(i - 1, 0)]
			var across := (next - previous).orthogonal().normalized()
			line.append(points[i] + across * rng.randf_range(-1.2, 1.2))
			if i < points.size() - 1 and points[i].distance_to(next) > 60.0:
				for step in range(1, 12):
					line.append(points[i].lerp(next, step / 12.0)
							+ across * rng.randf_range(-1.4, 1.4))
		draw_polyline(line, colour, 6.0 - stroke * 2.5, true)


## Chain-link along the top: two sets of wires that cross, and the rail they
## hang from.
func _draw_fence() -> void:
	var height := size.y * 0.3
	var wire := Color(UiTheme.FENCE, 0.3)
	var count := ceili((size.x + height) / MESH) + 1
	for i in count:
		var x := i * MESH
		draw_line(Vector2(x, 0.0), Vector2(x - height, height), wire, 1.5, true)
		draw_line(Vector2(x - height, 0.0), Vector2(x, height), wire, 1.5, true)
	var fade := PackedColorArray([Color(UiTheme.ASPHALT, 0.0), Color(UiTheme.ASPHALT, 0.0),
			UiTheme.ASPHALT, UiTheme.ASPHALT])
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x, height + 1.0),
			Vector2(0.0, height + 1.0)], fade)
	draw_rect(Rect2(0.0, 0.0, size.x, 5.0), Color(UiTheme.FENCE, 0.55))


static func _grain_texture() -> ImageTexture:
	if _grain == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2027
		var image := Image.create(192, 192, false, Image.FORMAT_RGBA8)
		for y in 192:
			for x in 192:
				var speck := rng.randf()
				var shade := 1.0 if speck > 0.5 else 0.0
				image.set_pixel(x, y, Color(shade, shade, shade, absf(speck - 0.5) * 0.14))
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func _light_texture() -> GradientTexture2D:
	if _light == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		_light = GradientTexture2D.new()
		_light.gradient = gradient
		_light.fill = GradientTexture2D.FILL_RADIAL
		_light.fill_from = Vector2(0.5, 0.5)
		_light.fill_to = Vector2(1.0, 0.5)
		_light.width = 256
		_light.height = 256
	return _light
