extends SceneTree

## Use -- --capture without --headless to save all three F6 views to .godot/.
const DIR := "res://assets/art/ships/breakwater/"
const PARTS := {"L": "large", "M": "medium", "S": "small"}
const MOUNT_WIDTH := {"L": 216, "M": 128, "S": 72}
var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, detail: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL ", detail)


func _png(path: String) -> Image:
	var image := Image.new()
	_check(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK, path)
	return image


func _silhouette(image: Image) -> Vector2:
	# Exclude near-invisible specks in the freighter's original transparent margins.
	var mask := BitMap.new()
	mask.create_from_image_alpha(image, 0.5)
	var bounds := Rect2()
	for contour in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, image.get_size()), 0.1):
		for point: Vector2 in contour:
			if bounds == Rect2():
				bounds.position = point
			bounds = bounds.expand(point)
	return bounds.size


func _check_art(ship: Sprite2D, lantern: Sprite2D) -> void:
	var hull := _png(ship.texture.resource_path)
	var assembled := _png(DIR + "battleship.png")
	var reference := _png(lantern.texture.resource_path)
	var bounds := hull.get_used_rect()
	var original := reference.get_used_rect()
	var visible := _silhouette(hull)
	var baseline := _silhouette(reference)
	var ratio := visible / baseline
	print("Alpha > 0: ", bounds, " vs ", original, "  50%: ", visible, " vs ", baseline, "  ratios ", ratio)
	_check(ratio.x > 2.0 and ratio.y > 2.0, "visible length and beam")
	_check(bounds == assembled.get_used_rect() and hull.get_size() == assembled.get_size(), "outline")
	_check(Rect2i(Vector2i.ZERO, hull.get_size()).grow(-1).encloses(bounds), "clear margins")
	var mounts := ship.get_node("Mounts") as Node2D
	_check(mounts.position == -ship.texture.get_size() * 0.5, "origin at texture top left")
	var counts := {"L": 0, "M": 0, "S": 0}
	for part: Sprite2D in mounts.get_children():
		var id := String(part.name)
		var kind := id.left(1)
		counts[kind] += 1
		_check(part.texture.resource_path == DIR + "mount_%s.png" % PARTS[kind], id + " size")
		var tile := _png(part.texture.resource_path)
		var side: int = MOUNT_WIDTH[kind]
		_check(tile.get_size() == Vector2i(side, side), id + " half-size source")
		_check(part.centered and part.scale == Vector2.ONE and part.texture.get_width() == side,
				id + " native size in scene")
		var pivot := part.get_node_or_null("Pivot") as Marker2D
		_check(pivot != null and pivot.position == Vector2.ZERO, id + " centered traverse pivot")
		var region := Rect2i(Vector2i(part.position) - tile.get_size() / 2, tile.get_size())
		_check(Rect2i(Vector2i.ZERO, tile.get_size()).grow(-1).encloses(tile.get_used_rect()), id + " alpha")
		_check(bounds.encloses(region), id + " on hull")
		for other: Sprite2D in mounts.get_children():
			if part == other:
				continue
			var radius := other.texture.get_width() * 0.5
			var delta := other.position - part.position
			_check(delta.length() > radius + tile.get_width() * 0.5, id + " overlap")
			if kind != "S" and delta.x > 0.0:
				_check(absf(delta.y) > radius, id + " forward axis blocked by " + other.name)
		# Check opaque mount pixels against both the bare deck and the exported composite.
		var supported := true
		var error := 0.0
		var samples := 0
		for x in range(0, tile.get_width(), 3):
			for y in range(0, tile.get_height(), 3):
				var color := tile.get_pixel(x, y)
				if color.a < 0.98:
					continue
				var point := region.position + Vector2i(x, y)
				supported = supported and hull.get_pixelv(point).a > 0.98
				var diff := color - assembled.get_pixelv(point)
				error += absf(diff.r) + absf(diff.g) + absf(diff.b)
				samples += 1
		_check(supported and samples > 0, id + " deck support")
		_check(error / maxf(3.0 * samples, 1.0) < 0.03, id + " unlike composite")
	print("Independent mounts ", counts)
	_check(counts == {"L": 2, "M": 3, "S": 8}, "expected 2 large / 3 medium / 8 small")


func _run() -> void:
	var preview := (load("res://views/ships/breakwater_preview.tscn") as PackedScene).instantiate()
	root.add_child(preview)
	current_scene = preview
	await process_frame
	var ship := preview.get_node("Breakwater") as Sprite2D
	var lantern := preview.get_node("Lantern") as Sprite2D
	_check_art(ship, lantern)
	for page in ["ship", "mounts", "scale"]:
		var rect := ship.get_transform() * ship.get_rect()
		_check(root.get_visible_rect().encloses(rect), page + " fits")
		_check(lantern.visible == (page == "scale") and lantern.scale == ship.scale, "common scale")
		if OS.get_cmdline_user_args().has("--capture") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var path := "res://.godot/breakwater_%s.png" % page
			_check(root.get_texture().get_image().save_png(path) == OK, path)
		var key := InputEventKey.new()
		key.keycode = KEY_TAB
		key.pressed = true
		root.push_input(key)
		await process_frame
	_check(not lantern.visible, "return to ship")
	quit(1 if _failed else 0)
