# SPDX-License-Identifier: GPL-2.0-or-later
class_name PlayerMesh
extends RefCounted
## The figures the players are drawn with, and the bones they hang on.
##
## The meshes and textures in res://art/models/players are made by the scripts
## in blender/players. They are shared by everybody on the pitch; what makes a
## player his own is his face (see FaceMaker), his hair and the colours the
## shaders give him.
##
## The figure stands at the origin, is 1.8 m tall and looks along negative z;
## its right hand is on positive x. Every bone rests without a rotation, so a
## bone's pose is simply where its joint is and how its part is turned.

## The bones a pose is made of.
enum Bone {
	HIPS, CHEST, HEAD, ARM_L, FOREARM_L, ARM_R, FOREARM_R,
	THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R, COUNT }

## More bones that follow them. Most sit in a joint and turn half as far as
## the part beyond it, which keeps the joint round when it bends. Twist and
## wrist turn the forearm along with the hand, as the two bones in it do.
enum Helper {
	WAIST = Bone.COUNT, NECK, SHOULDER_L, SHOULDER_R, ELBOW_L, ELBOW_R, HAND_L, HAND_R,
	GROIN_L, GROIN_R, KNEE_L, KNEE_R, TOES_L, TOES_R,
	TWIST_L, TWIST_R, WRIST_L, WRIST_R, END }

enum Hair { SHORT, CROPPED, CURLS, BUN, LONG, PARTED, AFRO, BALD, COUNT }

## Joints of the standing figure. Left joints are mirrored in x. The scripts
## in blender/players/anatomy.py know the same joints.
const HIPS_AT := Vector3(0.0, 0.96, 0.0)
const CHEST_AT := Vector3(0.0, 1.12, 0.0)
const HEAD_AT := Vector3(0.0, 1.5, 0.012)
const SHOULDER_AT := Vector3(0.176, 1.405, 0.012)
const HIP_AT := Vector3(0.095, 0.92, 0.0)
const UPPER_ARM := 0.295
const FOREARM := 0.257
## From the wrist to the middle of the hand.
const HAND := 0.08
const THIGH := 0.425
const SHIN := 0.41
## Height of the ankle above the sole.
const ANKLE := 0.085
## From the ankle to the joint of the toes.
const TOES := Vector3(0.01, -0.055, -0.105)
## The meshes are bound with the arms held this far away from the body.
const ARMS_OUT := 0.66

const ART := "res://art/models/players/"

static var _meshes := {}
static var _textures := {}
static var _skin: Skin
static var _shaders := {}


## Where the joint of `bone` is in the standing figure.
static func joint(bone: int) -> Vector3:
	match bone:
		Bone.HIPS:
			return HIPS_AT
		Bone.CHEST, Helper.WAIST:
			return CHEST_AT
		Bone.HEAD, Helper.NECK:
			return HEAD_AT
		Bone.ARM_L, Bone.ARM_R, Helper.SHOULDER_L, Helper.SHOULDER_R:
			return _side(SHOULDER_AT, bone)
		Bone.FOREARM_L, Bone.FOREARM_R, Helper.ELBOW_L, Helper.ELBOW_R, \
				Helper.TWIST_L, Helper.TWIST_R:
			return _side(SHOULDER_AT, bone) - Vector3(0.0, UPPER_ARM, 0.0)
		Helper.HAND_L, Helper.HAND_R, Helper.WRIST_L, Helper.WRIST_R:
			return _side(SHOULDER_AT, bone) - Vector3(0.0, UPPER_ARM + FOREARM, 0.0)
		Bone.THIGH_L, Bone.THIGH_R, Helper.GROIN_L, Helper.GROIN_R:
			return _side(HIP_AT, bone)
		Bone.SHIN_L, Bone.SHIN_R, Helper.KNEE_L, Helper.KNEE_R:
			return _side(HIP_AT, bone) - Vector3(0.0, THIGH, 0.0)
		Helper.TOES_L, Helper.TOES_R:
			return _side(HIP_AT + TOES, bone) - Vector3(0.0, THIGH + SHIN, 0.0)
	return _side(HIP_AT, bone) - Vector3(0.0, THIGH + SHIN, 0.0)


## True for the bones of the right arm and the right leg.
static func is_right(bone: int) -> bool:
	return bone in [Bone.ARM_R, Bone.FOREARM_R, Bone.THIGH_R, Bone.SHIN_R, Bone.FOOT_R,
			Helper.SHOULDER_R, Helper.ELBOW_R, Helper.HAND_R, Helper.GROIN_R, Helper.KNEE_R,
			Helper.TOES_R, Helper.TWIST_R, Helper.WRIST_R]


## Name of any bone, as the mesh files have it.
static func bone_name(bone: int) -> String:
	if bone < Bone.COUNT:
		return Bone.keys()[bone]
	return Helper.keys()[bone - Bone.COUNT]


## How the arm of a side is turned while the mesh is bound: -1 is left.
static func arm_bind(outward: float) -> Basis:
	return Basis(Vector3.BACK, outward * ARMS_OUT)


## Where a bone is while the mesh is bound to it.
static func bind_pose(bone: int) -> Transform3D:
	var arm := arm_bind(1.0 if is_right(bone) else -1.0)
	var shoulder := joint(Bone.ARM_R if is_right(bone) else Bone.ARM_L)
	match bone:
		Bone.ARM_L, Bone.ARM_R, Bone.FOREARM_L, Bone.FOREARM_R, Helper.ELBOW_L, Helper.ELBOW_R, \
				Helper.HAND_L, Helper.HAND_R, Helper.TWIST_L, Helper.TWIST_R, \
				Helper.WRIST_L, Helper.WRIST_R:
			return Transform3D(arm, shoulder + arm * (joint(bone) - shoulder))
	return Transform3D(Basis.IDENTITY, joint(bone))


## How the meshes hang on a skeleton that has the bones in their order.
static func skin() -> Skin:
	if _skin == null:
		_skin = Skin.new()
		for bone in int(Helper.END):
			_skin.add_bind(bone, bind_pose(bone).affine_inverse())
	return _skin


## The figure from the neck down.
static func body(keeper: bool) -> Mesh:
	return _mesh("keeper" if keeper else "player")


## The file of a hair style without its ending, or "" for a bald head.
static func hair_file(style: int) -> String:
	return "" if style == Hair.BALD else "hair_" + _style_name(style)


## The mesh in one of the files as it is there, with all its shapes.
static func file_mesh(file: String) -> Mesh:
	return _mesh(file)


## A new material for the body of one player: the shader and the textures are
## shared, the colours are his.
static func body_material() -> ShaderMaterial:
	return _material("player", {"shape_map": "body_shape", "mask_map": "body_mask",
			"detail_map": "detail", "digits_map": "digits"})


static func head_material() -> ShaderMaterial:
	return _material("player_head", {"skin_map": "head_skin", "shape_map": "head_shape",
			"old_map": "head_old", "hairs_map": "head_hairs", "areas_map": "head_areas",
			"detail_map": "detail"})


static func hair_material(style: int) -> ShaderMaterial:
	return _material("player_hair", {"hair_map": "hair_" + _style_name(style)})


static func _style_name(style: int) -> String:
	return (Hair.keys()[style] as String).to_lower()


static func _material(shader: String, textures: Dictionary) -> ShaderMaterial:
	if not _shaders.has(shader):
		_shaders[shader] = load("res://match/shaders/%s.gdshader" % shader)
	var material := ShaderMaterial.new()
	material.shader = _shaders[shader]
	for key: String in textures:
		material.set_shader_parameter(key, _texture(textures[key]))
	return material


static func _side(point: Vector3, bone: int) -> Vector3:
	return point if is_right(bone) else Vector3(-point.x, point.y, point.z)


static func _texture(file: String) -> Texture2D:
	if not _textures.has(file):
		_textures[file] = load(ART + file + ".webp")
	return _textures[file]


## The mesh in one of the files, taken out of the scene the importer makes.
static func _mesh(file: String) -> Mesh:
	if not _meshes.has(file):
		var scene: Node = (load(ART + file + ".glb") as PackedScene).instantiate()
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		_meshes[file] = (found[0] as MeshInstance3D).mesh
		scene.free()
	return _meshes[file]
