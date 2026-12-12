extends SceneTree


func _initialize() -> void:
	var registry := ContentRegistry.new()
	var errors := registry.refresh()
	if not errors.is_empty():
		for error in errors:
			printerr(error)
		quit(1)
		return

	for category in ContentRegistry.CATEGORY_DIRECTORIES:
		print("%s: %d" % [category, registry.count(category)])
	quit()
