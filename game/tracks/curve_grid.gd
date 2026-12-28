extends RefCounted
## Rebuild only the SRF scanlines touching the rounded geometry. Keep the
## imported order, deck selection and signed weather slots for all others.
const SurfaceGrid = preload("surface_grid.gd")
const STEP := SurfaceGrid.STRIDE
const SIDE := SurfaceGrid.SIDE
const SUB := SurfaceGrid.SUB_SIDE
const SHIFT := SurfaceGrid.SUB_SHIFT
const UNIT := Vector3(SurfaceGrid.XZ,SurfaceGrid.Y,SurfaceGrid.XZ)
const OFFSET := Vector3i(int(SurfaceGrid.ORIGIN),0,int(SurfaceGrid.ORIGIN))

class Patch:
	var triangles: PackedVector3Array
	var written := false

var refined := SurfaceGrid.new()
var cells := {}

static func refine(grid: SurfaceGrid, changes: Dictionary, reflected: bool) -> SurfaceGrid:
	if not grid or changes.is_empty():
		return grid
	var builder := new()
	return builder._replace(grid,changes,reflected)

# An anchor and normal can describe more than one triangle on the same
# plane. Include the scanline endpoints and both original 16.16 slopes.
static func _key(s: PackedInt32Array, i: int) -> Array:
	return [Vector3i(s[i+7],s[i+8],s[i+9]),Vector3i(s[i+10],s[i+11],s[i+12]),
			Vector3i(s[i],s[i+1],s[i+4]),Vector2i(s[i+2],s[i+3])]

func _replace(grid: SurfaceGrid, changes: Dictionary, reflected: bool) -> SurfaceGrid:
	var units := UNIT
	if reflected:
		units.x = -units.x
	var patches := {}
	for tri: Array in changes:
		var patch := Patch.new()
		patch.triangles = changes[tri]
		for half in _triangle(tri[0],tri[1],tri[2],units,false):
			patches[_key(half,0)] = patch
	refined.slot_count = grid.slot_count
	var remap := PackedInt32Array()
	var old := grid.strips
	for i in range(0,old.size(),STEP):
		var patch: Patch = patches.get(_key(old,i))
		var slot := grid.slots[remap.size()] if grid.slot_count else SurfaceGrid.NO_SLOT
		if not patch:
			@warning_ignore("integer_division")
			remap.append(refined.strips.size()/STEP)
			refined.strips.append_array(old.slice(i,i+STEP))
			if grid.slot_count:
				refined.slots.append(slot)
			continue
		remap.append(-1)
		if patch.written:
			continue
		patch.written = true
		var p := patch.triangles
		for j in range(0,p.size(),3):
			for half in _triangle(p[j],p[j+1],p[j+2],units,true):
				half[5] = old[i+5]
				# Keep the mean of the parent face for ties at crossings.
				# Ground height itself comes from each new triangle plane.
				half[6] = old[i+6]
				_insert(half,slot)
	_index(grid,remap)
	return refined

static func _point(p: Vector3, units: Vector3) -> Vector3i:
	var v := p/units
	# Traversing a subdivided edge backwards can shift an exact half-height
	# by a few float32 ulps. Keep mirrored maps on the same integer plane.
	v.y += signf(v.y)*0.001
	return Vector3i(v.round())+OFFSET

static func _triangle(a: Vector3,b: Vector3,c: Vector3,units: Vector3,
		cover: bool) -> Array[PackedInt32Array]:
	var p := _point(a,units)
	var q := _point(b,units)
	var r := _point(c,units)
	var u := q-p
	var v := r-p
	var plane := PackedInt32Array([p.x,p.y,p.z,u.y*v.z-u.z*v.y,u.x*v.y-u.y*v.x,u.x*v.z-u.z*v.x])
	var tips := [p,q,r]
	if p.z>q.z:
		tips = [q,p,r]
	if tips[1].z>r.z:
		tips = [r,tips[0],tips[1]] if tips[0].z>r.z else [tips[0],r,tips[1]]
	var halves: Array[PackedInt32Array] = []
	for index in [0,2]:
		var start: Vector3i = tips[index]
		var mid: Vector3i = tips[1]-start
		if mid.z==0:
			continue
		var end: Vector3i = tips[2-index]-start
		var x := mid.x*65536.0/mid.z
		var y := end.x*65536.0/end.z
		var lo := minf(x,y)
		var hi := maxf(x,y)
		# Original SRF truncates. Round new outer bounds outwards so the
		# two halves share their endpoint even for nearly horizontal edges.
		var left := floori(lo) if cover else int(lo)
		var right := ceili(hi) if cover else int(hi)
		if mid.z<0:
			var tmp := left
			left = right
			right = tmp
		var half := PackedInt32Array([start.x,start.z,left,right,mid.z,0,0])
		half.append_array(plane)
		halves.append(half)
	return halves

func _insert(s: PackedInt32Array, slot: int) -> void:
	@warning_ignore("integer_division")
	var id := refined.strips.size()/STEP
	refined.strips.append_array(s)
	if refined.slot_count:
		refined.slots.append(slot)
	# A curved shoulder may now reach a cell the old triangle never used.
	var x0 := s[0]+mini(0,(s[4]*s[2])>>16)
	var x1 := s[0]+maxi(0,(s[4]*s[3])>>16)
	var z0 := s[1]+mini(0,s[4])
	var z1 := s[1]+maxi(0,s[4])
	for z in range(maxi(0,z0>>9),mini(SIDE,1+(z1>>9))):
		for x in range(maxi(0,x0>>9),mini(SIDE,1+(x1>>9))):
			var cell := z*SIDE+x
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(id)

func _index(grid: SurfaceGrid, remap: PackedInt32Array) -> void:
	# Positive spans precede negative ones. Within each group the importer
	# preserves ascending face order. Only sort cells with new candidates.
	var offsets := grid.offsets
	var entries := grid.entries
	@warning_ignore("integer_division")
	var stride := refined.strips.size()/STEP
	# All empty regions share the first block. Reuse the buckets while
	# packing the occupied ones in the original order, including ties.
	refined.bases.resize(SurfaceGrid.CELLS)
	refined.offsets.resize(SUB*SUB+1)
	var bins: Array[Array] = []
	for i in SUB*SUB:
		bins.append([])
	for cell in SurfaceGrid.CELLS:
		var ids: Array = cells.get(cell,[])
		var changed := not ids.is_empty()
		for k in range(offsets[cell],offsets[cell+1]):
			var id := remap[entries[k]]
			if id>=0:
				ids.append(id)
		if ids.is_empty():
			continue
		if changed:
			for i in ids.size():
				if refined.strips[ids[i]*STEP+4]<0:
					ids[i] += stride
			ids.sort()
		refined.bases[cell] = refined.offsets.size()-1
		_distribute(cell,ids,stride,bins)
		for bin in bins:
			for id: int in bin:
				refined.entries.append(id)
			refined.offsets.append(refined.entries.size())
			bin.clear()

func _distribute(cell: int, ids: Array, stride: int, bins: Array[Array]) -> void:
	var s := refined.strips
	var origin_x := (cell%SIDE)*512
	@warning_ignore("integer_division")
	var origin_z := (cell/SIDE)*512
	for key: int in ids:
		var id := key%stride
		var i := id*STEP
		var x := s[i]-origin_x
		var z := s[i+1]-origin_z
		var low := z+mini(0,s[i+4])
		var high := z+maxi(0,s[i+4])
		# Clip to the original cell, then bound each row by the two ends
		# of its linear edges. Use select's inclusive signed 16.16 limits.
		for row in range(maxi(0,low>>SHIFT),mini(SUB,1+(high>>SHIFT))):
			var first := maxi(low,row<<SHIFT)-z
			var last := mini(high,((row+1)<<SHIFT)-1)-z
			var left := x+(mini(first*s[i+2],last*s[i+2])>>16)
			var right := x+(maxi(first*s[i+3],last*s[i+3])>>16)
			for col in range(maxi(0,left>>SHIFT),mini(SUB,1+(right>>SHIFT))):
				bins[row*SUB+col].append(id)
