extends RefCounted
## Candidate triangles on the original, unindexed body meshes in Fleet order.
## Several side panels run from the roof down to the sill. The shader clips
## these to individual panes, leaving paint, pillars and trim intact.
const PANELS := [
	[12,13,14,26,27,28,32,33,40,41], # Coop
	[10,11,12,13,36,40,41,42,55,59,60,61], # Banana
	[28,29,30,31,39,40,41,50,51], # Evac, canvas rear
	[22,23,24,25,26,38,39,40,41,42,48,49,54,55], # Enforcer
	[13,14,15,16,28,29,30,31,34,35,38,39], # Redneck
	[8,9,10,11,12,13,14,17,18,19,20,23,26,27,34,35], # School Bus
	[28,29,41,42,50,51,54,55], # Monster
	[65,66,67,75,76,77,80,81,88,89], # Bug
	[26,27,28,29,38,39], # Smoke
	[16,17,18,19,20,32,33,34,35,36,42,43,48,49], # Vegas
	[13,14,15,19,31,32,33,37,40,41,50,51] # Ignition
]

static func is_glass(model: int, triangle: int) -> bool:
	return model>=0 and model<PANELS.size() and triangle in PANELS[model]
