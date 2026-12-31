extends "res://tests/rival_clock.gd"
## Same schedule, cars and seed across versions. Compare binary samples with cmp.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var eigen := "--eigen" in args
	drive = Drive.new()
	if eigen:
		var config := ConfigFile.new()
		config.set_value("start","variant","eigen")
		check(config.save("user://vergleich-start.cfg")==OK,"Startprofil")
		drive.race.save_path = "user://vergleich.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	if eigen:
		check(drive.variants.active=="eigen","Eigenmodus")
	var directory := args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	for course in [0,1,2,3,4,5,6]:
		var data := simulate(course,72,true)
		if eigen:
			for rate in [30,120]:
				check(simulate(course,rate,true)==data,"Eigen-Kurs %d bei %d Hz" % [course,rate])
		var path := directory.path_join(str(course)+".bin")
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_var(data)
		file.close()
		print(course," ",FileAccess.get_sha256(path))
		var resets := 0
		for i in data.size():
			if data[i][0][0]>resets:
				resets = data[i][0][0]
				for j in range(1,6):
					var car: Array = data[i][j+2]
					if not car[-1]:
						print("Schritt bis ",12*(i+1)," Platz ",j," Abschnitt ",car[5]," Weg ",car[4])
		await process_frame
	drive.queue_free()
	await process_frame
	quit(int(failures!=0))
