extends "res://tests/edges.gd"
## One formerly blocked exit on each course, in both directions of mirroring.
## The two elevated crossings have a lower road. The others have no floor.
const EXITS := [
	[Vector3(-8.235,8.064,20.97),Vector3(5.265,8.064,25.335),"fall"],
	[Vector3(-156.51,22.26,-63.36),Vector3(-144.18,22.344,-60.975),"land"],
	[Vector3(211.05,-32.277,-184.95),Vector3(223.65,-31.437,-179.82),"fall"],
	[Vector3(123.615,-23.142,160.56),Vector3(123.705,-24.612,174.555),"fall"],
	[Vector3(-45.585,-2.289,-282.78),Vector3(-37.485,-2.289,-281.79),"land"],
	[Vector3(113.085,13.608,-78.975),Vector3(121.68,12.138,-74.7),"fall"],
	[Vector3(-120.15,-12.075,-270.855),Vector3(-102.465,-12.054,-270.54),"fall"]
]

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	for i in EXITS.size():
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke")
			drive.spawn(8)
			drive.weather.enabled = false
			for step in 10:
				await physics_frame
			var axis := Vector3(-1,1,1) if mirror else Vector3.ONE
			var a: Vector3 = EXITS[i][0]*axis
			var b: Vector3 = EXITS[i][1]*axis
			var found := false
			for edge: Array in boundaries():
				if not ((a.is_equal_approx(edge[0]) and b.is_equal_approx(edge[1])) or
						(a.is_equal_approx(edge[1]) and b.is_equal_approx(edge[0]))):
					continue
				found = true
				var row := await trial(a,b,edge[2],0,20)
				var label := "%s Spiegel %s | %s" % [Level.FILES[i],mirror,row.result]
				print(label)
				check(row.result==EXITS[i][2],label)
				if row.result=="fall":
					check(row.recovered,"Rückkehr "+label)
				break
			check(found,"Kante "+str(i))
	drive.queue_free()
	await process_frame
	print("Klippen | Fehler ",failures)
	quit(1 if failures else 0)
