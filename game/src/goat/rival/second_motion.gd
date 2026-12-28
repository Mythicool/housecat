class_name SecondMotion
extends CatMotion
## CatMotion for a second cat. It does not hear the house and the player, it does not purr when Smokey purrs, and it can go on from any pose that somebody else has put on the bones.

var purring := 0.0               ## 0..1, asked by the face
var idle_skip := -1             ## only for a distant, stationary guest outside all cameras
var _elapsed := 0.0


func _process(delta: float) -> void:
	# Alternate the two neighbours. Keep the full elapsed time for breathing
	# and blinking, and never skip the first pose or an already slow frame.
	if idle_skip >= 0 and not _fresh and delta < 0.025 and _elapsed == 0.0 and Engine.get_process_frames() % 2 == idle_skip:
		_elapsed = delta
		return
	super(delta + _elapsed)
	_elapsed = 0.0


func _ready() -> void:
	super()
	Bus.noise.disconnect(face._heard)
	Bus.cat_meowed.disconnect(face._meow)
	face.purr = self
	face._scan = INF             # it does not look for balls and feet with the physics


func _exit_tree() -> void: pass          # nothing is connected any more


## The mouth opens as for a call. The sound comes from whoever asks for it.
func calls(long := 0.9) -> void:
	face._meow_t = 0.0
	face._meow_long = long


## The skeleton shows a pose that did not come from here (SecondCat.apply_pose). From it the body finds its own way in so many seconds. was: the whole body as it is shown, now: where the cat stands.
func take_over(was: Transform3D, now: Transform3D, seconds: float) -> void:
	for b in body.skel.get_bone_count(): rig._shown[b] = body.skel.get_bone_pose_rotation(b).normalized()
	rig._shown_hips = body.skel.get_bone_pose_position(rig._ids[0])
	rig.keep(was, now, seconds)
	_fresh = true
	is_limp = false
