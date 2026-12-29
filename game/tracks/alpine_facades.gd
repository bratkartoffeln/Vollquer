extends "town_facades.gd"
## Yodel Peaks. Keep the ochre, blue, red and timber buildings in their
## original blocks. Glazing and projected light share the same muntins.
const AlpineWindows = preload("austria_lights.gd").AlpineWindows
const EXTRA := [14,28,30,71,75,89,101,119]
const LOGS := [13,14,15,28,44,97,98,109,110,162,163,199]
const PAINT := ["#59301e","#70402a","#774129","#673b26","#81482b"]
static var village := Sheet.new()

static func bind(paint: ShaderMaterial) -> void:
	new().apply(paint,village,AlpineWindows.new().windows,EXTRA)

func _extra_lights(glass: Image) -> void:
	AlpineWindows.transit_mask(glass)

func _boards(id: int) -> void:
	art = _rect(0,0,64,64,"#351e15")
	for i in 16:
		var y := 4*i
		art += _rect(0,y,64,3.55,PAINT[(id+7*i)%5])
		art += _rect(0,y,64,0.42,"#b37e52")
		art += _path("M0 %s q14 -1 29 0t35 0" % (y+2.35),"#4b2c20",0.31)
	for x in [1,59]:
		art += _rect(x,0,4,64,"#47291d")+_rect(x,0,0.45,64,"#be8158")
	if id in [44,97,98,109,110,162,163]:
		# Carved braces and red hearts just above the balcony.
		art += _path("M4 25L19 9M60 25L45 9M0 10H64","#cca777",2.5)
		for x in [13,26,38,51]:
			art += '<path d="M%d 26c-9 -6 -3 -10 0 -6c3 -4 9 0 0 6" fill="#b9482b" stroke="#f6da9a" stroke-width=".66"/>' % x
		art += _rect(0,51,64,4,"#361c15")+_rect(0,51,64,1.3,"#f1f8fe")
	if id==28:
		# The hands and bezel are raised above this face by AlpineTown.
		art += '<circle cx="32" cy="32" r="22.5" fill="#40322e" stroke="#d7a455" stroke-width="1"/>'
		art += '<circle cx="32" cy="32" r="20" fill="#f3e7c7"/>'
		for hour in 12:
			art += '<g transform="rotate(%d 32 32)">' % (30*hour)+_rect(31.3,13,1.4,4.7,"#372521")+'</g>'
		art += '<circle cx="32" cy="32" r="13" fill="none" stroke="#a26831" stroke-width=".55"/>'

func _plaster(id: int) -> void:
	var coat := "#ede8d5"
	var stripe := "#ae5131"
	if id in [25,26,27,40,41,42,119]:
		coat = "#edb64b"
		stripe = "#943e23"
	elif id in [30,64,67,80,81,82,84,85]:
		coat = "#587a86"
		stripe = "#214757"
	elif id in [75,100,101,102,112,113,115]:
		coat = "#cc6545"
		stripe = "#813125"
	elif id in [69,70,71,86,87]:
		coat = "#acbec1"
		stripe = "#375664"
	elif id in [73,74]:
		coat = "#9c382c"
		stripe = "#562920"
	art = _rect(0,0,64,64,coat)
	art += _rect(0,1,64,7,stripe)+_rect(0,8,64,1.2,"#ffffed")
	for x in range(0,64,8):
		art += _path("M%d 2l4 4 4 -4" % x,"#ffdf9a",0.97)
	# Limewashed corner stones, laid alternately long and short.
	if id in [30,73,74,80,96,112,116]:
		for i in 8:
			art += _rect(0,8+i*7,8 if i%2 else 5.5,6.65,"#f6edd6")
	if id in [43,56,68,72,83,87,89,96,102,103,115,117,118]:
		art += _rect(0,52,64,12,"#615952")
		for row in 3:
			for i in 6:
				art += _rect(12*i-6*(row%2),52.5+row*4,11.35,3.5,"#958f84" if i%3 else "#817b73")
		art += _rect(0,52,64,1.2,"#e6dcc6")
	if id in [71,75,89,101,119]:
		art += '<path d="M20 64V30a12 12 0 0 1 24 0V64" fill="#422319" stroke="#f7e6be" stroke-width="4"/>'
		art += _rect(21,31,22,33,"#764427")
		for x in [22,33]:
			art += _rect(x,33,9,26,"#472b1f")+_rect(x+1.3,34.3,6.4,23.4,"#93542b")
			art += _rect(x,44,9,2.4,"#5f341b")
		art += _rect(29,45,2,2,"#f2b243")

func _surface(id: int) -> void:
	if id in LOGS:
		_boards(id)
	else:
		_plaster(id)
	art += _rect(0,0,64,64,"url(#wash)")
	if id in LOGS or id in [43,56,68,83,96,115]:
		art += _rect(0,0,64,2.3,"#e6f4ff")
		for i in 11:
			var drop := 2+((7*i+id)%11)*0.66
			art += '<path d="M%d 2l1.5 %s 1.2 -%sz" fill="#e1f4ff"/>' % [i*6,drop,drop]

func _window(id: int, rect: Rect2i) -> void:
	var w := rect.size.x
	var h := rect.size.y
	var origin := '<g transform="translate(%d %d)">' % [rect.position.x,rect.position.y]
	art += origin
	if id in [69,70,71,86,87,119]:
		# Painted Alpine scrollwork and a gilded lozenge over the lintel.
		art += _path("M-5 3V-5Q-2 -3 4.5 -9Q11 -3 14 -5V3","#355466",2.85)
		art += _path("M-5 3V-5Q-2 -3 4.5 -9Q11 -3 14 -5V3","#edb74a",1.25)
	art += _rect(-2.8,-3,w+5.6,h+5.5,"#f5e5c4")+_rect(-1.4,-1.5,w+2.8,h+3,"#482619")
	art += _rect(0,0,w,h,GLASS_PAINT)
	var bars := "M%s 0v%d" % [w*0.5,h]
	var rows := 3 if h>=20 and id!=74 else 2
	for row in range(1,rows):
		bars += " M0 %sh%d" % [h*float(row)/rows,w]
	art += _path(bars,"#311b12",1.25)+_path(bars,"#a36b3c",0.57)
	art += _rect(-3.2,-4,w+6.4,1.3,"#f0f8ff")+'</g>'
	mask += origin+'<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="url(#halo)"/>' % [w*0.5,h*0.5,w*0.86,h*0.79]
	mask += _rect(0,0,w,h,"url(#beam)")+_path(bars,"#000000",1.25)+'</g>'
