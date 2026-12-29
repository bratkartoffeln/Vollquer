extends SceneTree
## Offline pass for the private conversion. Never write into a source atlas.
const Level = preload("../tracks/level.gd")
const Dashboard = preload("../tracks/dashboard.gd")
const ROOT := "res://assets/hd/"
var count := 0
var failed := false

# Reconstruct diagonal contours from matching neighbours. On colour images
# retain the filtered interior. On indexed artwork copy only real palette
# entries, including index zero, so a clear edge stays transparent.
static func render(image: Image, cell: Vector2i, indexed: bool) -> Image:
	var w := image.get_width()
	var h := image.get_height()
	if not indexed:
		image.convert(Image.FORMAT_RGBA8)
	var pixels := image.get_data()
	var colours := pixels.to_int32_array() if not indexed else PackedInt32Array()
	var result := Image.create_empty(w*3,h*3,false,image.get_format())
	for y in range(0,h,cell.y):
		for x in range(0,w,cell.x):
			var part := image.get_region(Rect2i(x,y,cell.x,cell.y))
			if not indexed:
				part.fix_alpha_edges()
			part.resize(cell.x*3,cell.y*3,Image.INTERPOLATE_NEAREST if indexed else Image.INTERPOLATE_LANCZOS)
			result.blit_rect(part,Rect2i(Vector2i.ZERO,part.get_size()),Vector2i(x,y)*3)
	for y in h:
		if y%cell.y==0 or y%cell.y==cell.y-1:
			continue
		for x in range(1,w-1):
			if x%cell.x==0 or x%cell.x==cell.x-1:
				continue
			var i := y*w+x
			var up := pixels[i-w] if indexed else colours[i-w]
			var down := pixels[i+w] if indexed else colours[i+w]
			if up==down:
				continue
			var left := pixels[i-1] if indexed else colours[i-1]
			var right := pixels[i+1] if indexed else colours[i+1]
			if left==right:
				continue
			if up==left:
				result.set_pixel(3*x,3*y,image.get_pixel(x,y-1))
			if up==right:
				result.set_pixel(3*x+2,3*y,image.get_pixel(x,y-1))
			if down==left:
				result.set_pixel(3*x,3*y+2,image.get_pixel(x,y+1))
			if down==right:
				result.set_pixel(3*x+2,3*y+2,image.get_pixel(x,y+1))
	return result

func bake(key: String, image: Image, cell := Vector2i.ZERO, indexed := false, mips := false) -> void:
	if not image or image.is_empty():
		push_error("Missing image: "+key)
		failed = true
		return
	if cell==Vector2i.ZERO:
		cell = image.get_size()
	var output := render(image,cell,indexed)
	if mips:
		output.generate_mipmaps()
	var path := ROOT+key+".res"
	var texture := ImageTexture.create_from_image(output)
	if ResourceSaver.save(texture,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Cannot save "+path)
		failed = true
		return
	count += 1
	print(key," ",image.get_size()," -> ",output.get_size())

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT+"menu")
	# Already drawn at native HD resolution. Do not rescale these SVGs.
	for path in [Dashboard.SHEET,Dashboard.AWARDS]:
		var image := Dashboard.build() if path==Dashboard.SHEET else Dashboard.build_awards()
		if ResourceSaver.save(ImageTexture.create_from_image(image),path,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Cannot save "+path)
			quit(1)
			return
		count += 1
	for folder: String in ["","menu/"]:
		for file in DirAccess.get_files_at("res://assets/"+folder):
			if not file.ends_with(".png"):
				continue
			var key := folder+file.get_basename()
			var image := Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/"+folder+file))!=OK:
				push_error("Cannot decode "+key)
				quit(1)
				return
			var cell := Vector2i.ZERO
			if key in Level.FILES or key in ["splash","soot"]:
				cell = Vector2i(64,64)
			elif key in ["menu/front","menu/courses"]:
				# Pack six pages per column to stay below the 4096 limit.
				cell = Vector2i(320,200)
				var pages := Image.create_empty(960,1200,false,image.get_format())
				for i in image.get_height()/200:
					pages.blit_rect(image,Rect2i(0,200*i,320,200),Vector2i(i/6*320,i%6*200))
				image = pages
			elif key in ["menu/course_maps","menu/Trk_spr"]:
				cell = Vector2i(115,99)
			elif key in ["menu/ratings","menu/bilar"]:
				cell = Vector2i(186,61)
			bake(key,image,cell,false,key in Level.FILES or key in ["cars","menu/Menucar"])
	for course in Level.FILES:
		if course=="germany" and not ResourceLoader.exists("res://geometry/germany_layers.res"):
			continue
		var layers := load("res://geometry/"+course+"_layers.res") as Level.Layers
		bake(course+"_layers",layers.masks,Vector2i(64,64),true)
	for key in ["cones","particles","sparks"]:
		bake(key,load("res://assets/"+key+".res"),Vector2i.ZERO if key=="sparks" else Vector2i(64,64),true)
	var pan := load("res://assets/instruments.res")
	for key in ["masks","laurels","pursuit","results","ceremony"]:
		bake(key,pan.get(key),Vector2i.ZERO,true)
	var records := load("res://assets/menu/records.res")
	bake("notices",records.notices,Vector2i.ZERO,true)
	print("HD textures: ",count)
	quit(1 if failed else 0)
