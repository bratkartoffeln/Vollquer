extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Line = preload("../tracks/racing_line.gd")
const Level = preload("../tracks/level.gd")

func geometry(line: Line, road: Line.Road, name: String) -> void:
	var start := road.lengths[0]
	var end := road.lengths[-1]
	var mask := road.bit
	var d := start-1
	var projected := d
	var steps := 0
	check(line.at(start,mask).is_equal_approx(line.at(start)),"Einfahrt "+name)
	check(line.at(end,mask).is_equal_approx(line.at(end)),"Ausfahrt "+name)
	while d<end+1:
		var next := line.move(d,1,mask)
		var point := line.at(next,mask)
		check(absf(line.move(next,-1,mask)-d)<0.001,"Umkehr "+name)
		check(point.distance_to(line.at(d,mask))<1.002,"Fahrstrecke "+name)
		projected = line.project(point,projected)
		check(absf(projected-next)<0.3,"Spielerfortschritt "+name)
		d = next
		steps += 1
		if steps>600:
			check(false,"Ausfahrt fehlt "+name)
			break
	check(absf(steps-2-(end-start)/road.scale)<1.001,"Länge "+name)
	check(line.section(road.lengths[1]+0.1,mask)==-(road.first+2),"Vorzeichen "+name)

func run() -> void:
	seed(2601)
	check(not Field.take_side(0,1,32767) and Field.take_side(100,0,0),"Feste Wahl")
	check(not Field.take_side(50,0.75,9929) and Field.take_side(50,0.75,9930),"Schwelle")
	var drive := Drive.new()
	root.add_child(drive)
	for track in 7:
		var original := PackedVector3Array()
		for mirrored in [false,true]:
			drive.choose(track,mirrored)
			var level := drive.level
			var field := Field.new()
			field.setup(level,drive.fleet,5,false)
			var line := field.line
			var name: String = Level.TITLES[track]+(" gespiegelt" if mirrored else "")
			check(line.roads.size()==1+[2,2,1,2,3,3,2][track],"Gabelungen "+name)
			check(level.preferences.size()==11 and level.decisions.size()==12 and level.speed_zones.size()==16,"KI-Daten "+name)
			if not mirrored:
				original = level.side_route.duplicate()
			else:
				for j in original.size():
					check(original[j]*Vector3(-1,1,1)==level.side_route[j],"Spiegelung "+name)
			var jumps := 0
			for road in line.roads:
				jumps += road.ramps.size()
				if road.bit:
					geometry(line,road,name+" "+str(road.bit))
			check(jumps==level.lips.size(),"Sprünge "+name)
			var fork := line.roads[1]
			var state1 := field.effects[1]
			for locked in [true,false]:
				field.progress[1] = fork.lengths[0]-0.1
				state1.lock_choice = locked
				state1.mask = 0
				field.lane[1] = fork.side
				field.travel(1,0.2)
				check(state1.mask==(0 if locked else 1),"Seitenwechsel "+name)
			field.progress[1] = -1
			field.lane[1] = -2.2
			state1.mask = 0
			field.travel(1,0)
			drive.car.freeze = true
			drive.car.hide()
			var visited := 0
			var zones := {}
			for tick in 5600:
				level.clock += 1.0/30
				field.advance(1.0/30,level,drive.car,2,false)
				var complete := true
				for i in range(1,6):
					var state := field.effects[i]
					if state.section<0:
						visited |= line.road_at(fposmod(field.progress[i],line.length),state.mask).bit
					if state.zone:
						zones[state.section & ~1] = state.zone
					check(field.cars[i].transform.is_finite(),"Position "+name)
					# The SRF lap can register before the centre passes the
					# final gate. Wait for both measures on every car.
					if field.progress[i]<line.length or field.racers[i].laps<1:
						complete = false
				if complete:
					break
			var starts := 0
			for i in range(1,6):
				starts += field.effects[i].driver.turbo.starts
			print(name," | Nebenwege ",visited," | Zonen ",zones," | Sprünge ",jumps," | Turbo ",starts)
			check(starts>=5,"Turbo im Rennverlauf "+name)
			check(visited!=0,"Nebenweg befahren "+name)
			for i in range(1,6):
				check(field.progress[i]>=line.length,"Ziel "+name)
				check(field.racers[i].laps>=1,"Gültige Runde "+name+" Wagen "+str(i))
			if track==6:
				check(level.decisions[4]==0,"Vorgabe Hauptweg in Japan "+name)
			if track==0:
				check(zones.get(104)==500 and zones.get(142)==90,"Gas und Bremse "+name)
			await process_frame
	quit(0 if failures==0 else 1)
	print("Abzweigungen | Fehler ",failures)
