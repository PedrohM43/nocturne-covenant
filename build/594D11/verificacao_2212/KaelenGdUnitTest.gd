extends GdUnitTestSuite
const Motion = preload("res://scripts/d1/KaelenOverhead.gd")

func test_golpe_de_ferro() -> void:
	var high := Motion.iron_pose(0.327, -10.0)
	var hit := Motion.iron_pose(0.48, -10.0)
	assert_bool(high.y < hit.y and high.z < -120.0).is_true()
	assert_float(hit.z).is_equal_approx(-10.0, 0.01)
