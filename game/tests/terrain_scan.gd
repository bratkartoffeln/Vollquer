extends SceneTree
# Render the chase camera along every racing line, including forks.
const Drive = preload("../tracks/drive.gd")
var drive: Drive

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()<2 or not DirAccess.dir_exists_absolute(args[0]) or float(args[1])<1.0 or DisplayServer.get_name()=="headless":
		printerr("Ein vorhandener Bildordner und ein Abstand in Metern sind erforderlich. Bitte mit Grafiktreiber starten.")
		quit(1)
		return
	var folder := args[0]
	var stride := float(args[1])
	var failed := false
	var raw := "--raw" in args
	var mirror := "--mirror" in args
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	drive = Drive.new()
	root.add_child(drive)
	for player in drive.find_children("*","AudioStreamPlayer",true,false):
		player.stop()
	drive.process_mode = Node.PROCESS_MODE_DISABLED
	for child in drive.get_children():
		if child is WorldEnvironment:
			child.environment.background_color = Color.MAGENTA
		if child is CanvasLayer:
			child.visible = false
	for i in 7:
		if not drive.choose(i,mirror):
			quit(1)
			return
		drive.car.hide()
		drive.weather.hide()
		var level := drive.level
		var backdrop := level.find_child("DistantTerrain",true,false) as MeshInstance3D
		if backdrop and raw:
			backdrop.hide()
		var view := drive.camera
		view.current = true
		var count := 0
		var hits := 0
		var pixels := 0
		var peak := 0
		for road in drive.free_line.roads:
			var start := road.lengths[0]
			var end := road.lengths[-1]
			var n := ceili((end-start)/road.scale/stride)
			for k in n:
				var d := lerpf(start,end,float(k)/n)
				var p := road.at(d)
				var tangent := road.at(minf(end,d+5*road.scale))-road.at(maxf(start,d-5*road.scale))
				var yaw := atan2(-tangent.x,-tangent.z)
				if k==0:
					view.reset(yaw)
				view.advance(stride/32.0,level,p,yaw,p.y,0,115.2,false,false)
				view.present(p,false)
				view.scenery(true)
				level.paint.set_shader_parameter("elevation",Vector2(view.terrain.basis.y.y,view.terrain.origin.y))
				level.paint.set_shader_parameter("driver",p+Vector3.UP*0.5)
				level.paint.set_shader_parameter("heading",Vector2(sin(yaw),cos(yaw)))
				level.paint.set_shader_parameter("overview",false)
				level.paint.set_shader_parameter("cutaway",false)
				level.update_layers()
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				# Exact opaque magenta in RGBA8. Count aligned pixels only.
				var missing := img.get_data().to_int32_array().count(-65281)
				count += 1
				if missing>0:
					var tag := "%s-%d-%04d-%d" % [level.FILES[i],road.bit,k,int(mirror)]
					hits += 1
					pixels += missing
					if missing>peak or (not raw and missing>15):
						if img.save_png(folder.path_join(tag+".png"))!=OK:
							failed = true
					peak = maxi(peak,missing)
					print(tag," ",missing," ",p)
		print("TOTAL ",level.FILES[i]," ",count," ",hits," ",pixels," ",peak)
		if count==0 or (not raw and hits>0):
			failed = true
	await process_frame
	drive.queue_free()
	# Let the audio thread release the startup loops before closing.
	for frame in 15:
		await process_frame
		OS.delay_msec(10)
	quit(1 if failed else 0)
