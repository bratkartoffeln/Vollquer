extends RefCounted
## Windows 0x469570, 0x469580 and 0x446220. The game uses 15 bits
## for integer choices and masks off one more bit for fractions.
var seed: int:
	set(value):
		seed = value & 0xffffffff

func _init(initial := randi()) -> void:
	seed = initial

func draw() -> int:
	seed = 214013*seed+2531011
	return (seed>>16)&0x7fff

func sample() -> float:
	return (draw()&0x3fff)/16384.0

func fixed(start: float, span: float) -> int:
	return int((start+span*sample())*1024)

# 0x414f5f takes the signed low word of the first driver's map X.
static func grid_seed(x: float) -> int:
	var word := int(25600+x/0.045)&0xffff
	return word-65536 if word>=32768 else word
