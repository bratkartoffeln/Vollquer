extends "res://tests/course.gd"
const Explosion = preload("../tracks/explosion.gd")
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")

func flight() -> void:
	# Slot 2 at the Canadian train. Positions and speeds have ten fractional bits.
	var piece := Explosion.Piece.new()
	piece.velocity = Vector3(-1194,8399,-2977)/1024
	var start := Vector3i(22215213,-177436,22694913)
	for row in [[1,22214019,-169037,22691936],[10,22203273,-109556,22665143],
			[20,22191333,-77476,22635373],[25,22185363,-74861,22620488],
			[40,22167453,-120716,22575833],[59,22144767,-294433,22519270]]:
		var delta := Vector3i(row[1],row[2],row[3])-start
		var point := Vector3(delta)*Vector3(0.045,0.021,0.045)/1024
		check(piece.point(row[0]).is_equal_approx(point),"Gemessener Splitter bei %d" % row[0])

func sequence() -> void:
	var pool := Explosion.new()
	pool.collision_random.seed = 1988
	pool.impact(Vector3.ZERO,true)
	check(pool.count()==0,"Kein Feuer im Wasser")
	pool.impact(Vector3.ZERO,false)
	check(pool.pieces.size()==15 and pool.sprites[0].width==550,"Erster Ausbruch")
	var small := false
	var smoke := false
	var peak := 0
	for tick in 160:
		peak = maxi(peak,pool.count())
		var fire := 0
		for puff in pool.sprites:
			var age := tick-puff.born
			var tile := puff.tile(age)
			check(age>=0 and age<puff.life,"Aktives Bild")
			match puff.kind:
				Explosion.BOOM:
					fire += 1
					check(tile==floori(age*614.0/1024) and tile<16,"Feuerbild")
					check(puff.born==0 or (puff.born%2==1 and puff.born<20),"Nebenausbruch")
				Explosion.DARK:
					smoke = true
					check(tile==floori(age*102.0/1024) and tile<8 and puff.life==79,"Aufsteigender Rauch")
				Explosion.EMBER:
					small = true
					check(tile==floori(age/4.0) and tile<7 and puff.life==28,"Brennende Splitter")
		var expected := 1 if tick<26 else 0
		for born in range(1,20,2):
			if tick>=born and tick<born+26:
				expected += 1
		check(fire==expected,"Feuerbälle bei %d" % tick)
		check(pool.pieces.size()==(15 if tick<60 else 0),"Flugdauer der Splitter")
		pool.advance(1.0/36)
	check(small and smoke and pool.count()==0,"Alle Effekte abgelaufen")
	for i in 6:
		pool.impact(Vector3(i,0,0),false)
	for i in 180:
		pool.advance(1.0/120)
		check(pool.count()<=200,"Begrenzte Teilchenzahl")
	check(pool.clock==54,"36 Hz unter Last")
	pool.clear()
	check(pool.clock==0 and pool.count()==0,"Neustart")
	print("Teilchen | Spitze ",peak)

func fragments() -> void:
	var pool := Explosion.new()
	pool.collision_random.seed = 116
	pool.strike(Vector3.ZERO)
	var shard := pool.pieces[0]
	check(pool.count()==1 and shard.origin.is_equal_approx(Vector3.UP*0.105),"Ein Splitter über dem Wagen")
	check(shard.life==30 and shard.gravity==460 and not shard.burning and shard.color_index==0,"Salto ohne Feuer")
	var spin := shard.spin.abs()
	check(spin[spin.max_axis_index()]<=deg_to_rad(5),"Drehung in Zehntelgrad")
	check(absf(shard.velocity.x)<=2 and absf(shard.velocity.z)<=2 and shard.velocity.y>=3 and shard.velocity.y<=6,"Startimpuls")
	var smoke := false
	for tick in 49:
		check(pool.pieces.size()==(1 if tick<30 else 0),"Flugdauer beim Salto")
		for puff in pool.sprites:
			smoke = true
			check(puff.kind==Explosion.DARK and puff.width==50 and puff.growth==2 and puff.life==19
				and puff.rate==409 and puff.tile(tick-puff.born)<8,"Kurze dunkle Rauchspur")
		pool.advance(Explosion.STEP)
	check(smoke and pool.count()==0,"Rauch endet nach dem Salto")
	pool.strike(Vector3.ZERO)
	pool.collision(Vector3.ZERO,Vector3.ZERO)
	pool.impact(Vector3.ZERO,false)
	for expected in [22,16,15,15,0]:
		check(pool.pieces.size()==expected,"Getrennte Flugzeiten bei gleichzeitigen Treffern")
		pool.advance(15*Explosion.STEP,false)

# Isolated Windows events, seed 1. Check the next draw too, since
# loose props and later collisions share the same random sequence.
func windows_sequence() -> void:
	for smoke in [false,true]:
		var pool := Explosion.new()
		var sounds := []
		pool.tiny.connect(func(at): sounds.append(at))
		var source := pool.impact(Vector3.ZERO,false)
		var first := pool.pieces[0]
		check(first.velocity*1024==Vector3(-6113,5770,-1393),"Erster brennender Splitter")
		check(source.lift[0]==489.959716796875,"Erster Kamerastoß")
		for i in 80:
			pool.advance(Explosion.STEP,smoke)
			if i==0:
				check(first.triangle==PackedVector3Array([Vector3(10,0,0),Vector3(-7,0,-5),Vector3(-5,0,8)]),"Form des ersten Splitters")
				check(pool.collision_random.seed==976059841,"Zufallsfolge nach erstem Feuerstoß")
		check(source.lift.size()==21 and source.lift[19]==8.99505615234375 and source.lift[20]==0,"Letzter Kamerastoß")
		check(sounds.size()==11 and pool.collision_random.seed==2042318610,"Kleine Explosionen")
		check(pool.collision_random.sample()*16384==299,"Nächster Wurf nach dem Feuer")
		pool.clear()
		pool.collision_random.seed = 1
		pool.strike(Vector3.ZERO)
		var shard := pool.pieces[0]
		check(shard.velocity*1024==Vector3(-2037,3462,-464),"Blitzsplitter")
		pool.advance(30*Explosion.STEP,smoke)
		check(shard.triangle==PackedVector3Array([Vector3(11,0,0),Vector3(-7,0,-7),Vector3(-6,0,5)]),"Form nach Blitz")
		check(pool.sprites.is_empty()!=smoke,"Sichtbarkeit der Rauchspur")
		check(pool.collision_random.sample()*16384==1289,"Nächster Wurf nach dem Blitz")

func run() -> void:
	windows_sequence()
	flight()
	sequence()
	fragments()
	var drive := Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.race.mode = Race.SINGLE
	drive.race.start()
	var pool := drive.trails.explosions
	drive.race.field.react(1,300)
	check(pool.pieces.size()==15,"Gegner am Zug")
	drive.race.start()
	check(pool.count()==0,"Freies Feld nach Neustart")
	drive.queue_free()
	await process_frame
	print("Explosion | Fehler ",failures)
	quit(1 if failures else 0)
