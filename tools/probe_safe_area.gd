extends SceneTree


func _initialize() -> void:
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	print("SCREEN=", screen, " SAFE=", safe, " SAFE_END=", safe.end)
	quit()
