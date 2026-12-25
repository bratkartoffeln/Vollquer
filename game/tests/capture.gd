extends SceneTree
## Optional rendered smoke check; requires a real display and graphics driver.

const StartScene = preload("res://scenes/start.tscn")

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("PNG-Ausgabepfad als einziges Argument hinter -- angeben.")
		quit(1)
		return
	root.add_child(StartScene.instantiate())
	for frame in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_empty():
		printerr("Kein gerendertes Bild verfügbar.")
		quit(1)
		return
	var result: Error = image.save_png(args[0])
	print("Renderaufnahme | ", image.get_size(), " | ", error_string(result))
	quit(0 if result == OK else 1)
