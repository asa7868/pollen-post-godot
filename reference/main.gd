extends "res://meadow.gd"
const Mail = preload("res://mail.gd")
const KEYS = {
	KEY_W:"U", KEY_UP:"U", KEY_S:"D", KEY_DOWN:"D",
	KEY_A:"L", KEY_LEFT:"L", KEY_D:"R", KEY_RIGHT:"R",
	KEY_R:"restart", KEY_Z:"undo", KEY_BACKSPACE:"undo",
	KEY_H:"hint", KEY_ENTER:"next", KEY_KP_ENTER:"next", KEY_SPACE:"primary", KEY_L:"language"}
const HOT = {
	"primary":Rect2(906,577,368,67),
	"undo":Rect2(906,658,176,63),
	"restart":Rect2(1098,658,176,63),
	"language":Rect2(1190,30,119,45)}
var mail = Mail.new()
var hover := ""
var clue := ""
var blocked := false
var cannot_hint := false

func _ready():
	setup_fonts()

func _input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		var cmd = KEYS.get(event.keycode,"")
		if cmd != "":
			hover = ""
			command(cmd)
	elif event is InputEventMouseMotion:
		var fresh = locate(event.position)
		if fresh != hover:
			hover = fresh
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover != "" else CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hover = ""
		var action = locate(event.position)
		if action != "": command(action)

func locate(p: Vector2) -> String:
	for key in HOT:
		if HOT[key].has_point(p): return key
	if not FIELD.has_point(p) or mail.phase != "flying": return ""
	var delta = Vector2i((p-START)/CELL)-mail.here
	if delta.x != 0 and delta.y == 0: return "R" if delta.x>0 else "L"
	if delta.y != 0 and delta.x == 0: return "D" if delta.y>0 else "U"
	return ""

func command(code: String):
	if code == "language":
		if supports_zh(): cn = not cn
		queue_redraw()
		return
	if code == "primary":
		code = "hint" if mail.phase == "flying" else ("next" if mail.phase == "sent" else "restart")
	clue = ""
	cannot_hint = false
	blocked = false
	if COMPASS.has(code):
		if mail.phase == "flying": blocked = not mail.fly(code)
	elif code == "undo": mail.undo()
	elif code == "restart": mail.open(mail.level)
	elif code == "next": mail.advance()
	elif code == "hint" and mail.phase=="flying":
		var route = mail.hint()
		cannot_hint = route.is_empty()
		if not cannot_hint: clue = route[0]
	queue_redraw()

func _draw():
	landscape(mail.level)
	masthead(mail.level)
	board_base(mail.level)
	if mail.trail.size()>1:
		flight(mail.trail,Color("9653248f"))
	things(mail.map,mail.here,mail.stamped,mail.total)
	if mail.phase == "flying":
		var pick = clue if clue != "" else (hover if COMPASS.has(hover) else "")
		if pick != "":
			var pred = mail.trace(mail.here,mail.stamped,pick)
			if not pred.is_empty():
				flight(pred.line,Color("075853"))
				var pos = center(pred.to)
				for i in range(8):
					ring(pos,46,Color("0d6257"),3.5,i*PI/4,i*PI/4+.48)
				# Arrow at departure disambiguates paths with multiple turns.
				var d = COMPASS[pick]
				var origin = center(mail.here)+d*51
				dot(origin,17,MINT)
				arrow(origin,d,9,CREAM)
	panel()
	if supports_zh():
		rect(HOT.language.position,HOT.language.size,22,CREAM if hover!="language" else GOLD,SKY_INK,2)
		middle(Vector2(1249,59),lang("EN  /  中","中  /  EN"),18,SKY_INK)
	middle(Vector2(449,808),lang("方向键或 WASD 飞行     ·     也可点击蜜蜂同行或同列的格子","Fly with arrows or WASD     /     Or click any tile in your row or column"),17,CREAM,750)
	middle(Vector2(1090,808),lang("H 提示     ·     Z 撤销     ·     R 重开     ·     回车 下一关","H Hint    /    Z Undo    /    R Restart    /    Enter Next"),16,Color("daf2c7"),436)

func flight(points: Array, color: Color):
	for k in range(1,points.size()):
		var a = center(points[k-1])
		var b = center(points[k])
		var first = 4 if k == 1 or mail.tile(points[k-1]) not in [".","B"] else 0
		var last = 5 if k == points.size()-1 or mail.tile(points[k]) not in [".","B"] else 8
		for j in range(first,last):
			dot(a.lerp(b,j/8.0),3.2,color)

func seam(y: float):
	draw_dashed_line(Vector2(906,y),Vector2(1274,y),Color("cba674"),2,7)

func label(p: Vector2, text: String):
	txt(p,text,19,Color("82583a"))

func panel():
	var level = mail.level
	var route = Mail.Routes.ALL[level]
	var sent = mail.phase=="sent"
	var empty = mail.phase=="empty"
	var f = Color("a44433") if empty else MINT
	var paper = Color("fff1c9")
	rect(Vector2(872,111),Vector2(436,671),26,Color("192f2e61"))
	rect(Vector2(871,101),Vector2(438,671),23,Color("eabc82"),INK,3)
	rect(Vector2(874,103),Vector2(432,660),20,paper)
	# Airmail edging.
	for y in [117,741]:
		for i in range(15):
			var x = 890+26*i
			var tint = Color("e6674b") if i%2==0 else Color("237e77")
			poly([Vector2(x,y+8),Vector2(x+8,y),Vector2(x+23,y),Vector2(x+15,y+8)],tint)
	txt(Vector2(908,160),lang("投递路线  ","ROUTE  ")+"%02d / 08" % (level+1),19,MINT)
	var title = route[0] if cn else route[1]
	if sent:
		title = lang("全部送达！","All delivered!") if level==7 else lang("投递成功！","Delivered!")
	elif empty:
		title = lang("邮票用完了","Out of stamps")
	txt(Vector2(906,208),title,38,INK,true,0,263)
	# Postmark and its cancellation strokes.
	var p = Vector2(1231,178)
	for k in range(3):
		var pts = []
		for t in range(22):
			pts.append(p + Vector2(-68+t*5, (k-1)*8+sin(t*.6)*3))
		stroke(pts,Color("99523858"),1.6)
	dot(p,42,paper)
	ring(p,40,Color("b24c3b"),2.4)
	for k in range(23): ring(p,35,Color("b24c3b"),1.8,k*TAU/23,k*TAU/23+.14)
	bee(p+Vector2(0,2),.7,not empty)
	seam(235)
	label(Vector2(908,266),lang("按编号盖章，再送到蜂巢","Stamp in order, then reach the hive"))
	var span = minf(98,324.0/mail.total)
	var x0 = 1090 - span*mail.total/2
	for j in range(mail.total):
		var at = Vector2(x0+j*span,318)
		if j<mail.stamped:
			dot(at,28,MINT)
			ring(at,23,CREAM,1.5)
			stroke([at+Vector2(-11,-1),at+Vector2(-2,8),at+Vector2(12,-9)],CREAM,4)
		else:
			bloom(at,j+1,.68,false,j==mail.stamped)
		arrow(at+Vector2(span/2,0),Vector2.RIGHT,minf((span-61)/2.7,9),Color("a28252"))
	hive(Vector2(x0+span*mail.total,318),.72,mail.stamped==mail.total)
	seam(367)
	label(Vector2(908,403),lang("剩余邮票","POSTAGE LEFT"))
	txt(Vector2(1129,407),"%02d / %02d" % [mail.left,mail.limit],28,f,true,HORIZONTAL_ALIGNMENT_RIGHT,143,true)
	var gap = 6.0
	var sw = (366-gap*(mail.limit-1))/mail.limit
	for i in range(mail.limit):
		var x = 907+i*(sw+gap)
		var full = i<mail.left
		var color = f if full else Color("d4be98")
		rect(Vector2(x,420),Vector2(sw,31),4,color)
		rect(Vector2(x+3,423),Vector2(sw-6,25),2,color,Color("fff3d78c"),1)
		if full:
			kink(Vector2(x+sw*.5,435),8,CREAM)
		else:
			line(Vector2(x+sw*.5-4,435),Vector2(x+sw*.5+4,435),Color("e8d5b4"),2)
	var words = instructions()
	var ys = [486,517,548]
	for j in range(3):
		txt(Vector2(907,ys[j]),words[j],20 if j==0 else 18, (f if j==0 else INK),j==0,0,367)
	var action = lang("看一步提示","Show next move")
	var keycap = "H"
	if sent:
		action = lang("再寄一次","Play again") if level==7 else lang("下一条邮路","Next route")
		keycap="ENTER"
	if empty:
		action = lang("重新投递","Try again")
		keycap="R"
	button("primary",action,keycap,true,true)
	button("undo",lang("撤销","Undo"),"Z",false,not mail.logbook.is_empty())
	button("restart",lang("重开","Retry"),"R",false,true)

func instructions() -> Array:
	if mail.phase == "sent":
		return [lang("邮戳齐全，信件已签收。","Signed, stamped and delivered!"),
			lang("本关飞行 %d 次，余下 %d 枚邮票。","%d flights used. %d stamps left.") % [mail.limit-mail.left,mail.left],
			lang("八条邮路全部完成。","All eight routes complete.") if mail.level==7 else lang("回车或点击下方，前往下一关。","Press Enter or choose Next route.")]
	if mail.phase == "empty":
		return [lang("信件还没有投到蜂巢。","Your letter is still in transit."),
			lang("按 Z 可以拿回上一枚邮票。","Press Z to reclaim the last stamp."),
			lang("也可重开，试试另一条路线。","Or retry with a different path.")]
	if cannot_hint:
		return [lang("从这里出发，邮票不够。","Too few stamps from this tile."),
			lang("按 Z 撤销到更早的位置。","Press Z to go back a move."),
			lang("提示不会消耗邮票。","Hints never cost postage.")]
	if clue != "":
		var dir = {"U":lang("上","up"),"D":lang("下","down"),"L":lang("左","left"),"R":lang("右","right")}
		return [lang("下一步，向%s飞。","Next move: fly %s.") % dir[clue],
			lang("绿色虚线会标记整段路线。","Follow the green dotted line."),
			lang("提示不会消耗邮票。","Hints never cost postage.")]
	if blocked:
		return [lang("此路不通，邮票已保留。","Blocked. No stamp spent."),
			lang("换个方向试试，或按 H 看提示。","Try another direction or press H."),
			lang("树桩不能穿过。","You cannot cross a stump.")]
	if mail.stamped == mail.total:
		return [lang("全部盖好！现在飞向蜂巢。","All stamped! Fly to the hive."),
			lang("再次经过花朵时不再停留。","You now fly through every flower."),
			lang("最后一枚邮票送达也算成功。","Delivery on the last stamp counts.")]
	var next = mail.stamped + 1
	var text = lang("下一站，%d 号花。","Next stop: flower %d.") % next
	if mail.level >= 3:
		return [text,lang("踏上风叶后按箭头转向，继续飞。","Wind leaves turn you mid-flight."),
			lang("一次飞行无论转几次都只用一票。","Any number of turns costs one stamp.")]
	if mail.level == 0 and mail.stamped == 0 and mail.logbook.is_empty():
		return [lang("每飞一次，花一枚邮票。","Each flight costs one stamp."),
			lang("直飞到目标花、树桩前或边界才停。","Stop at your flower, a stump or edge."),
			lang("先向右飞，到 1 号花上盖章。","Fly right to stamp flower 1 first.")]
	return [text,lang("飞过其他花朵时不会停留。","Other flowers will not stop you."),
		lang("未集齐邮戳时，蜂巢也无法收信。","The hive needs every stamp first.")]

func button(which: String, text: String, keycap: String, primary: bool, active: bool):
	var area = HOT[which]
	var at = area.position
	var size_ = area.size-Vector2(0,5)
	var hot = active and hover==which
	var fill = Color("107767") if primary else Color("ffe5a8")
	var edge = Color("194e4c") if primary else Color("845231")
	if not active: edge=Color("c9ae80")
	if hot: fill=fill.lightened(.1)
	var fg = CREAM if primary else (INK if active else Color("ab8d63"))
	rect(at+Vector2(0,5),size_,14,edge)
	rect(at,size_,14,fill,edge,2)
	var keyw = 75 if keycap=="ENTER" else 33
	var keyx = area.end.x - keyw - (19 if primary else 16)
	var keyy = at.y + (14 if primary else 13)
	var box = Color("084f4b") if primary else Color("eac881")
	rect(Vector2(keyx,keyy),Vector2(keyw,33),7,box)
	middle(Vector2(keyx+keyw/2.0,keyy+23),keycap,18,fg,keyw-6,true)
	txt(at+Vector2(6,39 if primary else 36),text,23 if primary else 21,fg,true,HORIZONTAL_ALIGNMENT_CENTER,keyx-at.x-9)
