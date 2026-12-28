extends Control
# Pollen Post. All illustrations consist of vectors, rendered by Godot.

const TAU8 = TAU / 8.0
const INK = Color("422b2a")
const SKY_INK = Color("214356")
const CREAM = Color("fff3cf")
const MINT = Color("157769")
const GOLD = Color("ffbe46")
const BLOOMS = [
	[Color("a63c39"),Color("ed564e"),Color("ff8a6d")],
	[Color("464287"),Color("8572cf"),Color("c5adfe")],
	[Color("174f85"),Color("4289d4"),Color("8cd8ff")],
	[Color("a03660"),Color("ec6296"),Color("ffa2cd")]]
const ZERO = Vector2.ZERO
var body_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont
var cn := true

func setup_fonts():
	body_font = SystemFont.new()
	body_font.font_names = PackedStringArray(["Microsoft YaHei UI", "PingFang SC", "Noto Sans CJK SC", "WenQuanYi Micro Hei", "Segoe UI", "DejaVu Sans"])
	bold_font = SystemFont.new()
	bold_font.font_names = body_font.font_names
	bold_font.font_weight = 800
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["Consolas","Menlo","DejaVu Sans Mono","Courier New"])
	mono_font.font_weight = 700
	if not supports_zh():
		cn = false

func supports_zh() -> bool:
	return body_font.has_char("蜜".unicode_at(0)) and bold_font.has_char("邮".unicode_at(0))

func lang(zh: String, en: String) -> String:
	return zh if cn else en

func txt(p: Vector2, s: String, px: int, color=INK, heavy=true, align=0, width=-1.0, mono=false):
	var font = mono_font if mono else (bold_font if heavy else body_font)
	var actual = px
	while width > 0 and actual>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x > width:
		actual -= 1
	draw_string(font,p,s,align,width,actual,color)

func middle(at: Vector2, s: String, px: int, color=INK, width=105.0, mono=false):
	txt(at - Vector2(width/2,0),s,px,color,true,HORIZONTAL_ALIGNMENT_CENTER,width,mono)

func line(a: Vector2, b: Vector2, col: Color, w=2.0):
	draw_line(a,b,col,w,true)

func stroke(points: Array, col: Color, w=2.0):
	draw_polyline(PackedVector2Array(points),col,w,true)

func poly(points: Array, col: Color):
	draw_colored_polygon(PackedVector2Array(points),col)

func dot(p: Vector2, r: float, col: Color):
	draw_circle(p,r,col,true,-1,true)

func ring(p: Vector2, r: float, col: Color, w=2.0, a=0.0, b=TAU):
	draw_arc(p,r,a,b,40,col,w,true)

func oval(p: Vector2, x: float, y: float, col: Color, angle=0.0):
	var pts = PackedVector2Array()
	for i in range(28):
		var t = TAU*i/28.0
		pts.append(p + Vector2(cos(t)*x,sin(t)*y).rotated(angle))
	draw_colored_polygon(pts,col)
	pts.append(pts[0])
	draw_polyline(pts,col,1.0,true)

func rect(p: Vector2, size_: Vector2, rad: int, col: Color, border=Color.TRANSPARENT, thick=0):
	var s = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(rad)
	s.border_color = border
	s.set_border_width_all(thick)
	s.corner_detail = 9
	draw_style_box(s,Rect2(p,size_))

func kink(p: Vector2, scale_: float, col: Color):
	poly([p+Vector2(0,-1)*scale_,p+Vector2(.29,-.23)*scale_,p+Vector2(.84,0)*scale_,p+Vector2(.26,.26)*scale_,p+Vector2(0,1)*scale_,p+Vector2(-.23,.29)*scale_,p+Vector2(-.84,0)*scale_,p+Vector2(-.29,-.25)*scale_],col)

func sprig(p: Vector2, angle: float, length: float, color: Color):
	var axis = Vector2.from_angle(angle)
	var end = p+axis*length
	var side = axis.orthogonal()*length*.28
	poly([p,p.lerp(end,.38)+side,p.lerp(end,.77)+side*.61,end,p.lerp(end,.66)-side*.75,p.lerp(end,.28)-side*.82],color)
	line(p,p.lerp(end,.76),color.darkened(.21),1.5)

func envelope(p: Vector2, scale_: float):
	var box = Vector2(34,23)*scale_
	rect(p-box/2,box,3,Color("fff3cd"),INK,2)
	stroke([p-box*.46,p+Vector2(0,3)*scale_,p+Vector2(box.x,-box.y)*.46],Color("995245"),maxf(1.2,scale_*1.8))
	dot(p+Vector2(0,2)*scale_,3.5*scale_,Color("cf4335"))

func bee(p: Vector2, scale_: float, smile=true):
	draw_set_transform(p,0,Vector2.ONE*scale_)
	oval(Vector2(0,34),35,8,Color("36241455"))
	# Paired wings, edged like cut paper.
	for side in [-1,1]:
		var wing = Vector2(side*25,-4)
		oval(wing,21,13,Color("3c625d"),-side*.58)
		oval(wing,18.5,10.5,Color("fffef0"),-side*.58)
		oval(wing+Vector2(0,3),16,6,Color("b8e6e2"),-side*.58)
		line(wing,wing+Vector2(9*side,-7),Color("9bc9cb"),1.5)
		line(Vector2(side*9,-23),Vector2(side*18,-39),INK,3)
		dot(Vector2(side*18,-39),4,INK)
		dot(Vector2(side*17,-40),1.2,CREAM)
		oval(Vector2(side*12,30),6,4,INK)
	# Body, belt and two straps.
	oval(Vector2(0,11),23,22,INK)
	oval(Vector2(0,10),20,20,GOLD)
	oval(Vector2(0,16),21,10,INK)
	oval(Vector2(0,10),21,8,GOLD)
	oval(Vector2(0,-4),28,25,INK)
	oval(Vector2(0,-4),25,22,Color("f69a2c"))
	oval(Vector2(-1,-7),23.5,19.5,Color("ffcf4e"))
	for i in [-1,1]:
		oval(Vector2(i*15,3),5,3,Color("f48355"))
		if smile:
			oval(Vector2(i*10,-4),3.7,5.5,INK)
			dot(Vector2(i*10+1.2,-5.5),1.3,Color.WHITE)
		else:
			line(Vector2(i*14,-5),Vector2(i*7,-3),INK,2.9)
	if smile: ring(Vector2(0,1),4,INK,2.3,.12,PI-.12)
	else: ring(Vector2(0,7),4,INK,2.3,PI+.12,TAU-.12)
	# Postal cap and insignia.
	oval(Vector2(-3,-26),22,11,INK,-.14)
	oval(Vector2(-3,-26),19.3,8.5,SKY_INK,-.14)
	oval(Vector2(-7,-30),10,2,Color("568396"),-.14)
	oval(Vector2(4,-19),23,5.7,INK,-.09)
	oval(Vector2(5,-20),20,3.5,Color("396477"),-.09)
	dot(Vector2(1,-25),5,INK)
	dot(Vector2(1,-25),3.6,GOLD)
	kink(Vector2(1,-25),2.8,CREAM)
	line(Vector2(-16,14),Vector2(12,26),Color("99512c"),4)
	envelope(Vector2(13,22),.75)
	for side in [-1,1]: dot(Vector2(side*21,17),4.2,INK)
	draw_set_transform(ZERO)

func bloom(p: Vector2, number: int, scale_: float, used=false, next=false):
	draw_set_transform(p,0,Vector2.ONE*scale_)
	var shade = BLOOMS[number-1]
	if used: shade = [Color("53794e"),Color("8fb969"),Color("bcda86")]
	oval(Vector2(0,32),33,9,Color("45301e54"))
	sprig(Vector2(17,11),.5,29,Color("3a8356"))
	sprig(Vector2(-14,12),2.53,29,Color("5a9350"))
	if next:
		for k in range(16):
			ring(ZERO,44,Color("fffdad"),3.5,k*PI/8.0,k*PI/8.0+.23)
	for k in range(8):
		var dir = Vector2.from_angle(TAU8*k+PI/8)
		dot(dir*23+Vector2(0,2),15.7,shade[0])
	for k in range(8):
		var dir = Vector2.from_angle(TAU8*k+PI/8)
		dot(dir*23-Vector2(0,1),13.6,shade[1])
		dot(dir*26-Vector2(1,5),6.8,shade[2])
		dot(dir*28-Vector2(2.5,7),2.2,Color("ffecc992"))
	dot(Vector2(0,1),22,shade[0])
	dot(Vector2(0,-1),19.6,Color("ffc559"))
	dot(Vector2(0,-3.5),17.5,Color("fff1b6"))
	if used:
		stroke([Vector2(-9,-2),Vector2(-3,4),Vector2(10,-9)],Color("247461"),5)
	else:
		middle(Vector2(0,7),str(number),27,INK,40)
	if next:
		kink(Vector2(-30,-30),9,Color("fffbc3"))
		kink(Vector2(35,24),6,Color.WHITE)
	draw_set_transform(ZERO)

func stump(p: Vector2, alt: int):
	draw_set_transform(p)
	oval(Vector2(0,33),43,11,Color("3f2e1f50"))
	for i in [-1,1]:
		sprig(Vector2(i*29,11),.77 if i==1 else 2.56,24,Color("477c46"))
		sprig(Vector2(i*23,16),1.36 if i==1 else 2.0,24,Color("71933d"))
	var rim = Color("633826")
	poly([Vector2(-34,-16),Vector2(34,-16),Vector2(36,17),Vector2(42,27),Vector2(26,27),Vector2(24,35),Vector2(-22,35),Vector2(-38,28),Vector2(-34,8)],rim)
	oval(Vector2(0,20),35,17,rim)
	rect(Vector2(-32,-15),Vector2(64,45),10,Color("9b532b"))
	oval(Vector2(0,17),32,16,Color("9b532b"))
	for i in range(-3,4):
		var x = i*9.1
		var y = 31-abs(i)*2.8
		poly([Vector2(x-3,-9),Vector2(x+4,-9),Vector2(x+1,y-3),Vector2(x-2,y)],Color("ba6d34") if i%2 else Color("7d4325"))
		line(Vector2(x-3,11),Vector2(x-4,y-4),rim,1.7)
	oval(Vector2(0,-9),36,23,rim)
	oval(Vector2(0,-10),33,20,Color("98502b"))
	oval(Vector2(0,-12),29,17,Color("efb468"))
	oval(Vector2(0,-12),24,14,Color("c78345"))
	oval(Vector2(0,-12),21,11.9,Color("f8c57c"))
	oval(Vector2(-1,-12),15.5,8.2,Color("cb8845"))
	oval(Vector2(-1,-12),12.5,6.3,Color("f5bc72"))
	oval(Vector2(-2,-12),5,3,Color("cf8544"))
	stroke([Vector2(19,-26),Vector2(14,-18),Vector2(18,-17),Vector2(9,-13)],Color("8b552e"),1.8)
	var side = 1 if alt%2 else -1
	for t in range(3):
		var at = Vector2(side*(23+t*4),-25+t*5)
		dot(at,7,Color("486b3b"))
		dot(at-Vector2(0,2),5.5,Color("849e46"))
		dot(at-Vector2(0,4),3,Color("afbe62"))
	if alt%3 != 1:
		var at = Vector2(-side*28,20)
		oval(at+Vector2(0,4),4.4,9,Color("fff1c1"))
		oval(at-Vector2(0,4),11,8,Color("9a3a29"))
		oval(at-Vector2(0,6),9.5,7,Color("e55538"))
		dot(at+Vector2(3,-7),2.3,CREAM)
		dot(at+Vector2(-5,-5),1.8,CREAM)
	draw_set_transform(ZERO)

func hive(p: Vector2, scale_: float, ready: bool):
	draw_set_transform(p,0,Vector2.ONE*scale_)
	oval(Vector2(0,34),40,9,Color("38222e57"))
	for s in [-1,1]:
		sprig(Vector2(23*s,29),-.45 if s == 1 else -2.64,24,Color("457d4e"))
	rect(Vector2(-32,24),Vector2(64,12),5,INK)
	for i in range(4):
		var w = 34 - i*i
		rect(Vector2(-w,13-12*i),Vector2(w*2,17),8,Color("f0a12a"),Color("7b4427"),2)
		rect(Vector2(-w+4,15-12*i),Vector2(w*2-9,7),4,Color("ffce4c"))
	line(Vector2(16,-18),Vector2(16,-43),INK,3)
	poly([Vector2(16,-43),Vector2(40,-43),Vector2(34,-36),Vector2(40,-30),Vector2(16,-30)],Color("d94039"))
	poly([Vector2(-40,-14),Vector2(-19,-36),Vector2(17,-36),Vector2(40,-14),Vector2(35,-8),Vector2(-35,-8)],INK)
	poly([Vector2(-35,-14),Vector2(-17,-33),Vector2(15,-33),Vector2(35,-14),Vector2(31,-11),Vector2(-31,-11)],Color("255c62"))
	line(Vector2(-29,-15),Vector2(29,-15),Color("60978a"),2)
	rect(Vector2(-19,-3),Vector2(38,34),12,INK)
	envelope(Vector2(0,13),.9)
	if ready:
		for k in range(14): ring(ZERO,45,Color("fff9bf"),3,k*TAU/14,k*TAU/14+.29)
		kink(Vector2(-33,-34),10,Color("ffffd4"))
		kink(Vector2(38,19),7,Color("fffdfa"))
	draw_set_transform(ZERO)

func arrow(p: Vector2, direction: Vector2, size_: float, col: Color):
	var edge = direction.orthogonal()
	line(p-direction*size_,p+direction*(size_*.87),col,size_*.34)
	stroke([p+(direction*.17+edge*.78)*size_,p+direction*size_,p+(direction*.17-edge*.78)*size_],col,size_*.34)

func vane(p: Vector2, direction: Vector2):
	oval(p+Vector2(0,24),36,11,Color("3b2c1e42"))
	draw_set_transform(p,direction.angle())
	var silhouette = [Vector2(-34,0),Vector2(-29,-15),Vector2(-17,-26),Vector2(2,-30),Vector2(23,-21),Vector2(42,0),Vector2(23,21),Vector2(2,30),Vector2(-17,26),Vector2(-29,15)]
	poly(silhouette,Color("208d78"))
	poly([Vector2(-33,0),Vector2(-27,-13),Vector2(-16,-24),Vector2(1,-28),Vector2(23,-19),Vector2(39,0)],Color("3bb69a"))
	silhouette.append(silhouette[0])
	stroke(silhouette,Color("1b6356"),3)
	for y in [-1,1]:
		line(Vector2(-27,0),Vector2(-12,18*y),Color("81ce9d"),2)
		line(Vector2(-11,0),Vector2(2,21*y),Color("81ce9d"),2)
	arrow(Vector2(1,0),Vector2.RIGHT,19,Color("fcffcb"))
	draw_set_transform(ZERO)
