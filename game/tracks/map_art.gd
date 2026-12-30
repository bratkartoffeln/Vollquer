extends RefCounted
## Vector plates in the same 115 × 99 coordinate system as Minimap.project().
## Draw at 8x once per visited course. The layout is shared with the selector.
const Raster = preload("../classic/lettering.gd")
static var plates := {}

# Solid red enamel with a dark keyline. Draw all branches in one pass so
# junctions don't get a black stripe across the through road.
const ROADS := [
	"M78 47Q63 44 63 38V26Q63 18 55 23Q44 27 32 25C24 18 17 18 18 28Q18 47 35 54Q46 60 53 57Q59 56 61 66Q64 72 56 77L47 85Q36 89 37 77Q36 56 43 41C47 34 55 36 54 46Q53 58 60 56Q64 56 74 34C79 25 83 30 80 37Q87 32 98 39C110 46 98 57 89 52Z M28 23Q24 31 25 46 M97 38L90 52",
	"M77 78Q92 77 90 60L89 40Q88 11 79 14L56 15Q48 15 53 33C54 44 75 28 77 41C79 55 68 58 60 51Q54 44 42 43C15 41 22 22 33 26C49 32 39 48 32 55L25 74Q24 86 35 80Q43 73 56 76Z M63 15Q63 29 73 31Q87 33 89 43 M32 55Q10 63 32 72L43 76",
	"M36 71Q43 64 50 68L64 66Q70 67 69 60V44Q62 34 68 28V20Q68 15 73 16H83Q89 16 86 24Q96 26 88 32Q84 36 87 42C93 53 98 37 87 41L50 58Q42 63 33 54Q22 46 23 56L24 72Q27 79 36 71Z M24 63Q31 61 39 54Q46 49 48 59",
	"M77 50Q73 54 74 71Q77 85 65 83Q52 84 56 74Q58 67 44 69L25 73Q16 74 24 61C32 50 14 48 29 40L42 34Q59 39 57 29C55 23 43 30 55 34L62 39Q60 31 69 32H87Q92 29 87 28Q70 36 71 23V18C71 12 78 12 77 20Z M47 69L56 80 M26 55Q31 54 31 39",
	"M46 29Q49 21 58 20C70 20 40 10 54 9Q62 8 85 18Q92 22 90 33Q80 49 76 31C72 20 65 31 58 45Q56 54 66 56Q75 59 65 69L52 83Q35 91 37 73Q37 68 31 68Q24 64 34 50C40 45 21 32 36 34Q42 40 46 29Z M89 21Q90 31 96 30L90 32 M78 37L75 50Q72 58 65 49L59 44 M29 57Q16 46 37 43",
	"M68 64Q59 69 48 66Q22 75 31 53Q32 47 15 40Q9 40 15 31Q17 29 22 32Q36 29 37 37Q48 34 43 23Q41 18 49 15Q54 14 52 24Q51 31 59 23Q70 26 70 36Q70 41 77 39Q85 38 81 49Q77 62 91 67C104 78 75 81 74 72Q74 68 78 64Q77 56 68 64Z M44 30Q51 23 42 17Q39 9 47 10Q54 10 52 21 M70 32L81 42",
	"M63 69L75 56Q80 48 72 48H49C35 39 33 57 47 45H85Q101 48 88 61L78 69Q71 74 60 54V30C60 24 51 27 54 22L67 20C73 19 60 33 70 33H76C84 33 82 22 76 23H50C36 23 39 8 53 10Q61 10 62 16L64 29Q59 38 61 49Q63 55 53 62L38 77Q33 84 43 85Z M45 70L50 79 M37 48Q37 40 45 45"
]
const BASE := ["548d24","d9a327","207db7","235820","e4ebf0","b9c3cf","19142a"]
const DEEP := ["1b490d","885211","064476","0e3119","8094a6","66717f","070811"]
const LAND := [
	'<path fill="#87613a" d="M75 0L70 20L88 26L81 38L92 48L85 55L72 58L64 77L47 95H115V0Z"/><path d="M5 26Q8 48 32 61L36 89M52 80Q68 67 51 64L45 72" stroke="#146ba8" stroke-width="6" fill="none"/>',
	'<path fill="#93602c" d="M41 14L83 9L63 21L76 23L59 34L48 25ZM36 87L45 67L77 70L88 89Z"/><path d="M58 44Q67 37 71 44T62 51Z" fill="#148eb6"/>',
	'<path d="M-5 36Q14 39 21 25T46 23T54 8L107 3Q84 27 112 32L107 56Q86 40 81 71L57 85Q42 70 24 87L1 62Z" fill="#3ba7d4"/><path d="M4 57Q14 35 37 47L48 51L57 43L63 23L77 25L81 36L100 44L77 53L74 70L60 75L45 73L27 83L12 73Z" fill="#43833e" stroke="#a2e3e7" stroke-width="6" stroke-linejoin="round"/>',
	'<path fill="none" stroke="#1084b5" stroke-width="6" d="M0 81Q40 75 39 70Q39 63 51 61Q65 60 63 74T82 87L93 99"/><path fill="#a87839" d="M16 74L41 58L49 65L63 61L75 84L59 84L49 73Z"/>',
	'<path fill="#faffff" d="M8 54L39 26L48 31L62 8L73 29L96 23L82 48L71 53L48 91L33 66Z"/><path fill="#8597a8" d="M61 10L47 50L54 43L57 58L70 26L62 32ZM91 38L76 69L63 76Z"/>',
	'<path fill="#247d3c" d="M0 42L19 35L38 59L62 66L73 90L14 95Z"/><path fill="#167ba9" d="M31 94Q58 84 67 62L88 88Z"/><path fill="#4a535b" d="M13 44L36 17L46 29L65 14L79 48L59 61L32 53Z"/><path fill="#b3591a" d="M69 66L85 46L101 71L82 84Z"/>',
	'<path stroke="#50407a" stroke-width="3" d="M0 62H110M32 0V99M79 0V99M0 32H115M12 5L102 91"/>'
]
const ANGLE := [-145,0,-38,90,-40,137,-40]

static func details(i: int) -> String:
	var svg := ""
	var rng := RandomNumberGenerator.new()
	rng.seed = 420+i
	for j in 145:
		var x := rng.randi_range(0,115)
		var y := rng.randi_range(0,99)
		svg += '<g transform="translate(%d %d)">' % [x,y]
		match i:
			0,3:
				svg += '<circle r="2.2" fill="#082710" opacity=".34"/><circle cx="-.6" cy="-.9" r="1.6" fill="#86bf45" opacity=".37"/>'
			1,4,5:
				svg += '<path d="M-4 3L0 -3L5 3Z" fill="#332734" opacity=".16"/><path d="M-4 3L0 -3L-1 1Z" fill="#fff" opacity=".55"/>'
			2:
				svg += '<path d="M-2 0Q0 -1 2 0" fill="none" stroke="#ddffff" opacity=".35" stroke-width=".55"/>'
			6:
				svg += '<rect width="4" height="3" fill="#535174"/><path d="M0 0H4" stroke="#7ee0ff" stroke-width=".55"/>'
		svg += '</g>'
	if i==0:
		svg += '<path d="M5 26Q8 48 32 61L36 89M52 80Q68 67 51 64L45 72" stroke="#358bc1" stroke-width="4" fill="none"/>'
		for x in range(78,98,3):
			svg += '<path d="M%d 52l-12 30" stroke="#d3a055" stroke-width="1"/>' % x
	if i==1:
		for point in [Vector2(12,46),Vector2(31,33),Vector2(44,59),Vector2(79,66),Vector2(70,23),Vector2(46,68)]:
			svg += '<g transform="translate(%s %s)"><path d="M-5 2L-3 -3L1 -4L5 0L3 4H-3Z" fill="url(#pin)" stroke="#87470a"/><path d="M-3 0L-1 -2H1" stroke="#fff9c0" fill="none"/></g>' % [point.x,point.y]
	if i==3:
		svg += '<path d="M0 81Q40 75 39 70Q39 63 51 61Q65 60 63 74T82 87L93 99" stroke="#3b9ebd" stroke-width="3" fill="none"/>'
		for point in [Vector2(48,47),Vector2(79,61)]:
			svg += '<g transform="translate(%s %s)"><rect x="-5" y="-5" width="10" height="10" fill="#806329" stroke="#332c17"/><rect x="-3" y="-3" width="6" height="6" fill="#b29652" stroke="#584624"/><rect x="-1" y="-1" width="2" height="2" fill="#ead091"/></g>' % [point.x,point.y]
	if i==6:
		for x in range(10,110,12):
			svg += '<path d="M%d 0v99M0 %dh115" stroke="#c79b26" stroke-width=".9"/>' % [x,x]
	if i==5:
		svg += '<path fill="#572018" stroke="#ff7825" stroke-width="2" d="M71 68L82 56L90 70L84 77Z"/>'
	var buildings := [
		[Vector2(43,17),Vector2(48,31)], [Vector2(52,86),Vector2(69,86)],
		[Vector2(76,21)], [], [Vector2(31,74)], [], []]
	for pos in buildings[i]:
		svg += '<g transform="translate(%s %s)"><rect x="-7" y="-3" width="14" height="6" fill="#59321d" stroke="#382616"/><path d="M-5 -2v4M-2 -2v4M1 -2v4M4 -2v4" stroke="#e9b470" stroke-width="1.4"/></g>' % [pos.x,pos.y]
	return svg

static func germany() -> String:
	var svg := """
	<path d="M2 32L19 12L33 23L46 5L67 25L81 8L112 28V0H0Z" fill="#728482"/>
	<path d="M33 21L46 5L57 16L48 13L44 16L42 13ZM74 16L81 8L93 17L81 13Z" fill="#f3f5e6"/>
	<path d="M63 48Q65 39 70 42Q74 45 73 53L68 57Q61 57 63 48Z" fill="#3996b8" stroke="#9cd7ca" stroke-width="1.3"/>
	<path d="M65 47Q55 50 51 59M65 44Q65 38 68 35L70 30" fill="none" stroke="#3996b8" stroke-width="2.7"/>
	<path d="M66 46h4M64 49h5M68 52h3" stroke="#bce6f6" stroke-width=".6"/>
	<path d="M91 62Q88 50 84 50L76 50Q74 54 75 60L79 62L80 67L87 65Z" fill="#318ca9" stroke="#9cd7ca" stroke-width="1"/>
	<ellipse cx="83.5" cy="59.5" rx="1.9" ry="1" fill="#85b842" stroke="#edd593" stroke-width=".4"/>
	<path d="M77 57L80 52V57ZM81 53L83 57H81Z" fill="#fff5ce"/>
	<path d="M76.5 57.4H84L82 58.8H78Z" fill="#9c4725"/>
	<path d="M84 55h2M79 60h2M82 63h4" stroke="#bce6f6" stroke-width=".6"/>
	<path d="M16 69.5H48L66 72H106" fill="none" stroke="#6b6d6a" stroke-width="6"/>
	<path d="M16 69.5H48L66 72H106" fill="none" stroke="#f8eaca" stroke-width=".65"/>
	"""
	var rng := RandomNumberGenerator.new()
	rng.seed = 427
	for i in 94:
		var x := rng.randi_range(10,98)
		var y := rng.randi_range(12,39 if x>33 else 68)
		svg += '<g transform="translate(%d %d)"><path fill="#185036" d="M-3 3L0-4L3 3Z"/><path fill="#4a8f3d" d="M-3 2L0-4V1Z"/></g>' % [x,y]
	svg += """
	<g transform="translate(78 16)" stroke="#4c3826" stroke-width=".55">
	<path d="M-8 9V-1H-4V3H-2V-5H3V3H5V-1H9V9Z" fill="#f8e6ae"/>
	<path d="M-9-1L-6-6L-3-1ZM-3-5L0-10L4-5ZM4-1L7-6L10-1Z" fill="#cb4321"/>
	<path d="M-6 2V4M0-3V0M7 2V4M-1 9V6Q0 3 2 6V9Z" fill="#482414"/>
	</g>
	<g transform="translate(52 61)" stroke-width=".8" fill="none">
	<circle r="5.6" stroke="#19314e" fill="#6ba6c8"/>
	<path d="M-5 0H5M0-5V5M-4-4L4 4M-4 4L4-4" stroke="#f2d658"/>
	<path d="M-3 7L0 0L3 7" stroke="#762518" stroke-width="1.6"/>
	<circle r="5" stroke="#e8e5cb"/>
	</g>
	<g transform="translate(59 62) scale(.7)" stroke="#61261f" stroke-width=".6">
	<path d="M0 5V-2L3-6L6-2V5Z" fill="#fbdd9a"/>
	<path d="M6 5H15V-2H6Z" fill="#a75230"/>
	<path d="M3-6H12L16-2H6Z" fill="#cb4321"/>
	<path d="M1 5V0H5V5Z" fill="#61261f"/>
	</g>
	"""
	return svg

static func plate(i: int, start: Vector2) -> Texture2D:
	if plates.has(i):
		return plates[i]
	# Tokyo has tightly spaced parallel lanes downtown.
	var strokes := [4.1,2.7,1.55] if i==6 else [5.2,3.5,2.0]
	var svg := layout(BASE[i],DEEP[i],LAND[i]+details(i),ROADS[i],strokes,start,ANGLE[i])
	plates[i] = Raster.raster(svg,115,99)
	return plates[i]

static func layout(base: String, deep: String, land: String, roads: String, strokes: Array,
		start: Vector2, angle: float) -> String:
	var svg := """
	<defs>
	<linearGradient id="rim" x2=".28" y2="1"><stop stop-color="#fff"/><stop offset=".27" stop-color="#98a5b1"/><stop offset=".44" stop-color="#fff"/><stop offset=".55" stop-color="#524539"/><stop offset=".85" stop-color="#fff"/><stop offset="1" stop-color="#9d948d"/></linearGradient>
	<radialGradient id="ground"><stop stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient>
	<radialGradient id="pin" cx=".32" cy=".2" r=".8"><stop stop-color="#fffeb1"/><stop offset=".45" stop-color="#ffe60a"/><stop offset="1" stop-color="#d58200"/></radialGradient>
	<clipPath id="face"><ellipse cx="57.5" cy="48" rx="53" ry="43.5"/></clipPath>
	</defs>
	<ellipse cx="57.5" cy="51" rx="56" ry="47" fill="#472d1c" stroke="#170e0a"/>
	<g clip-path="url(#face)">
	<rect width="115" height="99" fill="url(#ground)"/>
	""" % [base,deep]
	svg += land
	svg += '<g fill="none" stroke-linecap="round" stroke-linejoin="round">'
	for line in [["260e0a",strokes[0]],["930800",strokes[1]],["ef2016",strokes[2]]]:
		svg += '<path d="%s" stroke="#%s" stroke-width="%s"/>' % [roads,line[0],line[1]]
	svg += '</g><g transform="translate(%s %s) rotate(%s)">' % [start.x,start.y,angle]
	svg += """
	<circle r="5.8" fill="url(#pin)" stroke="#180e05" stroke-width="1.2"/>
	<path d="M-4 -1H0V-3L4 0L0 3V1H-4Z" fill="#261505"/>
	</g></g>
	<ellipse cx="57.5" cy="48" rx="54.5" ry="45" fill="none" stroke="#1b1512" stroke-width="5.5"/>
	<ellipse cx="57.5" cy="48" rx="54.5" ry="45" fill="none" stroke="url(#rim)" stroke-width="3.8"/>
	<ellipse cx="57.5" cy="48" rx="54.5" ry="45" fill="none" stroke="#322a28" stroke-width=".85"/>
	"""
	return svg
