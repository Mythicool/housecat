extends "res://tests/t_chaos.gd"
## Claim checks used by t_days --only=old. Run with all desktop modules.

func go() -> void:
	if not expect(is_instance_valid(Porch.now) and is_instance_valid(Porch.now.snowman), "the porch has a snowman"): return
	var man := Porch.now.snowman
	man.back()
	expect(man.has_nose() and man.hat.claimed_by == &"snowman" and _left_claims().is_empty(), "a newly built snowman owns all three pieces")

	# Keep an old hat alive through a reset, with the same owner, kind and pose.
	var old_hat := man.hat
	man.hat = null
	man.back()
	expect(_left_claims() == ["snowman holds hat"], "a duplicate hat left from yesterday is reported")
	old_hat.queue_free()
	expect(_left_claims().is_empty(), "pieces already queued for removal are ignored")

	man.nose.global_position += Vector3.RIGHT
	expect(_left_claims() == ["snowman holds carrot"], "even a frozen carrot must be on the face")
	man.nose.global_transform = man._nose_at()
	man.lose_head(Vector3.RIGHT)
	man.head.global_position += Vector3.RIGHT
	man._process(0.0)
	expect(not man.has_head() and man.nose.claimed_by == &"snowman" and _left_claims().is_empty(), "the rolling head keeps its carrot")

	man.head.claim(&"snowman")
	expect(_left_claims().has("snowman holds snow_head"), "a detached head with a stale claim is reported")
	man.head.unclaim(&"snowman")
	man.hat.claim(&"mouth")
	expect(_left_claims() == ["mouth holds hat"], "other owners are still reported")
	man.hat.unclaim(&"mouth")
	man.nose.unclaim(&"snowman")
	man.smash(Vector3.RIGHT)
	expect(not man.stands and _left_claims().is_empty(), "all three pieces can be loose")
	man.nose.claim(&"snowman")
	expect(_left_claims() == ["snowman holds carrot"], "a loose carrot with a stale claim is reported")
	man.back()
	expect(_left_claims().is_empty(), "a clean rebuild leaves no stray claims")
