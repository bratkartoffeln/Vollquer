extends RefCounted
## Signs use Godot’s bundled typeface at conversion time. No system
## fonts, external glyph cache or live Label3D nodes are needed in races.
const M = preload("model.gd")
const S := 64
const COLS := 16

static func texture() -> ImageTexture:
	var image := Image.create(S*COLS,S*16,false,Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = 1989
	var noise := FastNoiseLite.new()
	noise.frequency = 0.073
	for tile in range(M.WINDOW+1):
		for y in S:
			for x in S:
				var fine := random.randf_range(-1,1)
				# Blend opposite samples so stains and grain wrap at tile edges.
				var wave := _repeat(noise,x,y,tile)
				var broad := _repeat(noise,x,y,tile,0.42)
				var v := 0.88+0.018*fine+0.024*wave
				var tint := Color.WHITE
				var brick := (x+y/8%2*8)%16
				match tile:
					M.ASPHALT:
						v = 0.838+0.046*fine+0.043*wave+0.034*broad
						tint = Color(.985,.993,1) if fine<.78 else Color(1,.995,.979)
					M.SETTS,M.STONE:
						var w := 2 if tile==M.SETTS else 1
						var row := y*w/8
						var col := (x*w+(row%2)*8)%16
						var grain := noise.get_noise_2d((x*w-col+row%2*8)%64,row*11)
						v = 0.8+0.105*grain+0.04*fine+0.044*wave
						if col==0 or (w*y)%8==0:
							v *= 0.79+0.08*wave
						elif col==1 or (w*y)%8==1:
							v += 0.035
						tint = Color(1,.99-.034*grain,.97-.08*grain)
					M.BOARDS,M.BARK:
						v = 0.8+0.035*fine+0.093*noise.get_noise_2d(x*0.3,y*3)
						if y%8==0:
							v *= 0.73
						elif y%8==1:
							v += 0.057
						elif x%31==1 and y%8==4:
							v *= 0.48
					M.ROOF:
						var r := brick%8
						v = 0.78+0.082*sin(PI*r/4)+0.025*fine+0.066*wave+0.04*broad
						if y%8==0:
							v *= 0.75
						elif y%8==1:
							v += 0.086
					M.PLASTER:
						var patina := noise.get_noise_2d(x*1.7,y*.63)
						v = .88+.02*fine+.04*wave+.03*patina
						tint = Color(1,.99,.97-.04*patina)
					M.ROCK:
						# Broken bedding, light upper lip and mineral flecks.
						var split := noise.get_noise_2d(x*.9,y*2.7+x*.56+wave*7)
						var seam := absf(split+.28*wave)
						v = .76+.045*fine+.1*wave+.12*split
						if seam<.091:
							v *= .82
						elif seam<.16 and split>0:
							v += .07
						tint = Color(.94-.08*split,.96,1+.07*wave)
					M.PASTURE,M.FOLIAGE,M.STRAW:
						v = 0.806+0.055*fine+0.096*wave+0.065*broad
						tint = Color(1.0+broad*.065,0.99-wave*0.03,0.94-fine*0.037)
						if tile==M.STRAW:
							v += 0.09*sin(PI*y*.625+wave)
					M.GRAVEL:
						v = 0.78+0.107*fine+0.115*wave
					M.WATER,M.FOAM:
						v = .79+.061*wave+.021*fine+.074*broad+.075*pow(absf(sin(y*PI*.3125+x*PI*.0625+wave*4)),14)
						tint = Color(0.9+wave*0.15,0.97,1)
					M.FIELD:
						v = 0.755+0.048*fine+0.076*wave+0.067*sin(x*PI/4+0.3*wave)
					M.STEEL:
						v = 0.8+0.015*fine+0.06*cos(x*PI/4)
					M.GLASS,M.WINDOW:
						v = 0.9-0.038*sin((x+y)*PI/32)+0.012*fine
					M.FABRIC:
						v = 0.85+0.03*fine+0.05*sin(PI*x/8)
				var shade := clampf(snappedf(v,1.0/128),0.18,1)
				image.set_pixel(tile%COLS*S+x,tile/COLS*S+y,Color(tint.r*shade,tint.g*shade,tint.b*shade))
	assert(M.signs.size()<=128)
	for i in M.signs.size():
		_lettering(image,i,M.signs[i])
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func _repeat(noise: FastNoiseLite,x: int,y: int,tile: int,scale:=1.0) -> float:
	var u := smoothstep(0,S,x)
	var v := smoothstep(0,S,y)
	var a := x*scale
	var b := y*scale+tile*137
	var w := S*scale
	return lerpf(lerpf(noise.get_noise_2d(a,b),noise.get_noise_2d(a-w,b),u),
			lerpf(noise.get_noise_2d(a,b-w),noise.get_noise_2d(a-w,b-w),u),v)

static func _lettering(atlas: Image,index: int,text: String) -> void:
	var ts := TextServerManager.get_primary_interface()
	var font := ThemeDB.fallback_font.get_rids()[0]
	const SIZE := Vector2i(24,0)
	var strip := Image.create_empty(32*text.length()+8,40,false,Image.FORMAT_RGBA8)
	var pen := Vector2i(3,29)
	for j in text.length():
		var glyph := ts.font_get_glyph_index(font,SIZE.x,text.unicode_at(j),0)
		var page := ts.font_get_glyph_texture_idx(font,SIZE,glyph)
		var rect := Rect2i(ts.font_get_glyph_uv_rect(font,SIZE,glyph))
		if page>=0 and rect.has_area():
			var source := ts.font_get_texture_image(font,SIZE,page).get_region(rect)
			source.convert(Image.FORMAT_RGBA8)
			var corner := pen+Vector2i(ts.font_get_glyph_offset(font,SIZE,glyph))
			strip.blend_rect(source,Rect2i(Vector2i.ZERO,rect.size),corner)
			strip.blend_rect(source,Rect2i(Vector2i.ZERO,rect.size),corner+Vector2i.RIGHT)
		pen.x += roundi(ts.font_get_glyph_advance(font,SIZE.x,glyph).x)+1
	var line := strip.get_region(strip.get_used_rect())
	line.resize(254,22,Image.INTERPOLATE_LANCZOS)
	atlas.blit_rect(line,Rect2i(0,0,254,22),Vector2i(index%4*256+1,257+index/4*24))
