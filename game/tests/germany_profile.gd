extends "res://tests/germany_views.gd"
## Follow the actual chase camera on every road, including all six forks.
## Use --disable-vsync --fixed-fps 120 and a disposable user directory.
const SAMPLE_COUNT := 6
const SPACING := 24.0
var samples := PackedFloat64Array()
var draws := PackedInt32Array()
var primitives := PackedInt32Array()
var branch_id := 0
var station := 0.0

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless":
		printerr("Grafikausgabe erforderlich")
		quit(1)
		return
	root.unfocusable = true
	mirror = "spiegel" in args
	prefix = ("nacht" if "nacht" in args else "tag")+("_m" if mirror else "")
	await start_drive()
	open(7)
	for i in 30:
		await process_frame
	print("P | Abzweig | Station | Median ms | Maximum ms | Zeichenaufrufe | Primitive")
	for branch in layout.lengths.size():
		branch_id = branch
		var distance := 0.0
		var previous := layout.frame(0,branch).origin
		for d in layout.stations(branch):
			var pose := layout.frame(d,branch)
			distance += pose.origin.distance_to(previous)
			previous = pose.origin
			if distance<SPACING and d!=0:
				continue
			distance = 0.0
			station = d
			await capture(str(int(d)) if branch==0 else "side",pose)
	samples.sort()
	draws.sort()
	primitives.sort()
	print("Profil ",prefix," | Positionen ",draws.size()," | Zeiten ms P50/P95/P99 %.2f %.2f %.2f"%[
			samples[samples.size()/2],samples[ceili(samples.size()*.95)-1],samples[ceili(samples.size()*.99)-1]],
			" | Zeichenaufrufe P50/max ",draws[draws.size()/2],"/",draws[-1],
			" | Primitive P50/max ",primitives[primitives.size()/2],"/",primitives[-1])
	await close_drive()

func shot(_label: String) -> void:
	# Leave two frames for the projection and interpolation to settle.
	for i in 2:
		await process_frame
	var times := PackedFloat64Array()
	# Fixed FPS controls the simulation clock, not the elapsed render time.
	var last := Time.get_ticks_usec()
	for i in SAMPLE_COUNT:
		await process_frame
		var stamp := Time.get_ticks_usec()
		times.append((stamp-last)*.001)
		last = stamp
	samples.append_array(times)
	times.sort()
	draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	primitives.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var median := (times[(SAMPLE_COUNT-1)/2]+times[SAMPLE_COUNT/2])*.5
	print("P %d %.3f %.3f %.3f %d %d"%[branch_id,station,median,times[-1],draws[-1],primitives[-1]])
