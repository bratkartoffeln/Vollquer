extends Resource
## Local seed data. Updated lists live only in the player's ConfigFile.
const Art = preload("option_art.gd")
const Level = preload("../tracks/level.gd")
const Results = preload("../tracks/results.gd")
const COUNT := 5
const SIZE := 60
const TABLE_Y := 28*44
const QUIT_Y := TABLE_Y+100
const FONT_Y := QUIT_Y+200
@export var initials := PackedStringArray(["PL1","PL2"])
@export_storage var seed_data := PackedByteArray()
@export_storage var notices: Image

func read_file(path: String) -> bool:
	var data := FileAccess.get_file_as_bytes(path)
	if data.size()!=6+14*SIZE+160*24:
		return false
	for seat in 2:
		var name := tag(data,seat*3)
		if name:
			initials[seat] = name
	seed_data = data.slice(6,6+14*SIZE)
	notices = Image.create_from_data(160,24,false,Image.FORMAT_R8,data.slice(6+14*SIZE))
	return notices!=null

static func tag(data: PackedByteArray, offset: int) -> String:
	var name := data.slice(offset,offset+3).get_string_from_ascii().to_upper()
	for c in name:
		if c.unicode_at(0)<32 or c.unicode_at(0)>126:
			return ""
	return name.strip_edges()

static func key(track: int, lap: bool) -> String:
	var layout := Level.GERMANY_LAYOUT if track==Level.GERMANY else str(track)
	return ("lap" if lap else "total")+layout

func table(config: ConfigFile, track: int, lap: bool) -> Array:
	var index := (2*track+int(lap))*SIZE
	var data: Variant = config.get_value("records",key(track,lap),PackedByteArray())
	if not data is PackedByteArray or data.size()!=SIZE:
		if index+SIZE>seed_data.size():
			return [] # New tracks have no table in the Windows profile.
		data = seed_data.slice(index,index+SIZE)
	var rows := []
	if data.size()==SIZE:
		for i in COUNT:
			var seconds: float = data.decode_double(20+i*8)
			var name := tag(data,i*4)
			if name and seconds>0 and seconds<6000:
				rows.append([name,seconds])
	return rows

func best(config: ConfigFile, track: int, lap: bool) -> float:
	var rows := table(config,track,lap)
	return INF if rows.is_empty() else rows[0][1]

# 0x43a5ad, 0x43a725, 0x43a89d and 0x43aa15. Insert on strictly
# faster times. Equal entries already in the list retain their places.
func insert(config: ConfigFile, track: int, lap: bool, driver: int, seconds: float) -> bool:
	if not is_finite(seconds) or seconds<=0 or seconds>=6000:
		return false
	var rows := table(config,track,lap)
	var at := 0
	while at<rows.size() and rows[at][1]<=seconds:
		at += 1
	if at==COUNT:
		return false
	rows.insert(at,[initials[driver],seconds])
	# Store doubles without decimal round-tripping at hundredth boundaries.
	var data := PackedByteArray()
	data.resize(SIZE)
	for i in mini(COUNT,rows.size()):
		var name: PackedByteArray = rows[i][0].to_ascii_buffer()
		for j in mini(3,name.size()):
			data[4*i+j] = name[j]
		data.encode_double(20+i*8,rows[i][1])
	config.set_value("records",key(track,lap),data)
	return true

static func caption(dest: Image, atlas: Image, widths: PackedInt32Array, text: String, center: int, y: int) -> void:
	var size := 0
	for c in text:
		var code := c.unicode_at(0)-32
		size += widths[code] if widths[code] else 5
	var x := center-size/2
	for c in text:
		var code := c.unicode_at(0)-32
		var width := widths[code]
		if width:
			var src := Rect2i(16*(code%16),FONT_Y+15*(code/16),width,15)
			dest.blit_rect(atlas,src,Vector2i(x,y))
		x += width if width else 5

func page(atlas: Image, widths: PackedInt32Array, config: ConfigFile, track: int, lap: bool, row: int,
		art: Art, title: String) -> Image:
	var image := Image.create_empty(320,200,false,atlas.get_format())
	var header := (4*track+2*int(lap)+row)*44
	if header<TABLE_Y:
		image.blit_rect(atlas,Rect2i(0,header,320,44),Vector2i(0,29))
	else:
		var left := art.column(26,21,["STRECKE","ZEIT"],row,false)
		var right := art.column(142,21,[title,"RUNDE" if lap else "GESAMT"],row,true)
		for i in range(29*320,73*320):
			if right[i]:
				left[i] = right[i]
		image.blit_rect(art.picture(left),Rect2i(0,29,320,44),Vector2i(0,29))
	image.blit_rect(atlas,Rect2i(0,TABLE_Y,320,100),Vector2i(0,73))
	var rows := table(config,track,lap)
	for i in rows.size():
		caption(image,atlas,widths,rows[i][0],116,77+i*19)
		caption(image,atlas,widths,Results.clock(rows[i][1]),217,77+i*19)
	return image
