extends SceneTree
# Run with --headless --path <challenge-project> --script <absolute-path>/offer.gd
# All sixteen routes are exercised at standard and bonus postage.
# All player operations go through the active scene's input dispatcher.
const ENTRY = preload("res://main.tscn")
const DIR = {"U":KEY_UP,"D":KEY_DOWN,"L":KEY_LEFT,"R":KEY_RIGHT}
const EXTRA = ["RDLRUR","LRULRDL","DULLRDLU","DDRDURD","LLRLLDLLR","LDURLURLLU","DLDRDLDLUDR","DRDRUDLRURDUR","RURDLDURUL","RDUDRUDLURL","RDUDRULDRDRD","RDUULURDRDLDR","RUUURURLRLRUL","RULURDLURDRRUL","RURDRRDULRLULDL","ULDRURLUDDRULDLD"]
const LIMIT = [5,6,7,6,8,9,10,12,9,10,11,12,12,13,14,15]
const UNDO = [5,5,4,4,3,3,2,1,3,2,2,1,2,2,1,1]
const DIRECT = ["RUR","ULRDL","ULRDLU","LRURD","LRLLDLR","LURLURLLU","RDRDLDLUDR","DDRUDLRURDUR","RULDLURUL","RDUDRULDLL","RDDRULDRDRD","RDUULUDRDLDR","RUUURURLDRDL","RULULDURDRRUL","DUDRRDULRLULDL","RULDLLUDDRULDLD"]
var checks := 0
var errors := 0
var section := ""
var game
var m

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		errors += 1
		if errors <= 18:
			printerr("FAIL ",section," ",label," ",snap()," offer=",game.offer_open)

func snap():
	return [m.level,m.here,m.stamped,m.left,m.limit,m.phase,m.logbook.size(),m.trail.duplicate(),game.undo_left,game.undo_limit]

func quota(expected, label):
	check(m.level>=0 and m.level<UNDO.size() and game.undo_limit==UNDO[m.level] and game.undo_left==expected and expected>=0 and expected<=game.undo_limit,label)

func verify_unlock_and_return():
	check(home(5),"return after route 16")
	quota(5,"fresh budget")
	check(game.records.size()==16,"all sixteen stamps recorded")
	key(KEY_2)
	check(m.level==8 and game.undo_left==3,"open advanced")
	key(KEY_3)
	check(m.level==12 and game.undo_left==2,"open master")
	key(KEY_1)
	check(home(5),"back home")
	await process_frame

func fresh(label: String):
	if is_instance_valid(game):
		game.free()
	section = label
	game = ENTRY.instantiate()
	root.add_child(game)
	await process_frame
	m = game.mail
	check(home(5),"start")
	quota(UNDO[0],"fresh allowance")

func send(event):
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)
	m = game.mail

func key(code, echo=false):
	var event = InputEventKey.new()
	event.keycode = code
	event.echo = echo
	send(event)

func click(x,y):
	var event = InputEventMouseButton.new()
	event.position = Vector2(x,y)
	event.button_index = MOUSE_BUTTON_LEFT
	send(event)

func fly(s):
	for d in s:
		key(DIR[d])

func undo_by(i):
	match i%3:
		0: key(KEY_Z)
		1: key(KEY_BACKSPACE)
		2: click(952,689)

func reject_undo(label):
	var before = snap()
	var popup = game.offer_open
	for i in range(3):
		undo_by(i)
		check(before==snap() and game.offer_open==popup,"%s input=%d" % [label,i])

func spend(first, n):
	# Use real undo slots while ending at the original position and stamp count.
	var before = snap().slice(0,8)
	var previous = game.undo_left
	for j in range(n):
		fly(first)
		undo_by(j)
		check(before==snap().slice(0,8),"undo restores only the flight")
		quota(previous-j-1,"one undo per successful action")

func home(budget):
	return m.level==0 and m.here==Vector2i(0,4) and m.stamped==0 and m.phase=="flying" and m.limit==budget and m.left==budget and m.logbook.is_empty() and not game.offer_open

func lost(popup: bool, label: String):
	check(m.phase=="empty" and m.left==0 and game.offer_open==popup,label)

func first_two():
	for i in range(2):
		fly("UDUDU")
		lost(false,"no early offer %d" % (i+1))
		if i==0: click(1081,608)
		else: key(KEY_R)
		check(home(5),"reset")
		quota(UNDO[0],"failure retry")

func run():
	await fresh("invalid actions")
	reject_undo("no history")
	key(KEY_LEFT)
	click(819,603)
	click(130,125)
	click(236,497)
	key(KEY_H)
	key(KEY_ENTER)
	quota(5,"blocked, off-board, diagonal, hint, locked next")
	check(home(5),"invalid actions leave board")
	fly("R")
	var snap_before = snap()
	key(KEY_Z,true)
	key(KEY_BACKSPACE,true)
	check(snap()==snap_before,"ignore repeats even with history")
	click(952,689)
	quota(4,"valid mouse undo")
	reject_undo("empty history with four available")
	spend("R",4)
	fly("RU")
	reject_undo("out of undos in play")
	check(m.phase=="flying" and m.logbook.size()==2 and m.left==3,"locked after cap while flying")
	click(1208,686)
	quota(5,"manual reset after cap")
	check(home(5),"manual click retry")
	print("INVALID_AND_CAP errors=",errors)

	await fresh("count distinct attempts")
	for i in range(4):
		fly("UDUD")
		key(KEY_H)
		key(KEY_R)
		check(home(5),"abandoned run")
	fly("UDUDU")
	lost(false,"loss one")
	for i in range(4):
		key(KEY_Z)
		quota(4-i,"replay of failed flight")
		key(KEY_UP)
		lost(false,"same loss replay")
	key(KEY_R)
	fly("RDLRU")
	lost(false,"loss two")
	click(1208,686)
	fly("RDLRU")
	lost(true,"loss three")
	var before = snap()
	for k in [KEY_H,KEY_RIGHT,KEY_SPACE]:
		key(k)
		check(game.offer_open and snap()==before,"modal consumes keys")
	key(KEY_ENTER,true)
	check(game.offer_open and snap()==before,"ignore repeated Enter")
	for xy in [Vector2i(952,689),Vector2i(1208,686),Vector2i(1081,608)]:
		click(xy.x,xy.y)
		check(game.offer_open and snap()==before,"modal covers underlying controls")
	if game.supports_zh():
		var lang = game.cn
		click(1222,42)
		check(game.cn!=lang and game.offer_open and snap()==before,"language active")
		click(1222,42)
	key(KEY_ESCAPE)
	lost(false,"escape declines")
	check(snap()==before,"decline preserves loss")
	key(KEY_Z)
	key(KEY_UP)
	lost(false,"no second offer after decline")
	key(KEY_R)
	fly("UDUDU")
	lost(true,"fourth loss")
	key(KEY_Z)
	check(not game.offer_open and m.left==1 and m.limit==5 and m.phase=="flying" and m.logbook.size()==4,"Z dismisses and undoes")
	quota(4,"modal Z consumes one")
	key(KEY_UP)
	lost(false,"no second offer after modal undo")
	key(KEY_R)
	fly("UDUDU")
	lost(true,"fifth loss")
	key(KEY_R)
	check(home(5),"R resets from modal")
	fly("UDUDU")
	lost(true,"sixth loss")
	click(300,536)
	lost(false,"mouse decline")
	quota(5,"mouse decline free")
	check(m.limit==5,"no hidden extra")
	print("COUNT_AND_DIALOG errors=",errors)

	await fresh("one flight left")
	first_two()
	# Travel RDLRU using tile clicks, to flower 2 with no postage.
	for p in [Vector2i(448,603),Vector2i(448,709),Vector2i(342,709),Vector2i(448,709),Vector2i(448,285)]:
		click(p.x,p.y)
	lost(true,"third mouse loss")
	check(m.here==Vector2i(3,1) and m.stamped==2,"flower 2")
	var trail = m.trail.duplicate()
	key(KEY_ENTER)
	check(not game.offer_open and m.phase=="flying" and m.here==Vector2i(3,1) and m.stamped==2 and m.trail==trail and m.logbook.size()==5 and m.left==1 and m.limit==6,"resume here")
	key(KEY_H)
	print("AFTER CREDIT ",game.instructions()[0])
	click(766,285)
	check(m.phase=="sent" and m.left==0 and m.limit==6 and not game.offer_open,"send on borrowed stamp")
	for i in range(1,6):
		click(952,689)
		check(m.limit==6 and m.left==i and m.logbook.size()==6-i and m.phase=="flying" and not game.offer_open,"restored credit %d" % i)
		quota(5-i,"bonus undo still limited")
	check(m.here==Vector2i(3,4) and m.left==5 and m.logbook.size()==1,"cannot undo the first of six moves")
	reject_undo("no sixth undo on borrowed stamp")
	print("RESUME_AND_UNDO errors=",errors)

	await fresh("out of undos while modal")
	first_two()
	spend("R",5)
	fly("RDLRU")
	lost(true,"offer despite no undos")
	reject_undo("keep modal when undo unavailable")
	key(KEY_ENTER)
	quota(0,"in-place bonus cannot refill undos")
	check(not game.offer_open and m.left==1 and m.limit==6 and m.logbook.size()==5,"credit still claimable")
	reject_undo("borrowed stamp, still at cap")
	key(KEY_RIGHT)
	check(m.phase=="sent" and m.left==0,"credit delivers after undo exhaustion")
	reject_undo("success after exhausting allowance")
	key(KEY_R)
	quota(5,"reset from exhausted win")
	check(home(5),"reset removes bonus")
	print("NO_UNDO_MODAL errors=",errors)

	await fresh("no reachable delivery in one flight")
	first_two()
	spend("R",5)
	fly("UDUDU")
	lost(true,"unrecoverable start")
	reject_undo("fallback modal retained when no undos")
	click(559,536)
	check(home(6),"restart with six")
	quota(5,"bonus restart does refill undos")
	key(KEY_Z)
	check(home(6),"no old history")
	quota(5,"empty history on new run")
	fly("UDUDUD")
	lost(false,"no second offer after bonus")
	key(KEY_Z)
	quota(4,"bonus failure undo")
	key(KEY_DOWN)
	lost(false,"no extra on undo")
	key(KEY_R)
	check(home(5),"manual restart returns to base")
	quota(5,"manual reset after bonus")
	print("FALLBACK errors=",errors)

	await fresh("repeat assisted failure in place")
	first_two()
	spend("R",3)
	fly("RDLRU")
	lost(true,"popup")
	click(559,536)
	quota(2,"partial allowance retained")
	check(m.left==1 and m.limit==6 and m.here==Vector2i(3,1),"mouse resume")
	key(KEY_Z)
	quota(1,"partial allowance decremented")
	check(m.left==2 and m.limit==6 and m.here==Vector2i(3,5),"old snapshot credited")
	key(KEY_UP)
	key(KEY_LEFT)
	lost(false,"no second offer after wrong direction")
	check(m.limit==6,"bonus capped")
	print("BONUS_CAP errors=",errors)

	await fresh("reset on delivery before entering next route")
	first_two()
	fly("RUDUR")
	check(m.phase=="sent" and m.left==0 and m.limit==5 and not game.offer_open,"last-stamp success never counted as a loss")
	key(KEY_R)
	check(home(5),"restart current from win")
	for i in range(3):
		fly("RDLRU")
		lost(i==2,"win cleared failure count, new attempt %d" % (i+1))
		if i!=2: key(KEY_R)
	if game.supports_zh() and game.cn: key(KEY_L)
	key(KEY_ENTER)
	key(KEY_H)
	check(m.left==1 and not game.offer_open and game.instructions()[0]=="Next move: fly right.","EN assisted hint at last stamp")
	key(KEY_UP)
	check(m.left==1 and m.limit==6 and m.phase=="flying" and m.logbook.size()==5,"blocked flight cannot spend bonus")
	key(KEY_RIGHT)
	check(m.phase=="sent" and m.left==0 and not game.offer_open,"assisted success")
	key(KEY_R)
	check(home(5),"assisted success resets allowance")
	fly("RDLRU")
	lost(false,"assisted win clears count")
	print("WIN_RESET errors=",errors)

	await fresh("unassisted district transitions")
	for i in range(16):
		section = "unassisted %d" % (i+1)
		var main_path = DIRECT[i]
		var slots = UNDO[i]
		check(m.level==i and m.limit==LIMIT[i] and m.left==LIMIT[i],"correct unlock")
		quota(slots,"new route undo budget")
		reject_undo("cleared history on level transition")
		fly(main_path)
		check(m.phase=="sent" and not game.offer_open,"win at normal postage")
		quota(slots,"flights never spend undo")
		for k in range(slots):
			undo_by(k)
			quota(slots-k-1,"spend at success")
			check(m.phase=="flying" and m.left==LIMIT[i]-main_path.length()+1,"win restored")
			fly(main_path.right(1))
			check(m.phase=="sent","repeat win")
		reject_undo("spent all undos on repeated wins")
		print("NORMAL_DISTRICT ",i+1," limit=",game.undo_limit," left=",game.undo_left)
		if i%2==0 or i==15: key(KEY_ENTER)
		else: click(1090,600)
		await process_frame
	await verify_unlock_and_return()
	print("NORMAL_PROGRESS errors=",errors)

	await fresh("sixteen routes")
	for i in range(16):
		section = "district %d" % (i+1)
		var path = EXTRA[i]
		var base = LIMIT[i]
		for attempt in range(3):
			check(m.level==i and m.left==base and m.limit==base and not game.offer_open,"isolated base allowance")
			quota(UNDO[i],"isolated undo budget")
			if attempt==0: spend(path.left(1),UNDO[i])
			elif attempt==2: spend(path.left(1),1)
			fly(path.left(base))
			lost(attempt==2,"attempt %d" % (attempt+1))
			if attempt==0:
				quota(0,"failed with empty undo budget")
				reject_undo("no bypass after failure")
				click(1081,608)
			elif attempt==1:
				undo_by(i)
				quota(UNDO[i]-1,"failed route undo")
				check(m.phase=="flying" and m.left==1,"undo loss")
				fly(path.substr(base-1,1))
				lost(false,"repeat failure same run")
				key(KEY_R)
		key(KEY_ENTER)
		check(m.left==1 and m.limit==base+1 and m.logbook.size()==base and not game.offer_open,"postage credit")
		quota(UNDO[i]-1,"resuming in place across districts")
		fly(path.right(1))
		check(m.phase=="sent" and m.left==0 and m.limit==base+1 and not game.offer_open,"last flight")
		if i>=8: check(game.found[i].is_empty(),"bonus route not collected")
		print("CREDIT_DISTRICT ",i+1," ",path," phase=",m.phase," limit=",m.limit," left=",m.left)
		key(KEY_ENTER)
		await process_frame
	await verify_unlock_and_return()
	fly("UDUDU")
	lost(false,"no previous losses after all routes")
	print("OFFER ",checks-errors," / ",checks," failures=",errors)
	quit(1 if errors else 0)
