extends RefCounted

const COUNT := 320
const CENTER := Vector3(-92,0,-300)
var points := PackedVector3Array()
var index := 0

func _init() -> void:
	for i in COUNT:
		var t := TAU*i/COUNT
		points.append(CENTER + Vector3(42*sin(2*t)*(1-0.28*sin(t)),0,-112*sin(t)))

func point(i: int) -> Vector3:
	return points[posmod(i,COUNT)]

func direction(i: int) -> Vector3:
	return (point(i+1) - point(i-1)).normalized()

func follow(at: Vector3) -> void:
	# Continue through the crossing on the current branch.
	var best := index
	for i in range(index-6,index+7):
		if point(i).distance_squared_to(at) < point(best).distance_squared_to(at):
			best = i
	index = best

func ahead(meters: float) -> Vector3:
	var i := index
	while meters > 0.0:
		var length := point(i).distance_to(point(i+1))
		if meters <= length:
			return point(i).lerp(point(i+1),meters/length)
		meters -= length
		i += 1
	return point(i)

func turn_distance() -> float:
	var distance := 0.0
	for i in range(index,index+COUNT):
		if posmod(i,COUNT/2) == COUNT/4:
			break
		distance += point(i).distance_to(point(i+1))
	return distance
