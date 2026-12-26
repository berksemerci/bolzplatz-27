# SPDX-License-Identifier: GPL-2.0-or-later
class_name FlatsScenery
extends GroundScenery
## A neighbourhood of blocks of flats: the island paved, with lawns, trees,
## benches and a kiosk, streets with lamps and parked cars on all four sides,
## and rows of houses with shops behind them.

## Where trees, cars and benches stand beyond the usual ones, at a ground
## that has more of them than usual.
const MORE_TREES_X: Array[float] = [-16.5, 16.5, -9.2, 9.2, 0.0, 24.5, -24.5]
const MORE_CARS_X: Array[float] = [-30.0, 18.5, -2.0, -22.0, 33.0, 10.5, -8.0, 27.0]
const MORE_BENCHES_X: Array[float] = [-15.0, 0.0, 25.6]

var _lawns: Array[Vector4] = []


func build(view: StadiumView) -> void:
	_plan_lawns(view)
	_build_blocks(view)
	_build_street_lamps(view)
	_build_benches(view)
	view.kiosk(Vector3(-view.east + 3.2, 0.0, view.far + 2.8))
	_build_bicycles(view)
	_build_cars(view)
	_build_greenery(view)
	Landmarks.build(view, Vector3(14.0, 0.0, view.far - StadiumView.STREET_WIDTH
			- StadiumView.PAVEMENT_WIDTH - 24.0))


func _plan_lawns(view: StadiumView) -> void:
	var strip := view.far + 2.7
	for span: Vector2 in [Vector2(-24.5, -17.5), Vector2(-15.0, -3.5), Vector2(3.5, 15.0),
			Vector2(17.5, view.east - 0.8)]:
		_lawns.append(Vector4((span.x + span.y) * 0.5, strip, (span.y - span.x) * 0.5, 2.0))
	for side: float in [-1.0, 1.0]:
		_lawns.append(Vector4(side * (view.cage.x + view.east + 1.8) * 0.5, 0.0,
				(view.east - view.cage.x - 3.4) * 0.5, view.cage.y - 1.0))
		_lawns.append(Vector4(side * (view.east + 1.2) * 0.5, view.near - 2.2,
				(view.east - 2.8) * 0.5, 1.4))
	for lawn in _lawns:
		view.add_lawn(Vector2(lawn.x, lawn.y), Vector2(lawn.z, lawn.w))


func _build_blocks(view: StadiumView) -> void:
	var back := StadiumView.STREET_WIDTH + StadiumView.PAVEMENT_WIDTH
	var far_front := view.far - back
	var near_front := view.near + back
	var side_front := view.east + back
	var inner := view.east - StadiumView.PAVEMENT_WIDTH
	# Far side, facing the pitch, with a street running away at either end.
	view.row(Vector3(-inner, 0.0, far_front), 0.0, inner * 2.0, 4, 6, true)
	view.row(Vector3(side_front, 0.0, far_front), 0.0, 56.0, 4, 6, true)
	view.row(Vector3(-side_front - 56.0, 0.0, far_front), 0.0, 56.0, 4, 6, true)
	# Both ends, facing the pitch.
	var gap := StadiumView.PAVEMENT_WIDTH * 2.0 + StadiumView.STREET_WIDTH
	var length := (near_front - gap) - (far_front + gap)
	var far_end := far_front + gap
	view.row(Vector3(side_front, 0.0, far_end), -PI * 0.5, length, 3, 5, true)
	view.row(Vector3(-side_front, 0.0, far_end + length), PI * 0.5, length, 3, 5, true)
	# Behind the camera.
	view.row(Vector3(side_front + 56.0, 0.0, near_front), PI, (side_front + 56.0) * 2.0,
			4, 6, false)
	# A second row far away closes the views down the streets.
	view.row(Vector3(-130.0, 0.0, far_front - 34.0), 0.0, 260.0, 5, 8, false)
	view.row(Vector3(side_front + 34.0, 0.0, -70.0), -PI * 0.5, 130.0, 5, 8, false)
	view.row(Vector3(-side_front - 34.0, 0.0, 60.0), PI * 0.5, 130.0, 5, 8, false)


func _build_street_lamps(view: StadiumView) -> void:
	var kerb := StadiumView.STREET_WIDTH + 0.7
	for x: float in [-60.0, -44.0, -28.0, -12.0, 4.0, 20.0, 36.0, 52.0]:
		view.street_lamp(Vector3(x, 0.0, view.far - kerb), Vector3(0.0, 0.0, 1.0))
	for side: float in [-1.0, 1.0]:
		for z: float in [-12.0, 6.0]:
			view.street_lamp(Vector3(side * (view.east + kerb), 0.0, z),
					Vector3(-side, 0.0, 0.0))
	# Low lamps with a globe along the path behind the far fence.
	for x: float in [-16.25, 0.0, 16.25]:
		view.globe_lamp(Vector3(x, 0.0, view.far + 2.7))


func _build_benches(view: StadiumView) -> void:
	var z := -view.cage.y - 2.1
	var usual: Array[float] = [-20.0, -9.5, 9.5, 20.0]
	for i in usual.size():
		if _stands(view.place.benches, i):
			view.bench(Vector3(usual[i], 0.0, z))
	for i in MORE_BENCHES_X.size():
		if _extra(view.place.benches, i):
			view.bench(Vector3(MORE_BENCHES_X[i], 0.0, z))


## A rack with bicycles behind the far fence.
func _build_bicycles(view: StadiumView) -> void:
	var z := -view.cage.y - 2.2
	var paints: Array[Color] = [Color(0.85, 0.68, 0.25), Color(0.3, 0.52, 0.52),
		Color(0.55, 0.58, 0.62)]
	for i in 4:
		if not _stands(view.place.benches, i + 2):
			continue
		var x := 13.2 + i * 0.75
		view.bicycle_stand(Vector3(x, 0.0, z))
		if i == 2 and not _extra(view.place.benches, 1):
			continue
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, PI * 0.5 + view.rng.randf_range(-0.1, 0.1))
				* Basis(Vector3.RIGHT, view.rng.randf_range(-0.08, 0.08)), Vector3(x, 0.0, z))
		view.bicycle(paints[i % paints.size()])
		view.prop_builder.transform = Transform3D.IDENTITY


func _build_cars(view: StadiumView) -> void:
	var paint := StadiumView.CAR_PAINT
	var near_kerb := view.far - 1.15
	var far_kerb := view.far - StadiumView.STREET_WIDTH + 1.15
	var spots: Array[Vector3] = [
		Vector3(-23.0, 0.0, near_kerb), Vector3(-8.5, 0.0, near_kerb),
		Vector3(11.0, 0.0, near_kerb), Vector3(26.5, 0.0, near_kerb),
		Vector3(-15.0, 0.0, far_kerb), Vector3(3.0, 0.0, far_kerb), Vector3(19.5, 0.0, far_kerb)]
	for i in spots.size():
		if not _stands(view.place.cars, i):
			continue
		var turn := 0.0 if spots[i].z == near_kerb else PI
		view.prop_builder.transform = Transform3D(
				Basis(Vector3.UP, turn + view.rng.randf_range(-0.03, 0.03)), spots[i])
		view.car(paint[(i * 5 + 1) % paint.size()])
	for side: float in [-1.0, 1.0]:
		if not _stands(view.place.cars, 8 + int(side)):
			continue
		view.prop_builder.transform = Transform3D(Basis(Vector3.UP, PI * 0.5),
				Vector3(side * (view.east + 1.15), 0.0, side * 5.0 - 3.0))
		view.car(paint[int(side) + 3])
	for i in MORE_CARS_X.size():
		if not _extra(view.place.cars, i):
			continue
		var kerb := near_kerb if i % 2 == 0 else far_kerb
		view.prop_builder.transform = Transform3D(Basis(Vector3.UP, (0.0 if i % 2 == 0 else PI)
				+ view.rng.randf_range(-0.03, 0.03)), Vector3(MORE_CARS_X[i], 0.0, kerb))
		view.car(paint[(i * 3 + 2) % paint.size()])
	view.prop_builder.transform = Transform3D.IDENTITY


func _build_greenery(view: StadiumView) -> void:
	var rng := view.rng
	var amount := view.place.trees
	var strip := view.far + 2.7
	var index := 0
	for x: float in [-21.0, -12.5, -6.0, 6.0, 12.5, 21.0, 27.5]:
		if _stands(amount, index):
			view.tree(Vector3(x + rng.randf_range(-0.4, 0.4), 0.0,
					strip + rng.randf_range(-0.3, 0.5)), rng.randf_range(4.4, 5.8))
		index += 1
	for side: float in [-1.0, 1.0]:
		for z: float in [-8.5, -0.5, 7.5]:
			if _stands(amount, index):
				view.tree(Vector3(side * (view.east - 3.1), 0.0, z + rng.randf_range(-0.6, 0.6)),
						rng.randf_range(4.2, 5.4))
			index += 1
	# Along the streets, beyond them.
	var beyond := StadiumView.STREET_WIDTH + 0.9
	for x: float in [-52.0, -36.0, -20.0, -4.0, 12.0, 28.0, 44.0]:
		if _stands(amount, index):
			view.tree(Vector3(x, 0.0, view.far - beyond), rng.randf_range(4.6, 5.6))
		index += 1
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.0, 13.0]:
			if _stands(amount, index):
				view.tree(Vector3(side * (view.east + beyond), 0.0, z),
						rng.randf_range(4.6, 5.6))
			index += 1
	for i in MORE_TREES_X.size():
		if _extra(amount, i):
			view.tree(Vector3(MORE_TREES_X[i] + rng.randf_range(-0.3, 0.3), 0.0,
					strip + rng.randf_range(-0.2, 0.6)), rng.randf_range(4.2, 5.6))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			if _extra(amount, MORE_TREES_X.size() + i + int(side) + 1):
				view.tree(Vector3(side * (view.east - 5.6), 0.0, -4.5 + i * 8.0),
						rng.randf_range(4.0, 5.0))

	for i in 4:
		var lawn := _lawns[i]
		view.hedge(Vector3(lawn.x - lawn.z + 0.2, 0.0, lawn.y - 1.9),
				Vector3(lawn.x + lawn.z - 0.2, 1.05, lawn.y - 1.2))
	for side: float in [-1.0, 1.0]:
		view.hedge(Vector3(side * (view.east - 1.0), 0.0, -view.cage.y + 1.5),
				Vector3(side * (view.east - 1.7), 1.0, view.cage.y - 1.5))
		view.hedge(Vector3(side * 2.5, 0.0, view.near - 1.6),
				Vector3(side * (view.east - 1.6), 0.7, view.near - 1.0))


## True if the usual thing number `index` stands at a ground with this
## amount of them: all do from 0.5 on, fewer and fewer below.
func _stands(amount: float, index: int) -> bool:
	return fposmod(index * 0.618034 + 0.31, 1.0) < amount * 2.0


## True if the thing number `index` beyond the usual ones stands at a ground
## with this amount of them: none does up to 0.5, all do at 1.
func _extra(amount: float, index: int) -> bool:
	return fposmod(index * 0.618034 + 0.31, 1.0) < amount * 2.0 - 1.0
