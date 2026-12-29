# SPDX-License-Identifier: GPL-2.0-or-later
class_name LotModels
extends BakedPlace
## The empty lot as it was made in Blender (blender/lot/): the ground with its
## weeds, back gardens, the backs of houses, garages, and what children have
## left lying about. The junk inside the ring that a ground is built up in is
## the child "Clutter"; hide it with `clear_away`.

const FOLDER := "res://art/models/lot/"
const GROUND_SHADER := "res://match/shaders/lot_ground.gdshader"
const TUFTS_SHADER := "res://match/shaders/tufts.gdshader"
## The kinds of tufts in places.json, as in blender/lot/growth.py.
const TUFTS: PackedStringArray = ["Grass", "Tall", "Weed", "Dandelion", "Daisy"]

const OLD_TREE := Transform3D(Basis.IDENTITY, Vector3(-1.4, 0.0, -28.9))
## The van that is always there, in the lane beside the garages.
const VAN := Vector3(-32.5, -28.6, 81.0)
## Where a tree can stand: x, z.
const TREES: Array[Vector2] = [
	Vector2(-24.6, -37.2), Vector2(17.4, -37.4), Vector2(-46.5, -36.6), Vector2(47.7, -6.0),
	Vector2(-12.4, -37.0), Vector2(-56.4, 6.0), Vector2(47.7, -34.0), Vector2(8.0, -37.6),
	Vector2(-56.8, -14.0), Vector2(47.7, 12.0), Vector2(-18.4, -36.8), Vector2(47.7, -62.0)]
## Trees behind the houses, whatever the ground wants: x, z, height.
const FAR_TREES: Array[Vector3] = [
	Vector3(-34.0, -51.0, 9.0), Vector3(-3.8, -47.0, 9.4), Vector3(2.6, -55.0, 10.5),
	Vector3(-14.0, -55.0, 10.0), Vector3(11.0, -56.0, 9.5), Vector3(-26.0, -57.0, 10.5),
	Vector3(24.0, -52.0, 9.0), Vector3(-44.0, -48.0, 9.5), Vector3(-57.0, -44.0, 10.0),
	Vector3(30.0, -80.0, 11.0), Vector3(54.0, -120.0, 12.0), Vector3(33.0, -125.0, 12.0),
	Vector3(-70.0, -70.0, 11.0), Vector3(10.0, -92.0, 12.0), Vector3(-20.0, -95.0, 12.0),
	Vector3(62.0, -40.0, 10.0), Vector3(64.0, 5.0, 10.0), Vector3(-72.0, 4.0, 10.0),
	Vector3(-90.0, -110.0, 13.0), Vector3(-58.0, -112.0, 12.0), Vector3(-8.0, -112.0, 13.0),
	Vector3(24.0, -110.0, 12.0), Vector3(80.0, -100.0, 13.0), Vector3(74.0, -60.0, 11.0),
	Vector3(-80.0, -30.0, 11.0), Vector3(-78.0, 30.0, 11.0),
	Vector3(-30.0, 48.0, 10.0), Vector3(14.0, 49.0, 10.0), Vector3(38.0, 47.0, 9.5)]
## Where cars are parked: x, z, turn in degrees.
const CARS: Array[Vector3] = [
	Vector3(-12.0, 30.4, 0.0), Vector3(40.1, -14.0, 90.0), Vector3(-45.2, -23.4, -96.0),
	Vector3(44.9, -26.0, -90.0), Vector3(9.4, 30.4, 180.0), Vector3(44.9, 3.0, -90.0),
	Vector3(40.1, -47.0, 90.0), Vector3(-27.0, 30.4, 0.0), Vector3(40.1, 9.0, 90.0),
	Vector3(24.0, 30.4, 0.0), Vector3(44.9, -70.0, -90.0)]
const BENCHES: Array[Vector3] = [
	Vector3(-18.6, -24.75, 0.0), Vector3(15.6, -24.75, 0.0), Vector3(30.2, -28.6, 0.0),
	Vector3(-28.6, -24.75, 0.0)]
## What the colours of the houses are drawn towards, so that they stay behind
## the players.
const AIR := Color(0.74, 0.53, 0.32)
const LANDMARK := Vector3(-27.0, 0.0, -92.0)

## What places.json says: where tufts stand, and where the ground has its
## light on the light map.
var _sites := {}
var _tufts: ShaderMaterial
## What trunks, cars and benches are drawn with.
var _strewn: ShaderMaterial


## Hides the junk that lies where a ground is built up, or shows it again. Its
## shadows are part of the baked light, so the light maps change with it.
func clear_away(gone := true) -> void:
	(get_node("Clutter") as Node3D).visible = not gone
	light_set = "cleared" if gone else "light"
	_show_light()


## Lets nothing grow where these floors have been laid: x and z.
func lay_floors(floors: Array[Rect2]) -> void:
	var places := PackedVector4Array()
	for i in 2:
		var there := floors[i] if i < floors.size() else Rect2()
		places.append(Vector4(there.position.x, there.position.y, there.end.x, there.end.y))
	_tufts.set_shader_parameter("floors", places)


## As StadiumView.set_lights. Nothing around the pitch keeps its light in at
## night, so it runs out over the ground.
func set_lights(lamps: float, flood: float) -> void:
	super(lamps, flood)
	var masts := flood > 0.8
	for material in _baked:
		material.set_shader_parameter("pool", 0.0 if flood <= 0.0 else (1.7 if masts else 1.45))
		material.set_shader_parameter("pool_light", Color(0.92, 0.96, 1.0) if masts
				else Color(1.0, 0.9, 0.74))
	# Their light is that of open ground by day. Few of them stand near a lamp.
	if _strewn != null and lamps > 0.8:
		_strewn.set_shader_parameter("night_strength", 0.35)


func _build() -> void:
	folder = FOLDER
	flat = ["Ground"]
	flat.append_array(TUFTS)
	var fronts := _view.plaster()
	var first := _view.rng.randi_range(0, fronts.size() - 1)
	var second := (first + _view.rng.randi_range(1, fronts.size() - 1)) % fronts.size()
	_paints = PackedColorArray([_view.place.accent, (fronts[first] as Color).lerp(AIR, 0.48),
			(fronts[second] as Color).lerp(AIR, 0.48),
			Color.WHITE, Color.WHITE, Color.WHITE])
	var ground := _material(GROUND_SHADER, "soil", FOLDER)
	ground.set_shader_parameter("ground_map", load(FOLDER + "ground_map.webp"))
	var things := _material(BAKED_SHADER, "things")
	var walls := _material(BAKED_SHADER, "ground")
	for part: Array in _meshes(FOLDER + "lot.glb"):
		var material := things
		if part[0] == "Ground":
			material = ground
		elif String(part[0]).ends_with("Walls"):
			material = walls
		_show(part[0], part[1], material)
	for file: String in [SHARED + "extras.glb", FOLDER + "extras.glb"]:
		for part: Array in _meshes(file):
			_extras[part[0]] = part[1]
	_sites = (load(FOLDER + "places.json") as JSON).data
	_place_extras()
	_sow()


## What a ground can have more or less of, and the copies of houses.
func _place_extras() -> void:
	var copies := _material(COPIES_SHADER, "things")
	var place := _view.place
	var firs := place.tree_kind == GroundData.Trees.FIRS
	_strewn = copies
	var crown: Color = _view.foliage()[-1]
	_grow("OldTree", [OLD_TREE], copies, "", crown.lightened(0.1))
	_grow("Fir" if firs else "Tree", _some_trees(_view.some(place.trees, TREES)), copies)
	_grow("Fir" if firs else "FarTree", _tall_trees(FAR_TREES, 7.4 if firs else 8.0), copies, "Far")
	_copies("Van", [_upright(VAN.x, VAN.y, deg_to_rad(VAN.z))], _material(COPIES_SHADER, "things"),
			[Color(0.8, 0.78, 0.7)], "Parked")
	_park(_view.some(place.cars, CARS), copies, 0.045, _view.cage.x + 5.0)
	_put_benches(_view.some(place.benches, BENCHES), copies)
	Landmarks.build(_view, LANDMARK, 18.0)


## Tufts of grass, weeds and flowers where the ground has them: x and z in
## centimetres, a turn in degrees, a size in percent, and a tone.
func _sow() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(TUFTS_SHADER)
	_tufts = material
	var light: Array = _sites["light"]
	material.set_shader_parameter("light_u", Vector3(light[0], light[1], light[2]))
	material.set_shader_parameter("light_v", Vector3(light[3], light[4], light[5]))
	_materials.append(material)
	_baked.append(material)
	for kind in TUFTS:
		var places: Array[Transform3D] = []
		var tones: Array[Color] = []
		for tuft: Array in _sites[kind]:
			places.append(_upright(tuft[0] * 0.01, tuft[1] * 0.01, deg_to_rad(tuft[2]),
					tuft[3] * 0.01))
			var tone: float = tuft[4] * 0.01
			tones.append(Color(0.84 + 0.16 * tone, 0.92 + 0.08 * tone, 0.8 + 0.1 * tone))
		_copies(kind, places, material, tones)
		(get_node(kind) as MultiMeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
