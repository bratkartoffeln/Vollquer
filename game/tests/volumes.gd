extends "res://tests/mist.gd"
## Exercise the same render queue on every course, even without a GPU.
const Volume = preload("../tracks/volume_smoke.gd")

func inspect_volumes(index: int, night: bool) -> void:
	var t := drive.trails
	var v := t.volume
	var camera := drive.camera
	var at := drive.car.position
	t.terrain = Transform3D.IDENTITY
	check(v.night==night and v.course==index,"Licht und Kurs")
	check(v.multimesh.visible_instance_count==0,"Leere Warteschlange beim Wechsel")
	camera.position = at+Vector3(0,8,12)
	camera.look_at(at)
	t.show_smoke = true
	t.last[0] = at
	t.wheel_cloud(0,at,0,0,0)
	var state := t.random.state
	t.gather_volumes(camera)
	check(t.random.state==state,"Keine neuen Zufallszahlen beim Zeichnen")
	check(v.entries.size()==1,"Reifenqualm")
	if not v.entries.is_empty():
		var item := v.entries[0]
		var expected: Color = (Volume.NIGHT if night else Volume.DAY)[Volume.TYRE]
		check(item.tint.b==expected.b and item.tint.a>0,"Reifenfarbe")
		check(item.pose.basis.determinant()>0,"Räumliche Ausdehnung")
	t.show_smoke = false
	t.gather_volumes(camera)
	check(v.multimesh.visible_instance_count==0,"Reifenqualm aus")
	t.clear()
	t.show_smoke = true
	var pool := t.explosions
	for kind in [pool.DARK,pool.DUST,pool.EMBER]:
		pool._sprite(kind,at,Vector3.ZERO,100,2,409,19)
	t.gather_volumes(camera)
	check(v.entries.size()==2,"Explosionsrauch und Staub ohne Funken")
	t.show_smoke = false
	t.gather_volumes(camera)
	check(v.entries.size()==1,"Staub aus, dunkler Explosionsrauch bleibt")
	t.clear()
	var sim := drive.weather.mist
	for source in sim.sources:
		sim.clouds.clear()
		var puff := sim.emit(source)
		sim.clouds.append(puff)
		camera.position = puff.point()+Vector3(0,8,12)
		for smoke in [false,true]:
			t.show_smoke = smoke
			t.gather_volumes(camera)
			check(v.entries.size()==int(puff.visible(smoke)),"Quelle %d auf Kurs %d" % [source.kind,index])
	sim.clear()
	var weather := drive.weather
	weather.enabled = true
	for vent in weather.vents:
		vent.show()
		weather.frame = 6
		weather.plumes.append(Drive.Weather.Plume.new(vent,0,vent.position,weather.random))
		camera.position = vent.position+Vector3(0,8,12)
		t.gather_volumes(camera)
		check(v.entries.size()==1,"Geysir")
		weather.plumes.clear()

func run() -> void:
	var cfg := ConfigFile.new()
	for mode in ["classic","eigen"]:
		cfg.set_value("start","variant",mode)
		cfg.save("user://volumes-start.cfg")
		drive = Drive.new()
		drive.race.save_path = "user://volumes.cfg"
		root.add_child(drive)
		drive.set_physics_process(false)
		drive.set_process(false)
		for i in 7:
			if mode=="classic":
				check(drive.choose(i) and not drive.trails.volume,"Classic")
				continue
			for night in [false,true]:
				drive.race.config.set_value("night",str(i),night)
				for mirror in [false,true]:
					check(drive.choose(i,mirror),"Strecke")
					inspect_volumes(i,night)
		drive.queue_free()
		await process_frame
	print("Rauchvolumen | Fehler ",failures)
	quit(1 if failures else 0)
