extends "res://tests/rival_clock.gd"
## Wie simulate(1,72,true) bis hinter die einzige nummerierte Schanze.
var field: Field

func impact(point: Vector3, water: bool) -> void:
	if point!=field.cars[1].position:
		return
	# Field._crash sendet das Signal vor flight.clear().
	var state := field.effects[1]
	var f := state.flight
	var space := drive.level.get_world_3d().direct_space_state
	print("Rücksetzung ",field.physics_ticks," Abschnitt ",state.section," Weg ",field.progress[1],
		" m, Flugschritte ",roundi(f.elapsed/Field.STEP)," Wasser ",water," Radcodes ",f.codes,
		" Höhe ",point.y," m, Grenze ",drive.level.landings[0].y-8,
		" m, Straße darunter ",f.road_below(space,point,f.elapsed)," Rückkehrindex ",state.returning.target)

func bump(point: Vector3, closing: float, _axle: Vector3) -> void:
	if field.physics_ticks<1200 or field.bodies[1].point!=point or field.bodies[1].impact!=closing:
		return
	for i in range(2,6):
		if field.bodies[i].point==point and field.bodies[i].impact==closing:
			print("Kontakt ",field.physics_ticks," mit Platz ",i," Modell ",field.models[i],
				" Schließgeschwindigkeit ",closing," m/s")

func probe(mode: String) -> void:
	drive.choose(1)
	var level := drive.level
	field = Field.new()
	field.setup(level,drive.fleet,5,false,2)
	drive.car.hide()
	drive.car.freeze = true
	seed(2602)
	field.impact.connect(impact)
	field.bump.connect(bump)
	print(mode," / Platz 1, Modell ",field.models[1]," / Schanze 0")
	var state := field.effects[1]
	var f := state.flight
	var turbo := state.driver.turbo
	for step in range(1,1801):
		# Den Spielerplatz behalten, damit _collide weiter die Banden prüft.
		if (mode=="Solo" and step==1) or (mode=="Allein ab 1303" and step==1303):
			for i in range(2,6):
				field.cars[i].hide()
				field.order.erase(i)
		var jump := f.jump
		var starts := turbo.starts
		if mode=="Nitro ab 1200 unterbrechen" and step>=1200:
			turbo.interrupt()
		level.clock += Field.STEP
		field.advance(Field.STEP,level,drive.car,2,false)
		if starts!=turbo.starts and step>1000:
			print("Nitro aktiviert ",step," Weg ",field.progress[1]," m")
		if step==1302:
			print("Vergleichsschritt ",step," Weg ",field.progress[1]," m, Tempo ",field.speed[1]*3.6," km/h")
		if jump<0 and f.jump==0:
			print("Absprung ",step," Tempo ",f.velocity.length()*3.6," km/h, vertikal ",-f.drop*f.UNIT/f.STEP," m/s")
		if jump==0 and f.jump<0:
			if not state.returning:
				print("Landung ",step," Weg ",field.progress[1]," m")
			return
	check(false,"Kein Sprungende in "+mode)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	for mode in ["Feld","Allein ab 1303","Nitro ab 1200 unterbrechen","Solo"]:
		probe(mode)
	quit(0 if failures==0 else 1)
