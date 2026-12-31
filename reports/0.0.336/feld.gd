extends "res://tests/course.gd"
## Run with the converted game's --path and --fixed-fps 120.
## Arguments: course (0..6), class (0..3), solo or field, output CSV, optional trace CSV, [--eigen].
const Main = preload("res://classic/main.gd")
const Field = preload("res://tracks/field.gd")
const Fleet = preload("res://tracks/fleet.gd")
const Race = preload("res://tracks/competition.gd")
const LIMIT := 180
var game: Main
var out: FileAccess
var trace: FileAccess
var course: int
var skill: int
var group: bool
var variant := "classic"
var bumps := 0
var rails := 0
var hazards := 0
var passes := 0
var pairs := {}

class Lap:
	var slot: int
	var samples := 0
	var braking := 0
	var avoiding := 0
	var steering := 0.0
	var throttle := 0.0
	var curves := 0
	var corner_speed := 0.0
	var offsets := PackedFloat32Array()
	var arms := 0
	var off := false
	var airborne := false
	var jumps := 0
	var returns: Array[int] = []
	var splits: Array[float] = []
	var nitro := 0

	func _init(i: int) -> void:
		slot = i

	func measure(field: Field) -> void:
		var action := field.effects[slot]
		var driver := action.driver
		var distance := field.progress[slot]
		if action.returning and not off:
			returns.append(action.section)
		off = action.returning!=null
		if action.flight.jump>=0 and not airborne:
			jumps += 1
		airborne = action.flight.jump>=0
		nitro = driver.turbo.starts
		if splits.size()<3 and distance>=field.line.length*(splits.size()+1)/4:
			splits.append(snappedf(field.physics_ticks*Field.STEP,.001))
		if off or airborne or field.speed[slot]<1:
			return
		var d := fposmod(distance,field.line.length)
		var road := field.line.road_at(d,action.mask)
		arms |= road.bit
		# Measure the actual horizontal centre against the current branch.
		var delta := field.cars[slot].position-road.at(d)
		offsets.append(absf(delta.dot(field.line.pose(distance,0,action.mask).basis.x)))
		samples += 1
		steering += absf(driver.steering)
		throttle += driver.throttle
		avoiding += int(driver.avoiding)
		braking += int(driver.brake>0)
		if driver.curve>=1.1:
			curves += 1
			corner_speed += field.speed[slot]*3.6

	func row(field: Field) -> Array:
		offsets.sort()
		var n := maxi(samples,1)
		return [slot,field.models[slot],snappedf(field.finish_times[slot],.001),str(splits),arms,
				snappedf(offsets[floori(.95*samples)],.001) if samples else -1,
				snappedf(steering/n,.01),snappedf(100*throttle/n,.01),snappedf(100.0*braking/n,.01),
				snappedf(corner_speed/maxi(1,curves),.1),nitro,jumps,str(returns),avoiding,samples]

# Count clear changes of order through a side-by-side phase on the same road.
func passing(field: Field) -> void:
	for a in range(1,5):
		for b in range(a+1,6):
			var key := 10*a+b
			var gap := field.progress[a]-field.progress[b]
			if absf(gap)>25:
				pairs.erase(key)
				continue
			var arm := -1
			var valid := true
			for i in [a,b]:
				var state := field.effects[i]
				var branch := field.line.road_at(fposmod(field.progress[i],field.line.length),state.mask).bit
				if field.progress[i]<80 or field.speed[i]<8 or state.returning or state.flat>0 \
						or state.flight.jump>=0 or field.finish_times[i]>=0 or (arm>=0 and branch!=arm):
					valid = false
				arm = branch
			if not valid:
				pairs.erase(key)
				continue
			var phase: int = pairs.get(key,0)
			if absf(gap)>5:
				if absi(phase)==2 and phase*gap<0:
					passes += 1
				pairs[key] = int(signf(gap))
			elif absf(gap)<1.5 and absf(field.lane[a]-field.lane[b])>1.8:
				pairs[key] = 2*signi(phase)

func record(field: Field, player: int, slot: int) -> void:
	var effect := field.effects[slot]
	var car := field.cars[slot]
	var cpu := effect.driver
	var values := [player,slot,field.models[slot],field.physics_ticks,car.position.x,car.position.y,
			car.position.z,field.progress[slot],effect.section,field.line.section(field.progress[slot],effect.mask),
			effect.mask,field.speed[slot],cpu.steering,cpu.throttle,cpu.brake,cpu.turbo.starts,
			effect.flight.jump,int(effect.returning!=null),str(effect.flight.codes),effect.flight.hill_mean()]
	trace.store_csv_line(PackedStringArray(values.map(func(value): return str(value))))

func trial(player: int, only: int) -> void:
	seed(2601+course)
	var race := game.race
	race.track = course
	race.skill = skill
	race.mode = Race.SINGLE
	race.slot = Fleet.ORDER.find(player)
	race.laps = 1
	race.obstacles = group
	game.go(false)
	var field := race.field
	var stats: Array[Lap] = []
	check(race.state==Race.GRID and game.variants.active==variant and game.level.reflected==(skill==3),"Aufstellung "+variant)
	for i in range(1,6):
		if only and i!=only:
			field.order.erase(i)
			field.cars[i].hide()
		else:
			stats.append(Lap.new(i))
	if only:
		game.car.hide()
	pairs.clear()
	bumps = 0
	rails = 0
	hazards = 0
	field.bump.connect(func(_at,_speed,_v): bumps += 1)
	field.rail_sound.connect(func(_at,_speed): rails += 1)
	field.hazard_sound.connect(func(_at,_kind): hazards += 1)
	if only:
		# Keep all six decision slots and the real rail solver active.
		while race.state==Race.GRID:
			race.step(1.0/120)
		game.car.freeze = true
	var last := -1
	for tick in (LIMIT+6)*120:
		if group:
			await physics_frame
		else:
			field.advance(Field.STEP,game.level,game.car,skill,false)
		if field.physics_ticks==last or race.state==Race.GRID:
			continue
		last = field.physics_ticks
		var done := true
		for stat in stats:
			if field.finish_times[stat.slot]<0:
				done = false
				stat.measure(field)
				if trace:
					record(field,player,stat.slot)
		if group:
			passing(field)
		if done or last>=LIMIT*72:
			break
	for stat in stats:
		var values := [course,skill,"F" if group else "S",player]+stat.row(field)+[passes,bumps,rails,hazards]
		out.store_csv_line(PackedStringArray(values.map(func(value): return str(value))))
		check(field.finish_times[stat.slot]>0,"Ziel "+str(values))
	out.flush()
	print("Kurs ",course," Klasse ",skill," Feld ",field.models," Solo ",only," Zeiten ",field.finish_times)
	game.enter_menu()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args[-1]=="--eigen":
		variant = "eigen"
		args.remove_at(args.size()-1)
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",variant)
	check(cfg.save("user://ki-feld-start.cfg")==OK,"Startprofil")
	course = int(args[0])
	skill = int(args[1])
	group = args[2]=="field"
	out = FileAccess.open(args[3],FileAccess.WRITE)
	if args.size()>4:
		trace = FileAccess.open(args[4],FileAccess.WRITE)
		trace.store_line("player,slot,model,tick,x,y,z,progress,section,projected,mask,speed,steer,gas,brake,nitro,jump,returning,codes,ground")
	out.store_line("course,skill,mode,player,slot,model,finish,quarters,branches,p95_m,steer,gas_pct,brake_pct,corner_kmh,nitro,jumps,resets,avoid_ticks,samples,passes,bumps,rails,hazard_sounds")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://ki-feld.cfg"
	game.play_intro = false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(group)
	var first := game.fleet.opponent(10,skill,1)
	if group:
		await trial(10,0)
		await trial(first,0)
	else:
		for i in range(1,6):
			await trial(10,i)
		await trial(first,1)
	out.close()
	if trace:
		trace.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures!=0))
