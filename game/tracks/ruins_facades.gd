extends "town_facades.gd"
## Stilt houses at the Lost Ruins start. Each painted opening lines up
## with the sill, shutter hinges and light source of its wall triangle.
const EXTRA := [166,182,183]
const BOARDS := ["#87522e","#965934","#a36536","#8b482a","#96542c"]
static var village := Sheet.new()

static func bind(paint: ShaderMaterial) -> void:
	var windows := preload("town_windows.gd").new(3).windows
	new().apply(paint,village,windows,EXTRA)

func _surface(id: int) -> void:
	# Hand-split uprights with a sunlit lip, dark seams and pegged rails.
	art = _rect(0,0,64,64,"#452318")
	for i in 16:
		var x := i*4
		var tone: String = BOARDS[(i*3+id+i*i)%BOARDS.size()]
		art += _rect(x,0,3.67,64,tone)
		art += _rect(x,0,0.42,64,"#c18a51")
		art += '<g opacity=".36">'+_path("M%s 0q1 10 0 23t0 26v15" % (x+1.6),"#462213",0.45)+'</g>'
	for y in [2,48,59]:
		art += _rect(0,y,64,4.2,"#442317")+_rect(0,y,64,3.1,"#743e20")
		art += _rect(0,y,64,0.6,"#d79b5a")
		for x in range(2,64,8):
			art += _rect(x,y+0.9,1,1,"#321c10")
	# The woven frieze repeats across the corners of the longhouse.
	art += _rect(0,6,64,7,"#752e20")
	for i in 8:
		var x := 8*i
		art += _path("M%d 9.5l4 -3 4 3 -4 3z" % x,"#e2b35f",0.82)
		art += _rect(x+3,8.5,2,2,"#408178")
	if id==182:
		art += _rect(15,14,34,50,"#321a11")
		for x in [17,32.5]:
			art += _rect(x,16,14.4,48,"#a42f1b")
			for y in [19,40]:
				art += _rect(x+1.6,y,11.2,17,"#6b2018")+_rect(x+2.6,y+1,9.2,15,"#92281a")
			art += _rect(x,36.3,14.4,1.8,"#d79532")
		art += _rect(28,37,8,2,"#f8c857")
	art += _rect(0,0,64,64,"url(#wash)")

func _window(id: int, rect: Rect2i) -> void:
	var w := rect.size.x
	var h := rect.size.y
	var origin := '<g transform="translate(%d %d)">' % [rect.position.x,rect.position.y]
	art += origin+_rect(-2,-2,w+4,h+4,"#361c12")+_rect(-1,-1,w+2,h+2,"#f4c068")
	art += _rect(0,0,w,h,GLASS_PAINT)
	var lattice := "M%s 0v%d M0 6h%d M0 13h%d" % [w*0.5,h,w,w]
	if id==152:
		lattice += " M0 0L8 6 16 0"
	art += _path(lattice,"#352018",1.14)+_path(lattice,"#815029",0.55)+'</g>'
	mask += origin+'<ellipse cx="%s" cy="10" rx="14" ry="15" fill="url(#halo)"/>' % (w*0.5)
	mask += _rect(0,0,w,h,"url(#beam)")+_path(lattice,"#000000",1.14)+'</g>'
