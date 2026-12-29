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
				var v := 0.88+0.07*fine+0.08*wave
				var tint := Color.WHITE
				var brick := (x+y/8%2*8)%16
				match tile:
					M.ASPHALT:
						v = 0.83+0.15*fine+0.21*wave+0.025*sin(x*0.4)
					M.SETTS,M.STONE:
						var w := 2 if tile==M.SETTS else 1
						var row := y*w/8
						var col := (x*w+(row%2)*8)%16
						var grain := noise.get_noise_2d(x*w-col+row%2*8,row*11)
						v = 0.78+0.30*grain+0.16*fine+0.1*wave
						if col==0 or (w*y)%8==0:
							v *= 0.59
						elif col==1 or (w*y)%8==1:
							v += 0.17
					M.BOARDS,M.BARK:
						v = 0.80+0.11*fine+0.21*noise.get_noise_2d(x*0.3,y*3)+0.06*sin(y*3.1+wave)
						if y%8==0:
							v *= 0.53
						elif y%8==1:
							v += 0.12
						elif x%31==1 and y%8==4:
							v *= 0.48
					M.ROOF:
						var r := brick%8
						v = 0.63+0.36*sin(0.7*r)+0.10*fine+0.1*wave
						if y%8==0:
							v *= 0.55
						elif y%8==1:
							v += 0.22
					M.PASTURE,M.FOLIAGE,M.ROCK,M.STRAW:
						v = 0.75+0.19*fine+0.34*wave+0.18*noise.get_noise_2d(x*2,y*4)
						tint = Color(1.0,0.98-wave*0.05,0.88-fine*0.09)
						if tile==M.ROCK:
							v += 0.14*cos(10*wave+y*0.37+x*0.13)
						if tile==M.STRAW:
							v += 0.09*sin(2*y+wave)
					M.GRAVEL:
						v = 0.77+0.27*fine+0.28*wave
					M.WATER,M.FOAM:
						v = 0.80+0.11*wave+0.07*fine+0.35*pow(absf(sin(y*0.83+x*0.23+wave*3)),18)
						tint = Color(0.9+wave*0.15,0.97,1)
					M.FIELD:
						v = 0.66+0.21*fine+0.16*wave+0.22*sin(x*PI/4+0.3*wave)
					M.STEEL:
						v = 0.78+0.04*fine+0.14*cos(x*PI/4)
					M.GLASS,M.WINDOW:
						v = 0.92-0.18*sin((x+y)*PI/16)+0.03*fine
					M.FABRIC:
						v = 0.85+0.06*fine+0.12*sin(PI*x/8)
				var shade := clampf(snappedf(v,1.0/32),0.18,1)
				image.set_pixel(tile%COLS*S+x,tile/COLS*S+y,Color(tint.r*shade,tint.g*shade,tint.b*shade))
	_spill(image,noise,random)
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

# One spill over the entire 8.9 x 9 m contact patch. Bake foam, bubbles
# and broken reflections here so the tent needs no extra material or pass.
static func _spill(image: Image, noise: FastNoiseLite, random: RandomNumberGenerator) -> void:
	var oak := Color("ad7548").darkened(.28)
	for y in 3*S:
		for x in 2*S:
			var p := Vector2((x+.5)/S-1,(y+.5)/(1.5*S)-1)
			var ripple := noise.get_noise_2d(x,y)
			var edge := p.length()+.13*sin(5*p.x+2*p.y)+.11*sin(8*p.y-2*p.x)+.17*ripple
			var grain := image.get_pixel(M.BOARDS*S+int(x*4.45/3.2)%S,int(y*4/3.2)%S).r
			var colour := oak*grain
			if edge<.97:
				var light := noise.get_noise_2d(x*.44,y*3.1)
				var froth := edge+.10*light+random.randf_range(-.035,.035)
				colour = Color("e77809").lerp(Color("ffcf27"),.55+.45*ripple)*(.78+.27*grain)
				if froth>.83 or random.randf()<.009:
					colour = Color("fff5d5") if froth>.88 else Color("ffd66b")
				elif light>.48:
					colour = Color("ffec94")
				elif froth>.78:
					colour = Color("bc5309")
			elif edge<1.10 and random.randf()<.09:
				colour = Color("ffd473")
			var tile := M.BEER+x/S+2*(y/S)
			image.set_pixel(tile%COLS*S+x%S,tile/COLS*S+y%S,Color(colour,1.0))
