extends Node3D
const Systems = preload("systems.gd")
const YELLOW := Color("ffbf16")
const RED := Color("f52f35")
var art := preload("../drive/visuals.gd").new()
var blasts := {}

func show_at(slot: int, elapsed: int, at: Vector3, ground: float) -> void:
	if elapsed < 0 or elapsed >= Systems.CRASH:
		if blasts.has(slot):
			blasts[slot].free()
			blasts.erase(slot)
		return
	if not blasts.has(slot):
		var burst := Node3D.new()
		add_child(burst)
		burst.position = at
		burst.position.y = maxf(ground,burst.position.y)
		for j in 18:
			var color: Color = [YELLOW,RED,Color("fff2a1"),Color("413747")][j%4]
			art.box(burst,Vector3.ONE,Vector3.ZERO,color).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blasts[slot] = burst
	var t := float(elapsed)/Systems.HZ
	for j in 18:
		var spark: MeshInstance3D = blasts[slot].get_child(j)
		var offset := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*t*(2+j%7)
		offset.y = maxf(0.15,t*(4+j%5)-6*t*t)
		spark.position = offset
		spark.rotation = Vector3(t*7,j+t*3,t*5)
		spark.scale = Vector3.ONE*(1.9 if j < 8 else 0.64)*(1-smoothstep(0.05,0.8,t))
