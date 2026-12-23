extends GdUnitTestSuite

const Motion = preload("res://scripts/d1/RinneCardMotion.gd")

func test_guard_is_held() -> void:
	for t in [0.32, 0.38, 0.51, 0.64]:
		var p := Motion.pose(Motion.GUARD, t)
		assert_str(p.phase).is_equal("guard_hold")
		assert_float(p.shield.y).is_less(-118.0)
		assert_float(absf(p.shield.z)).is_less(6.0)

func test_bash_load_drive_and_recoil() -> void:
	var load_pose := Motion.pose(Motion.BASH, 0.13)
	var contact := Motion.pose(Motion.BASH, 0.38)
	var recoil := Motion.pose(Motion.BASH, 0.54)
	assert_float(load_pose.body.x).is_less(-22.0)
	assert_float(contact.body.x).is_greater(100.0)
	assert_float(contact.shield.x).is_less(-84.0)
	assert_float(recoil.shield.x).is_greater(-45.0)

func test_parry_before_sword() -> void:
	var parry := Motion.pose(Motion.COUNTER, 0.17)
	var high := Motion.pose(Motion.COUNTER, 0.25)
	var hit := Motion.pose(Motion.COUNTER, 0.38)
	var low := Motion.pose(Motion.COUNTER, 0.46)
	assert_float(parry.shield.x).is_less(-66.0)
	assert_float(high.sword.z).is_less(-115.0)
	assert_float(hit.shield.x).is_greater(-8.0)
	assert_float(hit.sword.z).is_equal_approx(-62.0, 0.1)
	assert_float(low.sword.z).is_greater(-35.0)

func test_foot_on_ground_and_return() -> void:
	for id in Motion.KEYS:
		for t in [0.35, 0.38, 0.46, 0.56]:
			var p := Motion.pose(id, t)
			assert_float(p.step.y).is_equal_approx(0.0, 0.01)
			assert_float(p.step.x).is_equal_approx({Motion.GUARD:103.0,Motion.BASH:199.0,Motion.COUNTER:182.0}[id], 0.01)
		for t in [0.0, 0.94, 0.949]:
			var p := Motion.pose(id, t)
			assert_float(p.body.length()+p.shield.length()+p.sword.length()+p.step.length()).is_equal_approx(0.0, 0.01)
			for node in p.cloth:
				assert_float(node.length()).is_equal_approx(0.0,0.01)

func test_opposite_shoulder_leads() -> void:
	var shield := Motion.pose(Motion.BASH, 0.38)
	var sword := Motion.pose(Motion.COUNTER, 0.38)
	assert_float(shield.turn.x).is_greater(35.0)
	assert_float(sword.turn.y).is_greater(30.0)
	assert_float(shield.body.z).is_greater(15.0)
	assert_float(sword.sword.x - sword.sword.y).is_greater(25.0)

func test_cape_follows_braking() -> void:
	var contact := Motion.pose(Motion.BASH, 0.38)
	var brake := Motion.pose(Motion.BASH, 0.42)
	assert_float(contact.cloth[6].x).is_less(0.0)
	assert_float(brake.cloth[6].x).is_greater(35.0)
