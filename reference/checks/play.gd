extends SceneTree
# Exercise the actual main.tscn InputEvent path. No call to the controller
# or game logic is used to operate the board.
const ENTRY = preload("res://main.tscn")
const WITNESS = ["RUR","ULRDL","ULRDLU","LRURD","LRLLDLR","LURLURLLU","RDRDLDLUDR","DDRUDLRURDUR","RULDLURUL","RDUDRULDLL","RDDRULDRDRD","RDUULUDRDLDR","RUUURURLDRDL","RULULDURDRRUL","DUDRRDULRLULDL","RULDLLUDDRULDLD"]
const ARROWS = {"U":KEY_UP, "D":KEY_DOWN, "L":KEY_LEFT, "R":KEY_RIGHT}
const LETTERS = {"U":KEY_W, "D":KEY_S, "L":KEY_A, "R":KEY_D}
var fails := 0
var n := 0
var game
var m

func check(ok: bool, msg: String):
	n += 1
	if not ok:
		fails += 1
		print("FAIL ",msg)

func key(k, echo=false):
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = k
	event.echo = echo
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func click(x: int,y: int):
	var event = InputEventMouseButton.new()
	event.position = Vector2(x,y)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func _initialize():
	run.call_deferred()

func run():
	game = ENTRY.instantiate()
	root.add_child(game)
	await process_frame
	m = game.mail
	key(KEY_ENTER)
	check(m.level==0 and m.here==Vector2i(0,4),"fresh board locked at district one")
	key(KEY_D,true)
	check(m.left==5,"key echo suppressed")
	click(342,391)
	check(m.left==5 and m.here==Vector2i(0,4),"diagonal click ignored")
	var hover = InputEventMouseMotion.new()
	hover.position = Vector2(766,603)
	root.push_input(hover,true)
	check(game.hover=="R" and m.left==5,"hover preview costs nothing")
	click(766,603)
	check(m.here==Vector2i(3,4) and m.stamped==1 and m.left==4,"click row stops at first blossom")
	click(1119,602)
	hover.position = Vector2(130,603)
	root.push_input(hover,true)
	check(game.clue=="U" and m.left==4 and game.hover=="L","button hint survives a different preview")
	click(952,689)
	check(m.stamped==0 and m.left==5 and game.clue=="","button undo")
	key(KEY_H)
	check(game.clue=="R" and m.left==5,"keyboard hint")
	key(KEY_RIGHT)
	key(KEY_Z)
	check(m.stamped==0 and m.left==5,"keyboard undo")
	key(KEY_W)
	click(1208,686)
	check(m.left==5 and m.here==Vector2i(0,4),"restart button")
	if game.supports_zh():
		var prior = game.cn
		click(1222,42)
		check(game.cn != prior,"language click")
		key(KEY_L)
		check(game.cn == prior,"restore language")
	for d in "UDUDU": key(ARROWS[d])
	check(m.phase=="empty" and m.left==0,"loss via keyboard")
	click(1081,608)
	check(m.phase=="flying" and m.left==5 and m.here==Vector2i(0,4),"retry on failure")
	key(KEY_D)
	key(KEY_R)
	check(m.stamped==0 and m.left==5,"keyboard restart")
	click(350,603)
	click(448,179)
	click(766,285)
	check(m.phase=="sent" and m.left==2,"mouse-only full first delivery")
	click(995,690)
	check(m.phase=="flying" and m.left==3 and m.stamped==2,"undo after success")
	key(KEY_D)
	click(995,604)
	check(m.level==1 and m.stamped==0,"mouse next")
	for idx in range(1,16):
		var keys = ARROWS if idx%2 else LETTERS
		for d in WITNESS[idx]: key(keys[d])
		await process_frame
		check(m.phase=="sent" and m.level==idx,"district %d input replay" % (idx+1))
		print("INPUT route=",idx+1," result=",m.phase," left=",m.left)
		key(KEY_ENTER)
	check(m.level==0 and m.left==5 and m.phase=="flying","return to beginning")
	check(game.records.size()==16 and game.records.values().count(2)==16,"keep best stamp after replay")
	key(KEY_H)
	for d in WITNESS[0]: key(ARROWS[d])
	check(not game.perfect() and game.records[0]==2,"hinted replay keeps earlier gold")
	key(KEY_2)
	check(m.level==8 and m.undo_left==3,"advanced shortcut")
	key(KEY_H)
	key(KEY_RIGHT)
	check(m.stamped==1 and m.left==8 and m.here==Vector2i(1,1),"stamp after portal")
	key(KEY_BACKSPACE)
	check(m.stamped==0 and m.undo_left==2,"undo portal click")
	click(771,50)
	check(m.level==12 and m.undo_left==2,"master clicked")
	key(KEY_D)
	check(m.stamped==1 and m.here==Vector2i(4,5),"first clock leaf")
	click(963,681)
	check(m.stamped==0 and m.undo_left==1,"rewind clock")
	click(768,53)
	check(m.undo_left==1,"same tab cannot recharge undos")
	click(455,56)
	check(m.level==0 and m.undo_left==5,"back to meadow")
	click(1148,54)
	check(m.level==7 and m.undo_left==1,"unlocked route accessible")
	for k in range(2):
		key(KEY_D)
		key(KEY_Z)
	check(m.undo_left==1,"blocked flight and empty undo are free")
	key(KEY_DOWN)
	key(KEY_Z)
	key(KEY_DOWN)
	key(KEY_Z)
	key(KEY_BACKSPACE)
	click(938,689)
	check(m.undo_left==0 and m.left==11 and m.logbook.size()==1,"all inputs capped on route 8")
	print("INPUT   ",n-fails," / ",n,"   failures=",fails)
	quit(1 if fails else 0)
