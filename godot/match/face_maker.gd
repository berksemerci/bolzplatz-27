# SPDX-License-Identifier: GPL-2.0-or-later
class_name FaceMaker
extends RefCounted
## Builds the heads of the players: one head from the files, bent for each of
## them by the traits of his PlayerFace, and the hair along with it.
##
## A head takes some hundredths of a second. `prepare` has several made in the
## background while the game goes on; whoever asks for one gets it at once if
## it is ready, and waits for the rest of the work if it is not.

## Heads that are kept for the next time somebody asks. Those in use live on
## without that.
const KEPT := 80
## Strengths below this change nothing one could see.
const LEAST := 0.01


## One mesh of the files with its shapes: for each of them the points it moves,
## and how far it moves them and turns their normals.
class Source:
	extends RefCounted
	var arrays: Array
	var lods := {}
	var material_count := 0
	var points: Dictionary[String, PackedInt32Array] = {}
	var moves: Dictionary[String, PackedVector3Array] = {}
	var turns: Dictionary[String, PackedVector3Array] = {}


static var _lock := Mutex.new()
static var _sources: Dictionary[String, Source] = {}
## What was made: "head" or "hair_STYLE", look and age, in the order made.
static var _made: Dictionary[Array, Mesh] = {}
## Work that has been handed out: the same key to the number of the task.
static var _tasks: Dictionary[Array, int] = {}


## The head of a player with its neck.
static func head(face: PlayerFace) -> Mesh:
	return _find("head", face)


## His hair, or nothing if he has none.
static func hair(face: PlayerFace) -> Mesh:
	var file := PlayerMesh.hair_file(PlayerLook.hair_style(face.look))
	return null if file == "" else _find(file, face)


## Has the heads of several players made in the background.
static func prepare(faces: Array[PlayerFace]) -> void:
	_tidy()
	for face in faces:
		for file: String in ["head", PlayerMesh.hair_file(PlayerLook.hair_style(face.look))]:
			if file == "":
				continue
			var key := [file, face.look, face.age]
			# What is on file is loaded here: that is not for other threads.
			var source := _source(file)
			_lock.lock()
			var known := _made.has(key) or _tasks.has(key)
			_lock.unlock()
			if not known:
				var work := func() -> void: _keep(key, mold(source, face.shape))
				_lock.lock()
				_tasks[key] = WorkerThreadPool.add_task(work, false, "face of a player")
				_lock.unlock()


## Lets go of finished work that nobody came to fetch.
static func _tidy() -> void:
	_lock.lock()
	var finished: Array[int] = []
	for key: Array in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[key]):
			finished.append(_tasks[key])
			_tasks.erase(key)
	_lock.unlock()
	for task in finished:
		WorkerThreadPool.wait_for_task_completion(task)


static func _find(file: String, face: PlayerFace) -> Mesh:
	var key := [file, face.look, face.age]
	_lock.lock()
	var task: int = _tasks.get(key, -1)
	_tasks.erase(key)
	_lock.unlock()
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
	_lock.lock()
	var found: Mesh = _made.get(key)
	_lock.unlock()
	if found == null:
		found = mold(_source(file), face.shape)
		_keep(key, found)
	return found


static func _keep(key: Array, mesh: Mesh) -> void:
	_lock.lock()
	_made[key] = mesh
	if _made.size() > KEPT:
		_made.erase(_made.keys()[0])
	_lock.unlock()


## The mesh with its traits at these strengths.
static func mold(source: Source, shape: Dictionary[String, float]) -> ArrayMesh:
	var arrays := source.arrays.duplicate()
	var vertices: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	for trait_name in shape:
		var strength := shape[trait_name]
		if absf(strength) < LEAST or not source.points.has(trait_name):
			continue
		var points := source.points[trait_name]
		var moves := source.moves[trait_name]
		var turns := source.turns[trait_name]
		for i in points.size():
			var at := points[i]
			vertices[at] += moves[i] * strength
			normals[at] += turns[i] * strength
	for i in normals.size():
		normals[i] = normals[i].normalized()
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], source.lods)
	return made


static func _source(file: String) -> Source:
	if not _sources.has(file):
		_sources[file] = _read(PlayerMesh.file_mesh(file) as ArrayMesh)
	return _sources[file]


static func _read(mesh: ArrayMesh) -> Source:
	var source := Source.new()
	source.arrays = mesh.surface_get_arrays(0)
	var base: PackedVector3Array = source.arrays[Mesh.ARRAY_VERTEX]
	var upright: PackedVector3Array = source.arrays[Mesh.ARRAY_NORMAL]
	var shapes := mesh.surface_get_blend_shape_arrays(0)
	for shape in shapes.size():
		var moved: PackedVector3Array = shapes[shape][Mesh.ARRAY_VERTEX]
		var turned: PackedVector3Array = shapes[shape][Mesh.ARRAY_NORMAL]
		var points := PackedInt32Array()
		var moves := PackedVector3Array()
		var turns := PackedVector3Array()
		for i in base.size():
			var move := moved[i] - base[i]
			var turn := turned[i] - upright[i]
			if move.length_squared() > 1e-10 or turn.length_squared() > 1e-4:
				points.append(i)
				moves.append(move)
				turns.append(turn)
		var key := str(mesh.get_blend_shape_name(shape))
		source.points[key] = points
		source.moves[key] = moves
		source.turns[key] = turns
	source.lods = _lods(source.arrays)
	return source


## Fewer triangles for heads that are far away: the same choice of corners
## suits every face.
static func _lods(arrays: Array) -> Dictionary:
	var plain := ImporterMesh.new()
	plain.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	plain.generate_lods(60.0, 25.0, [])
	var found := {}
	for i in plain.get_surface_lod_count(0):
		found[plain.get_surface_lod_size(0, i)] = plain.get_surface_lod_indices(0, i)
	return found
