extends "res://meadow.gd"
const Mail = preload("res://mail.gd")
const Ledger = preload("res://ledger.gd")
var ledger
var test_profile := ""
const KEYS = {
	KEY_1:"meadow", KEY_2:"pass", KEY_3:"summit",
	KEY_W:"U", KEY_UP:"U", KEY_S:"D", KEY_DOWN:"D",
	KEY_A:"L", KEY_LEFT:"L", KEY_D:"R", KEY_RIGHT:"R",
	KEY_R:"restart", KEY_Z:"undo", KEY_BACKSPACE:"undo", KEY_ESCAPE:"decline",
	KEY_H:"hint", KEY_ENTER:"next", KEY_KP_ENTER:"next", KEY_SPACE:"primary", KEY_L:"language"}
const HOT = {
	"primary":Rect2(906,577,368,67),
	"undo":Rect2(906,658,176,63),
	"restart":Rect2(1098,658,176,63),
	"language":Rect2(1190,30,119,45),
	"accept":Rect2(414,503,290,67),
	"decline":Rect2(193,503,212,67)}
const OFFER_AFTER := 3
var failures := 0
var loss_counted := false
var offer_open := false
var mail = Mail.new()
var undo_limit: int:
	get: return mail.undo_limit
var undo_left: int:
	get: return mail.undo_left
var used_hint := false
var records := {}
var paths := {}
var found := {}
var unlocked := {0:true,8:true,12:true}
var hover := ""
var clue := ""
var blocked := false
var cannot_hint := false

func _ready():
	setup_fonts()
	var args = OS.get_cmdline_user_args()
	var flags = OS.get_cmdline_args()
	var requested = 1 if "--advanced" in args else (2 if "--master" in args else -1)
	# Test scripts opt in to a separate, non-player profile explicitly.
	if test_profile!="" and test_profile.is_valid_identifier() and test_profile.length()<=48:
		ledger=Ledger.new(test_profile)
	elif not ("--script" in flags or "-s" in flags) and DisplayServer.get_name()!="headless":
		ledger=Ledger.new()
	if ledger!=null:
		ledger.resume(self,requested)
	elif requested>=0:
		change_route(HEADS[requested])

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
	if offer_open:
		for key in ["accept","decline","language"]:
			if HOT[key].has_point(p): return key
		return ""
	for i in range(3):
		if chapter_tab(i).has_point(p) and i != chapter(mail.level): return CHAPTER_KEYS[i]
	for i in range(HEADS[chapter(mail.level)],HEADS[chapter(mail.level)+1]):
		if i != mail.level and unlocked.has(i) and spot(i).distance_to(p) <= 18:
			return "route_" + str(i)
	for key in ["primary","undo","restart","language"]:
		if key == "undo" and not can_undo(): continue
		if HOT[key].has_point(p): return key
	if not FIELD.has_point(p) or mail.phase != "flying": return ""
	var delta = Vector2i((p-START)/CELL)-mail.here
	if delta.x != 0 and delta.y == 0: return "R" if delta.x>0 else "L"
	if delta.y != 0 and delta.x == 0: return "D" if delta.y>0 else "U"
	return ""

func can_undo() -> bool:
	return undo_left>0 and not mail.logbook.is_empty()

func prepare_paths():
	if mail.level<8 or paths.has(mail.level): return
	paths[mail.level] = mail.shortest_variants()
	found[mail.level] = {}

func guide() -> String:
	prepare_paths()
	if mail.level>=8 and mail.limit==Mail.Routes.ALL[mail.level][2]:
		var prefix = mail.flown()
		for key in paths[mail.level]:
			if key.begins_with(prefix) and not found[mail.level].has(key):
				return paths[mail.level][key].substr(mail.logbook.size())
	return mail.hint()

func change_route(target: int):
	if not unlocked.has(target) or target == mail.level: return
	mail.open(target)
	hover = ""
	failures = 0
	loss_counted = false
	offer_open = false
	used_hint = false
	clue = ""
	cannot_hint = false
	blocked = false
	queue_redraw()

func command(code: String):
	handle_action(code)
	if ledger!=null:
		ledger.commit(self)
		queue_redraw()

func handle_action(code: String):
	if code == "language":
		if supports_zh(): cn = not cn
		queue_redraw()
		return
	if code == "undo" and not can_undo(): return
	if offer_open:
		if code in ["next","accept"]:
			offer_open = false
			if not mail.one_flight_from_home():
				used_hint = false
				loss_counted = false
			mail.redeem_extra()
			hover = ""
			queue_redraw()
			return
		if code not in ["decline","restart","undo"]: return
		offer_open = false
		if code=="decline":
			queue_redraw()
			return
	elif code in ["decline","accept"]:
		return
	if code in CHAPTER_KEYS:
		var idx = CHAPTER_KEYS.find(code)
		if idx != chapter(mail.level): change_route(HEADS[idx])
		return
	if code.begins_with("route_"):
		change_route(code.trim_prefix("route_").to_int())
		return
	if code == "primary":
		code = "hint" if mail.phase == "flying" else ("next" if mail.phase == "sent" else "restart")
	clue = ""
	cannot_hint = false
	blocked = false
	if COMPASS.has(code):
		if mail.phase == "flying": blocked = not mail.fly(code)
	elif code == "undo": mail.undo()
	elif code == "restart":
		mail.open(mail.level)
		loss_counted = false
		used_hint = false
	elif code == "next":
		if mail.advance():
			failures = 0
			loss_counted = false
			used_hint = false
			unlocked[mail.level] = true
	elif code == "hint" and mail.phase=="flying":
		var route = guide()
		cannot_hint = route.is_empty()
		if not cannot_hint:
			clue = route[0]
			used_hint = true
	if mail.phase == "sent":
		failures = 0
		if mail.level>=8 and mail.limit==Mail.Routes.ALL[mail.level][2]:
			prepare_paths()
			var signature = mail.flown()
			if paths[mail.level].has(signature):
				found[mail.level][signature] = true
		var grade = 2 if perfect() else 1
		records[mail.level] = maxi(grade,records.get(mail.level,0))
		unlocked[(mail.level+1) % Mail.Routes.ALL.size()] = true
	elif mail.phase == "empty" and not loss_counted:
		loss_counted = true
		failures = mini(failures+1,OFFER_AFTER)
		offer_open = failures >= OFFER_AFTER and mail.limit == Mail.Routes.ALL[mail.level][2]
	queue_redraw()

func perfect() -> bool:
	return not used_hint and undo_left==undo_limit and mail.limit==Mail.Routes.ALL[mail.level][2]

func _draw():
	landscape(mail.level)
	masthead(mail.level,records,unlocked,hover)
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
				if mail.level>=12 and pred.count>mail.stamped:
					forecast(mail.map,pred.count)
				var pos = center(pred.to)
				for i in range(8):
					ring(pos,46,Color("0d6257"),3.5,i*PI/4,i*PI/4+.48)
				# Arrow at departure disambiguates paths with multiple turns.
				var d = COMPASS[pick]
				var origin = center(mail.here)+d*51
				dot(origin,17,MINT)
				arrow(origin,d,9,CREAM)
	panel()
	if offer_open:
		draw_offer()
	if supports_zh():
		rect(HOT.language.position,HOT.language.size,22,CREAM if hover!="language" else GOLD,SKY_INK,2)
		middle(Vector2(1249,59),lang("EN  /  中","中  /  EN"),18,SKY_INK)
	if ledger!=null:
		save_status()
	if offer_open:
		return
	middle(Vector2(539 if ledger!=null else 449,808),lang("方向键或 WASD 飞行     ·     也可点击蜜蜂同行或同列的格子","Arrows or WASD    /    Click a tile in your row or column"),17,CREAM,572)
	middle(Vector2(1090,808),lang("金邮戳   ·   不用提示、撤销或补票送达","Gold seal   /   No hints, undos or extra stamps"),16,Color("ffe6a4"),436)

func save_status():
	var message = lang("本地自动存档","Local autosave")
	var color = Color("bef4cf")
	match ledger.notice:
		"resumed": message=lang("已读取存档","Game restored")
		"saved": message=lang("进度已保存","Progress saved")
		"recovered":
			message=lang("已恢复存档","Save recovered")
			color=GOLD
		"single":
			message=lang("已存，备份失败","Backup failed")
			color=GOLD
		"error":
			message=lang("存档写入失败","Save failed")
			color=Color("ffac8a")
		"damaged":
			message=lang("存档损坏，未覆盖","Bad save, kept")
			color=Color("ffac8a")
	envelope(Vector2(81,802),.72)
	txt(Vector2(103,808),message,16,color,true,0,143)
	line(Vector2(252,793),Vector2(252,811),Color("92bbaa"),1)

func draw_offer():
	var recover = mail.one_flight_from_home()
	rect(Vector2.ZERO,Vector2(1360,820),0,Color("1c23268a"))
	var origin = Vector2(161,252)
	rect(origin+Vector2(0,10),Vector2(574,383),24,Color("3f2e28ba"))
	rect(origin,Vector2(574,383),24,Color("fff4d6"),INK,3)
	for j in range(19):
		var x = 182+28*j
		var c = Color("d76245") if j%2 else MINT
		poly([Vector2(x,280),Vector2(x+8,270),Vector2(x+24,270),Vector2(x+16,280)],c)
	# A spare stamp with a perforated paper edge.
	var seal = Vector2(448,259)
	dot(seal,54,INK)
	dot(seal,51,CREAM)
	for j in range(24):
		dot(seal + Vector2.from_angle(j*TAU/24)*44,6,Color("157769"))
	dot(seal,44,MINT)
	ring(seal,38,Color("f8d78f"),2)
	middle(seal+Vector2(0,11),"+1",35,CREAM,75,true)
	middle(Vector2(448,360),lang("蜂巢寄来一枚邮票","A spare stamp from the hive"),32,INK,510)
	draw_dashed_line(Vector2(193,382),Vector2(704,382),Color("ca9b65"),2,7)
	var reason = lang("只差一次飞行就能送达。","One more flight can get you home.") if recover else lang("从这里再飞一步也到不了蜂巢。","One more flight from here won’t be enough.")
	var details = lang("保留当前进度，补一枚邮票继续。","Keep your progress and take one extra flight.") if recover else lang("从起点重试，这次带上 %d 枚邮票。","Start over with %d stamps this time.") % (mail.limit+1)
	middle(Vector2(448,424),reason,23,INK,506)
	middle(Vector2(448,463),details,21,Color("765338"),510)
	button("decline",lang("先不用","No thanks"),"ESC",false,true)
	button("accept",lang("加一步继续","Fly once more") if recover else lang("加一步重试","Retry with +1"),"ENTER",true,true)
	var option = lang("Z 撤销（余 %d 次）","Z Undo (%d left)") % undo_left if can_undo() else lang("撤销已用完","No undos left")
	middle(Vector2(448,608),option+lang("    ·    R 按原票数重开","    /    R Retry with regular postage"),17,Color("785138"),507)

func flight(points: Array, color: Color):
	for k in range(1,points.size()):
		var a = center(points[k-1])
		var b = center(points[k])
		if (points[k]-points[k-1]).length_squared() > 1:
			# Gate exits are discontinuous. No dotted trail across intermediate cells.
			for gate in [a,b]:
				ring(gate,47,Color("156497"),3)
				ring(gate,44,Color("fcf6d0"),2)
			if k>=2:
				var dir = Vector2(points[k-1]-points[k-2])
				for gate in [a,b]:
					dot(gate+dir*36,11,Color("143d69"))
					arrow(gate+dir*36,dir,7,CREAM)
			continue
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
	prepare_paths()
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
	txt(Vector2(908,160),chapter_title(chapter(level))+"  %02d/16" % (level+1),19,MINT,true,0,150)
	if level>=8:
		var amount = found[level].size()
		var target = paths[level].size()
		var fill = Color("f4ce74") if amount==target else Color("f3dba1")
		rect(Vector2(1063,135),Vector2(105,32),12,fill)
		middle(Vector2(1115,157),lang("走法 ","Ways ")+"%d/%d" % [amount,target],17,INK,96)
	var title = route[0] if cn else route[1]
	if sent:
		title = lang("全部送达！","All delivered!") if records.size()==16 and level==15 else lang("投递成功！","Delivered!")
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
	var has_extra = mail.limit > Mail.Routes.ALL[level][2]
	label(Vector2(908,403),lang("剩余邮票","POSTAGE LEFT")+("  +1" if has_extra else ""))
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
		action = lang("回到第一关","Back to route 1") if level==15 else lang("下一条邮路","Next route")
		if level==7: action = lang("去进阶篇","Try Advanced")
		if level==11: action = lang("去大师篇","Try Master")
		keycap="ENTER"
	if empty:
		action = lang("重新投递","Try again")
		keycap="R"
	button("primary",action,keycap,true,true)
	button("undo",lang("撤销","Undo")+" %d/%d" % [undo_left,undo_limit],"Z",false,can_undo())
	button("restart",lang("重开","Retry"),"R",false,true)

func instructions() -> Array:
	if mail.phase == "sent":
		var finish = lang("本关飞行 %d 次，余下 %d 枚邮票。","%d flights used. %d stamps left.") % [mail.limit-mail.left,mail.left]
		if mail.level>=8:
			prepare_paths()
			if mail.limit>Mail.Routes.ALL[mail.level][2]:
				finish = lang("补票送达，按 R 挑战原票额。","Extra stamp used. R to retry at par.")
			elif found[mail.level].size() == paths[mail.level].size():
				finish = lang("本关所有走法都找齐了！","Every path on this route found!")
			else:
				finish = lang("按 R 重玩，还能找到其他走法。","Press R to try another path.")
		return [lang("获得金邮戳，独立送达！","Gold seal! Delivered unassisted.") if perfect() else lang("邮戳齐全，信件已签收。","Signed, stamped and delivered!"),
			finish,
			lang("已送达 %d / 16 条邮路。","%d of 16 routes delivered.") % records.size()]
	if mail.phase == "empty":
		if not can_undo():
			return [lang("邮票和撤销次数都用完了。","No stamps or undos left."),
				lang("按 R 重开，撤销次数也会恢复。","Press R to retry with fresh undos."),
				lang("本关已失误 %d / 3 次。","Failed attempts: %d / 3.") % failures]
		return [lang("信件还没有投到蜂巢。","Your letter is still in transit."),
			lang("按 Z 可以拿回上一枚邮票。","Press Z to reclaim the last stamp."),
			lang("本关失败 %d / 3 次，可按 R 重开。","Attempts: %d / 3. Press R to retry.") % failures]
	if cannot_hint:
		return [lang("从这里出发，邮票不够。","Too few stamps from this tile."),
			lang("按 Z 撤销到更早的位置。","Press Z to go back a move.") if can_undo() else lang("撤销已用完，按 R 重开。","No undos left. Press R to retry."),
			lang("提示不会消耗邮票。","Hints never cost postage.")]
	if clue != "":
		var dir = {"U":lang("上","up"),"D":lang("下","down"),"L":lang("左","left"),"R":lang("右","right")}
		return [lang("下一步，向%s飞。","Next move: fly %s.") % dir[clue],
			lang("小箭头表示盖章后的风向。","Small arrows show post-stamp turns.") if mail.level>=12 and mail.trace(mail.here,mail.stamped,clue).get("count",-1)>mail.stamped else lang("绿色虚线会标记整段路线。","Follow the green dotted line."),
			lang("提示不会消耗邮票。","Hints never cost postage.")]
	if blocked:
		return [lang("此路不通，邮票已保留。","Blocked. No stamp spent."),
			lang("换个方向试试，或按 H 看提示。","Try another direction or press H."),
			lang("回到原点或陷入循环也不扣票。","Loops and return trips cost nothing.") if mail.level>=8 else lang("树桩不能穿过。","You cannot cross a stump.")]
	if mail.stamped == mail.total:
		return [lang("全部盖好！现在飞向蜂巢。","All stamped! Fly to the hive."),
			lang("再次经过花朵时不再停留。","You now fly through every flower."),
			lang("最后一枚邮票送达也算成功。","Delivery on the last stamp counts.")]
	var next = mail.stamped + 1
	var text = lang("下一站，%d 号花。","Next stop: flower %d.") % next
	if mail.level >= 12:
		return [text,lang("每盖一枚章，橙色风叶顺时针转 90°。","Each bloom turns orange vanes 90° clockwise."),
			lang("蓝门保向。小箭头预告盖章后的风向。","Gates keep direction. Small arrows show the turn.")]
	if mail.level >= 8:
		return [text,lang("飞入蓝门，从另一扇门按原方向飞出。","Enter a blue gate. Fly out the other the same way."),
			lang("穿门不多花票，出口被挡就停下。","No extra cost. Stop at a blocked exit.")]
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
	var fg = CREAM if primary else (INK if active else Color("826446"))
	rect(at+Vector2(0,5),size_,14,edge)
	rect(at,size_,14,fill,edge,2)
	var keyw = 75 if keycap=="ENTER" else (51 if keycap=="ESC" else 33)
	var keyx = area.end.x - keyw - (19 if primary else 16)
	var keyy = at.y + (14 if primary else 13)
	var box = Color("084f4b") if primary else Color("eac881")
	rect(Vector2(keyx,keyy),Vector2(keyw,33),7,box)
	middle(Vector2(keyx+keyw/2.0,keyy+23),keycap,18,fg,keyw-6,true)
	txt(at+Vector2(6,39 if primary else 36),text,23 if primary else 21,fg,true,HORIZONTAL_ALIGNMENT_CENTER,keyx-at.x-9)
