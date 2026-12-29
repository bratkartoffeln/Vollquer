extends RefCounted
## Quantised colour ramps and a compact block alphabet for the 64 px tiles.
## Signs occupy the bottom half. Keep ink outside the edges transparent.
const M = preload("model.gd")
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?&.!-+/:ÄÖÜ<>"
const LETTERS := [
	"7e0909097e","7f49494936","3e41414122","7f4141221c","7f49494941","7f09090901",
	"3e41415172","7f0808087f","00417f4100","204040403f","7f08142241","7f40404040",
	"7f020c027f","7f0204087f","3e4141413e","7f09090906","3e4151215e","7f09192946",
	"2649494932","01017f0101","3f4040403f","1f2040201f","7f2018207f","6314081463",
	"0304780403","6151494543","3e5149453e","00427f4000","6251494946","2241494936",
	"1814127f10","2745454539","3e49494932","0171090503","3649494936","264949493e",
	"0201590906","3649552250","0060600000","00005f0000","0808080808","08083e0808",
	"2010080402","0000360000","7815141578","3845444538","3c4140413c","0814224100","0041221408"]
const S := 64
const COLS := 16

static func texture() -> ImageTexture:
	var image := Image.create(S*COLS,S*8,false,Image.FORMAT_RGBA8)
	var random := RandomNumberGenerator.new()
	random.seed = 1989
	var noise := FastNoiseLite.new()
	noise.frequency = 0.073
	for tile in range(M.WINDOW+1):
		for y in S:
			for x in S:
				var fine := random.randf_range(-1,1)
				var wave := noise.get_noise_2d(x,y+tile*S)
				var v := 0.88+0.018*fine+0.024*wave
				var tint := Color.WHITE
				var brick := (x+y/8%2*8)%16
				match tile:
					M.ASPHALT:
						v = 0.84+0.059*fine+0.046*wave
					M.SETTS,M.STONE:
						var w := 2 if tile==M.SETTS else 1
						var row := y*w/8
						var col := (x*w+(row%2)*8)%16
						var grain := noise.get_noise_2d(x*w-col+row%2*8,row*11)
						v = 0.8+0.105*grain+0.04*fine+0.044*wave
						if col==0 or (w*y)%8==0:
							v *= 0.84+0.04*wave
						elif col==1 or (w*y)%8==1:
							v += 0.048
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
						v = 0.735+0.112*sin(0.7*r)+0.03*fine+0.073*wave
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
						v = 0.8+0.071*fine+0.121*wave
						tint = Color(1.0,0.98-wave*0.05,0.96-fine*0.028)
						if tile==M.STRAW:
							v += 0.09*sin(2*y+wave)
					M.GRAVEL:
						v = 0.78+0.107*fine+0.115*wave
					M.WATER,M.FOAM:
						v = .78+.07*wave+.021*fine+.12*pow(absf(sin(y*.98+x*.19+wave*4)),14)
						tint = Color(0.9+wave*0.15,0.97,1)
					M.FIELD:
						v = 0.755+0.048*fine+0.076*wave+0.067*sin(x*PI/4+0.3*wave)
					M.STEEL:
						v = 0.8+0.015*fine+0.06*cos(x*PI/4)
					M.GLASS,M.WINDOW:
						v = 0.915-0.07*sin((x+y)*PI/16)+0.03*fine
					M.FABRIC:
						v = 0.85+0.03*fine+0.05*sin(PI*x/8)
				var shade := clampf(snappedf(v,1.0/32),0.18,1)
				image.set_pixel(tile%COLS*S+x,tile/COLS*S+y,Color(tint.r*shade,tint.g*shade,tint.b*shade))
	assert(M.signs.size()<=128)
	for i in M.signs.size():
		var text := M.signs[i].to_upper().replace("–","-")
		for x in 256:
			var column := x*(text.length()*6-1)/256
			var index := ALPHABET.find(text[column/6])
			if index<0 or column%6==5:
				continue
			var pixels: int = LETTERS[index].substr(2*(column%6),2).hex_to_int()
			for y in 8:
				if pixels&(1<<y):
					image.set_pixel(i%4*256+x,256+i/4*8+y,Color.WHITE)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
