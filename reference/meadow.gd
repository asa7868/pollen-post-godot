extends "res://art.gd"

const START = Vector2(77,126)
const CELL = 106
const FIELD = Rect2(77,126,742,636)
const COMPASS = {"L":Vector2.LEFT, "R":Vector2.RIGHT, "D":Vector2.DOWN, "U":Vector2.UP}
const LEAVES = {">":Vector2.RIGHT,"<":Vector2.LEFT,"^":Vector2.UP,"v":Vector2.DOWN}
const HEADS = [0,8,12,16]
const CHAPTER_KEYS = ["meadow","pass","summit"]
const TURNS = [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]

func chapter(i: int) -> int:
	return 0 if i<8 else (1 if i<12 else 2)

func chapter_title(i: int) -> String:
	return lang(["基础","进阶","大师"][i],["Meadow","Advanced","Master"][i])

func chapter_tab(i: int) -> Rect2:
	return Rect2(409+i*146,30,138,47)

func spot(i: int) -> Vector2:
	var c = chapter(i)
	return Vector2(1015+(i-HEADS[c]-(HEADS[c+1]-HEADS[c]-1)*0.5)*(38 if c==0 else 67),54)

func center(tile: Vector2i) -> Vector2:
	return START + Vector2(tile)*CELL + Vector2.ONE*(CELL*.5)

func grove(at: Vector2, z: float, tint: Color):
	var width = z*.35
	poly([at+Vector2(-width,0),at-Vector2(0,z),at+Vector2(width,0)],tint)
	poly([at+Vector2(-width*.84,-z*.26),at-Vector2(0,z*1.09),at+Vector2(width*.84,-z*.26)],tint)
	poly([at+Vector2(-width*.6,-z*.54),at-Vector2(0,z*1.16),at+Vector2(width*.61,-z*.54)],tint)

func cloud(p: Vector2, sc: float, tint: Color):
	draw_set_transform(p,0,Vector2.ONE*sc)
	for blob in [[-43,0,35,7],[-20,-5,20,12],[10,-12,29,20],[43,-6,20,10],[57,0,39,7],[0,2,57,6]]:
		oval(Vector2(blob[0],blob[1]),blob[2],blob[3],tint)
	draw_set_transform(ZERO)

func landscape(index: int):
	var rng = RandomNumberGenerator.new()
	rng.seed = 15010
	var season = minf(index/7.0,1)
	var sky = Color("91d6c6").lerp(Color("de91aa"),season)
	var horizon = Color("ffcf81").lerp(Color("ffa25d"),season)
	if index>=8:
		sky = Color("7ab7df") if index<12 else Color("263557")
		horizon = Color("fef4ca") if index<12 else Color("957da6")
	for y in range(0,440,4):
		var c = sky.lerp(horizon,clampf(y/318.0,0,1))
		draw_rect(Rect2(0,y,1360,4),c)
	var sun = Vector2(1140-92*season,106+29*season)
	for r in [121,92,77,62]:
		dot(sun,r,Color("fff1b34f"))
	dot(sun,57,Color("fff7bf"))
	if index>=12:
		dot(sun+Vector2(16,-16),54,Color("615f89"))
		for k in range(58):
			kink(Vector2(rng.randf_range(3,1355),rng.randf_range(4,230)),rng.randf_range(1,4),Color("fff9bc"))
	if index<12: cloud(Vector2(118,75),1.3,Color("fff2c8"))
	cloud(Vector2(810,100),1.2,Color("ffefbf"))
	cloud(Vector2(1297,92),.85,Color("fff4d9"))
	if index<12: cloud(Vector2(976,51),.64,Color("ffefcf"))
	for j in range(3):
		var pts = [Vector2(-10,850)]
		var colors = [Color("88b988"),Color("538f75"),Color("397263")]
		for x in range(-10,1371,10):
			var y = 231 + 80*j + 41*sin(x*.019+j) + 67*cos(x*.004-j)
			pts.append(Vector2(x,y))
		pts.append(Vector2(1370,850))
		var hill = colors[j].lerp(Color("ac6363"),season*.55)
		if index>=8: hill = colors[j].lerp(Color("5872ac") if index<12 else Color("393359"),.68)
		poly(pts,hill)
	for side in [0,1]:
		for i in range(8):
			var x = i * 18 if side==0 else 1360-18*i
			var h = rng.randf_range(95,184)
			grove(Vector2(x,392),h,Color("427d67"))
	for i in range(37):
		var base = Vector2(i*39,654)
		grove(base,rng.randf_range(162,327),Color("235857") if i%2 else Color("2a6458"))
	draw_rect(Rect2(0,616,1360,204),Color("174d49"))
	for i in range(27):
		var x = i*53
		dot(Vector2(x,673),rng.randf_range(70,112),Color("174d49"))
	for side in [-1,1]:
		for i in range(12):
			var p = Vector2(0 if side == -1 else 1360,425+i*32)
			var angle = -.64 if side == -1 else PI+.64
			var col = [Color("8fbb57"),Color("619651"),Color("267966")][i%3]
			sprig(p,angle+rng.randf_range(-.38,.38),rng.randf_range(40,82),col)
			if i%4 == 0:
				for j in range(3):
					var q = p+Vector2(-side*(35+j*4),-28+j*6)
					dot(q,5,Color("e77f45"))
					dot(q+Vector2(-1,-1),2,Color("ffe699"))
	for i in range(62):
		var p = Vector2(rng.randf_range(0,1360),rng.randf_range(110,776))
		kink(p,rng.randf_range(2,5),Color("fff3b7a6"))

func masthead(index: int, marks: Dictionary = {}, unlocked: Dictionary = {}, hover: String = ""):
	# A perforated postal seal and a printed travel ledger.
	dot(Vector2(95,55),38,Color("ead395"))
	dot(Vector2(95,52),36,CREAM)
	ring(Vector2(95,52),31,Color("cc5936"),2)
	for k in range(22): ring(Vector2(95,52),34,Color("bb452f"),2,k*TAU/22,k*TAU/22+.12)
	bee(Vector2(95,54),.64)
	var ink = CREAM if index>=12 else SKY_INK
	if cn:
		txt(Vector2(149,60),"蜜野邮差",42,ink)
		txt(Vector2(151,82),"P O L L E N   P O S T",17,ink,true,0,-1,true)
	else:
		txt(Vector2(145,68),"Pollen Post",44,ink,true,0,256)
	var c = chapter(index)
	for j in range(3):
		var tab = chapter_tab(j)
		var color = [MINT,Color("236298"),Color("763b50")][j]
		var edge = Color("482e30") if j==2 else SKY_INK
		var base = color if j==c else (GOLD if hover==CHAPTER_KEYS[j] else CREAM)
		rect(tab.position+Vector2(0,4),tab.size,15,edge)
		rect(tab.position,tab.size,15,base,edge,2)
		var p = tab.position+Vector2(22,23)
		dot(p,13,GOLD if c==j else color)
		middle(p+Vector2(0,6),str(j+1),18,INK if c==j else CREAM,21,true)
		middle(tab.position+Vector2(85,31),chapter_title(j),21 if cn else 17,CREAM if j==c else color,94)
	line(spot(HEADS[c]),spot(HEADS[c+1]-1),Color("567279"),4)
	for k in range(HEADS[c],HEADS[c+1]):
		var p = spot(k)
		var active = k == index
		var r = 18 if active or hover=="route_"+str(k) else (16 if unlocked.has(k) or marks.has(k) else 14)
		dot(p+Vector2(0,3),r,Color("48564666"))
		dot(p,r,SKY_INK if active else (CREAM if unlocked.has(k) else Color("dae1d5")))
		ring(p,r-2,GOLD if active else (MINT if unlocked.has(k) else Color("94a59c")),1.5)
		middle(p+Vector2(0,6),str(k+1),18 if active else 16,GOLD if active else SKY_INK,28,true)
		if marks.has(k):
			var seal = p+Vector2(0,17)
			dot(seal,8,Color("654027") if marks[k]==2 else MINT)
			if marks[k]==2: kink(seal,6,GOLD)
			else: stroke([seal+Vector2(-4,0),seal+Vector2(-1,3),seal+Vector2(4,-3)],CREAM,2)

func board_base(index: int):
	rect(Vector2(52,110),Vector2(792,679),30,Color("162c325c"))
	rect(Vector2(53,106),Vector2(790,678),26,Color("512e27"))
	rect(Vector2(54,100),Vector2(788,678),26,Color("95532f"),Color("573023"),4)
	rect(Vector2(60,105),Vector2(776,667),20,Color("e8a156"),Color("ffc776"),3)
	rect(Vector2(69,118),Vector2(758,652),15,Color("745132"))
	for x in [67,828]:
		for y in [114,764]:
			dot(Vector2(x,y),5.5,Color("784a2e"))
			dot(Vector2(x,y-1),4,Color("ffd784"))
			line(Vector2(x-2,y+1),Vector2(x+2,y-3),Color("bc7840"),1.8)
	var rng = RandomNumberGenerator.new()
	rng.seed = index*177+51
	for y in range(6):
		for x in range(7):
			var p = center(Vector2i(x,y))
			var light = (x+y)%2 == 0
			var ground = Color("e9dc8a") if light else Color("d6d478")
			ground = ground.lerp(Color("ffc56e") if light else Color("e8b463"),minf(index/8.0,1.0))
			var shell = Color("b59854") if light else Color("9e9446")
			if index>=8:
				ground = Color("c1e3cd") if light else Color("a4d0c5")
				shell = Color("558888")
			if index>=12:
				ground = Color("c6c5de") if light else Color("abb6d4")
				shell = Color("616683")
			rect(p-Vector2(52,52),Vector2(104,105),9,shell)
			rect(p-Vector2(52,52),Vector2(104,101),9,ground.lightened(.23))
			rect(p-Vector2(52,49),Vector2(104,98),9,ground)
			for k in range(10):
				var where = p+Vector2(rng.randf_range(-46,46),rng.randf_range(-42,42))
				oval(where,rng.randf_range(.8,2.2),.9,Color("8d77213d") if k%2 else Color("fffbd366"))
			var tuft = p+Vector2(-33 if x%2 else 32,28 if y%2 else -27)
			for i in range(-1,2):
				oval(tuft+Vector2(i*5,abs(i)*2),1.7,4.5,Color("9ca944"),.51*i)
			if rng.randf() < .33:
				var seed = p + Vector2(-tuft.x+p.x, p.y-tuft.y)
				for n in range(5):
					dot(seed+Vector2.from_angle(n*TAU/5)*3.5,2.6,Color("fff8c8"))
				dot(seed,2.4,Color("dc9636"))

func things(rows: Array, at: Vector2i, collected: int, needed: int):
	for y in range(6):
		for x in range(7):
			var cell = Vector2i(x,y)
			var p = center(cell)
			var tile = rows[y][x]
			var occupied = cell == at
			match tile:
				"#": stump(p,x+2*y)
				"H":
					hive(p+Vector2(28,-28) if occupied else p,.48 if occupied else 1.05, collected==needed)
				"1","2","3","4":
					var numb = int(tile)
					bloom(p+Vector2(27,-26) if occupied else p,numb,.46 if occupied else (.72 if numb<=collected else 1.01),numb<=collected,numb==collected+1)
				"<",">","^","v":
					if occupied:
						draw_set_transform(p+Vector2(27,-26),0,Vector2.ONE*.55)
						vane_small(LEAVES[tile])
						draw_set_transform(ZERO)
					else: vane(p,LEAVES[tile])
				"O":
					post_gate(p,occupied)
				"a","b","c","d":
					clock_leaf(p+Vector2(27,-26) if occupied else p,TURNS[("abcd".find(tile)+collected)%4],.57 if occupied else 1.0)
	# When on a special cell, leave its upper-right corner readable.
	if rows[at.y][at.x] in "1234Habcd<>^vO":
		bee(center(at)+Vector2(-11,11),.83)
	else:
		bee(center(at),1.01)

func vane_small(d: Vector2):
	dot(ZERO,32,Color("125f57"))
	dot(ZERO,29,MINT)
	arrow(ZERO,d,20,CREAM)

func post_gate(p: Vector2, held: bool):
	oval(p+Vector2(0,36),40,9,Color("24374940"))
	var edge = Color("15375f")
	dot(p,42,edge)
	dot(p,39,Color("3478bb"))
	ring(p,36,Color("95e7ef"),2)
	for i in range(12):
		var a = TAU*i/12
		ring(p,32,GOLD if i%3==0 else CREAM,4,a+.08,a+.34)
	dot(p,27,Color("173568"))
	ring(p,25,Color("51ced9"),2)
	for i in range(3):
		ring(p,19-i*4,Color("68dded"),2,i*1.2,PI+i*1.2)
	if not held: envelope(p,.81)
	for sign_ in [-1,1]:
		var top = p+Vector2(30*sign_,-28)
		dot(top,8,edge)
		kink(top,7,Color("fff398"))

func clock_leaf(p: Vector2, d: Vector2, s: float):
	draw_set_transform(p,0,Vector2.ONE*s)
	var outline = Color("733822")
	oval(Vector2(0,29),37,12,Color("56372e42"))
	for i in range(8):
		var a = TAU*i/8
		var spoke = Vector2.from_angle(a)
		line(spoke*26,spoke*41,outline,12)
		line(spoke*26,spoke*39,Color("eb9631"),8)
	dot(ZERO,36,outline)
	dot(ZERO,33,Color("ffbd45"))
	dot(ZERO,28,Color("cc5420"))
	ring(ZERO,25,Color("ed8332"),3)
	arrow(ZERO,d,18,Color("fff7ce"))
	var hub = Vector2(27,-27)
	dot(hub,14,outline)
	ring(hub,8,Color("ffda85"),2,1.55,6.2)
	poly([hub+Vector2(3,-1),hub+Vector2(12,-1),hub+Vector2(7,6)],Color("ffda85"))
	draw_set_transform(ZERO)

func forecast(rows: Array, after_count: int):
	for y in range(6):
		for x in range(7):
			var idx = "abcd".find(rows[y][x])
			if idx == -1: continue
			var p = center(Vector2i(x,y))+Vector2(30,28)
			dot(p,18,Color("673522"))
			dot(p,15,Color("fff3c2"))
			arrow(p,TURNS[(idx+after_count)%4],10,Color("a44121"))
