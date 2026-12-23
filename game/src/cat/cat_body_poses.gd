class_name CatBodyPoses
extends RefCounted
## Still poses set by hand, to test how skin and coat bend, and the small tools they need. Motion code may start from them.
## All places are millimetres in the space of the skeleton, all turns are degrees: x nose end up or leg forward, y to the left, z lean left.

const POSES := {
	"stand": {},
	"sit": {
		"hips": [0, 74, 70, 58, 0, 0], "spine": [[-5, 0, 0], [-6, 0, 0], [-3, 0, 0], [2, 0, 0]], "neck": [[-10, 0, 0], [-12, 0, 0]], "head": [-2, 0, 0],
		"scapula": [-30, 0, 0],
		"front": [[30, 13, -92, 0, 0, 0], [30, 13, -87, 0, 0, 0]], "hind": [[52, 13, -24, 74, 14, 0], [52, 13, -20, 74, 14, 0]], "knee": 0.55, "elbow": 0.05,
		"tail": [[-62, -20, 0], [-6, -34, 0], [-4, -34, 0], [-2, -32, 0], [0, -28, 0], [0, -26, 0], [0, -22, 0], [0, -18, 0]]},
	"loaf": {
		"hips": [0, 74, 100, 22, 0, 0], "spine": [[-8, 0, 0], [-10, 0, 0], [-10, 0, 0], [-2, 0, 0]], "neck": [[26, 0, 0], [8, 0, 0]], "head": [0, 0, 0],
		"scapula": [16, 0, 0],
		"front": [[15, 15, -104, 176, -22, 0], [15, 15, -100, 176, -22, 0]], "hind": [[47, 13, 26, 74, 8, 0], [47, 13, 30, 74, 8, 0]], "knee": 0.4, "elbow": 0.25,
		"tail": [[2, -30, 0], [-8, -36, 0], [-10, -36, 0], [-6, -34, 0], [-2, -28, 0], [0, -24, 0], [0, -20, 0], [0, -16, 0]]},
	"crouch": {
		"hips": [0, 142, 118, -4, 0, 0], "spine": [[-2, 0, 0], [0, 0, 0], [4, 0, 0], [4, 0, 0]], "neck": [[-16, 0, 0], [-14, 0, 0]], "head": [4, 0, 0],
		"scapula": [18, 0, 0],
		"front": [[34, 13, -112, 10, 0, 0], [34, 13, -70, -20, 0, 0]], "hind": [[38, 13, 92, 44, 0, 0], [38, 13, 122, 34, 0, 0]], "knee": 0.2, "elbow": 0.12,
		"tail": [[-2, 0, 0], [6, 0, 0], [6, -4, 0], [2, -6, 0], [-6, -8, 0], [-10, -8, 0], [-10, -8, 0], [-8, -8, 0]]},
	"leap": {
		"hips": [0, 290, 120, 14, 0, 0], "spine": [[2, 0, 0], [3, 0, 0], [3, 0, 0], [2, 0, 0]], "neck": [[-14, 0, 0], [-14, 0, 0]], "head": [4, 0, 0],
		"scapula": [46, 0, 0],
		"front": [[30, 330, -290, 82, 0, 0], [28, 306, -276, 74, 0, 0]], "hind": [[28, 176, 330, -84, 0, 0], [30, 150, 316, -78, 0, 0]], "knee": 0.1, "elbow": 0.05,
		"tail": [[-24, 0, 0], [-16, 0, 0], [-8, 0, 0], [0, 0, 0], [8, 0, 0], [12, 0, 0], [12, 0, 0], [10, 0, 0]]},
	"curl": {
		"hips": [-30, 50, 66, 0, 0, 80], "spine": [[-26, 0, 0], [-30, 0, 0], [-30, 0, 0], [-26, 0, 0]], "neck": [[-36, 0, 0], [-36, 0, 0]], "head": [-24, 0, -14],
		"scapula": [0, 0, 0],
		"bones": {"thigh": [66, 0, 0], "shin": [-70, 0, 0], "hock": [66, 0, 0], "foot": [-20, 0, 0], "upperarm": [-34, 0, 0], "forearm": [120, 0, 0], "hand": [-96, 0, 0], "toes": [-24, 0, 0]},
		"tail": [[36, 0, 0], [36, 0, 0], [32, 0, 0], [30, 0, 0], [28, 0, 0], [26, 0, 0], [24, 0, 0], [22, 0, 0]]},
}


static func apply(skel: Skeleton3D, pose: String) -> void:
	skel.reset_bone_poses()
	var p: Dictionary = POSES[pose]
	if p.is_empty(): return
	var h: Array = p.hips
	var hips := skel.find_bone("hips")
	skel.set_bone_pose_position(hips, Vector3(h[0], h[1], h[2]) * 0.001)
	skel.set_bone_pose_rotation(hips, turn(h[3], h[4], h[5]))
	for i in 4: _bend(skel, ["spine1", "spine2", "spine3", "chest"][i], p.spine[i])
	for i in 2: _bend(skel, ["neck1", "neck2"][i], p.neck[i])
	for i in 8: _bend(skel, "tail%d" % (i + 1), p.tail[i])
	var head := skel.find_bone("head")
	var over := skel.get_bone_global_pose(skel.get_bone_parent(head)).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(head, over.inverse() * turn(p.head[0], p.head[1], p.head[2]) if pose != "curl" else turn(p.head[0], p.head[1], p.head[2]))
	for i in 2:
		var side := "_l" if i == 0 else "_r"
		var m := -1.0 if i == 0 else 1.0
		skel.set_bone_pose_rotation(skel.find_bone("scapula" + side), turn(p.scapula[0], p.scapula[1] * -m, p.scapula[2] * -m))
		if p.has("bones"):
			for b: String in p.bones: skel.set_bone_pose_rotation(skel.find_bone(b + side), turn(p.bones[b][0], p.bones[b][1] * -m, p.bones[b][2] * -m))
			continue
		for hind in 2:
			var a: Array = p["hind" if hind == 1 else "front"][i]
			var out: float = p["knee" if hind == 1 else "elbow"]
			leg(skel, hind == 1, side, Vector3(a[0] * m, a[1], a[2]) * 0.001, a[3], a[4] * -m, out)


## Bends a leg so that the joint above the toes (bone "toes" or "foot") reaches "at". tilt: how far the piece above it is laid down from its
## rest direction (degrees, + = leg swings forward), yaw: turned outwards, out: how much knee or elbow points to the side (0..1).
static func leg(skel: Skeleton3D, hind: bool, side: String, at: Vector3, tilt: float, yaw: float, out: float) -> void:
	var names := ["thigh", "shin", "hock", "foot"] if hind else ["upperarm", "forearm", "hand", "toes"]
	var ids: Array[int] = []
	for n: String in names: ids.append(skel.find_bone(n + side))
	var s := 1.0 if side == "_r" else -1.0
	var arm: Array[Vector3] = [skel.get_bone_rest(ids[1]).origin, skel.get_bone_rest(ids[2]).origin, skel.get_bone_rest(ids[3]).origin]
	var paw := turn(tilt, yaw, 0.0)
	var ankle := at - paw * arm[2]
	var hip := skel.get_bone_global_pose(ids[0]).origin
	var l1 := arm[0].length()
	var l2 := arm[1].length()
	var way := ankle - hip
	var far := clampf(way.length(), absf(l1 - l2) + 0.002, l1 + l2 - 0.001)
	var dir := way.normalized()
	var pole := Vector3(s * out, 0.1, -1.0 if hind else 1.0)            # the knee points ahead, the elbow back
	pole = (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	var knee := hip + (dir * c + pole * sqrt(1.0 - c * c)) * l1
	var hinge := dir.cross(pole).normalized() * (1.0 if hind else -1.0)
	if hinge.x < 0.0: hinge = -hinge
	aim(skel, ids[0], arm[0], knee - hip, hinge)
	aim(skel, ids[1], arm[1], ankle - knee, hinge)
	var over := skel.get_bone_global_pose(ids[1]).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(ids[2], over.inverse() * paw)
	skel.set_bone_pose_rotation(ids[3], (paw.inverse() * turn(0.0, yaw, 0.0)) if at.y < 0.05 else Quaternion.IDENTITY)


## Turns a bone so that the vector "from" (in its rest pose) points along "to" (space of the skeleton) and its x axis stays close to "hinge".
static func aim(skel: Skeleton3D, bone: int, from: Vector3, to: Vector3, hinge: Vector3) -> void:
	var a := Basis.looking_at(from.normalized(), Vector3.RIGHT)
	var b := Basis.looking_at(to.normalized(), hinge)
	var over := skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, over.inverse() * (b * a.inverse()).get_rotation_quaternion())


static func turn(x: float, y: float, z: float) -> Quaternion:
	return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))


static func _bend(skel: Skeleton3D, bone: String, a: Array) -> void:
	skel.set_bone_pose_rotation(skel.find_bone(bone), turn(a[0], a[1], a[2]))
