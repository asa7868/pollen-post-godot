extends SceneTree
const SCENE = preload("res://main.tscn")
const K = {"U": KEY_UP, "D": KEY_DOWN, "L": KEY_LEFT, "R": KEY_RIGHT}
const SOLUTIONS = ["RUR","ULRDL","ULRDLU","LRURD","LRLLDLR","LURLURLLU","RDRDLDLUDR","DDRUDLRURDUR","RULDLURUL","RDUDRULDLL","RDDRULDRDRD","RDUULUDRDLDR","RUUURURLDRDL","RULULDURDRRUL","DUDRRDULRLULDL","RULDLLUDDRULDLD"]
const BUDGET = [5,6,7,6,8,9,10,12,9,10,11,12,12,13,14,15]
const UNDO = [5,5,4,4,3,3,2,1,3,2,2,1,2,2,1,1]
var g
var m
var dir = ""
var n = 0
var errors = 0
func _initialize():
	run.call_deferred()
func check(ok,what):
	n += 1
	if not ok:
		print("FAIL ",what)
		errors += 1
func hit(k):
	var event = InputEventKey.new()
	event.keycode=k
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)
func fly(s):
	for d in s: hit(K[d])
func save(label):
	if dir=="" or DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_png(dir.path_join(label+".png"))
	check(err==OK,"capture "+label)
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()==0 or not DirAccess.dir_exists_absolute(args[0]) or DisplayServer.get_name()=="headless":
		printerr("Please use a graphical session and pass -- <existing output directory>")
		quit(2)
		return
	dir=args[0]
	g=SCENE.instantiate()
	var name_="preview_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
	g.test_profile=name_
	root.add_child(g)
	await process_frame
	m=g.mail
	if not g.supports_zh():
		printerr("Install a Chinese system font to capture both languages.")
		quit(2)
		return
	await save("01-clover")
	hit(KEY_RIGHT)
	hit(KEY_H)
	await save("02-hint")
	hit(KEY_R)
	for retry in range(3):
		fly("UDUDU")
		check(m.phase=="empty" and g.offer_open==(retry==2),"popup")
		if retry==0: await save("06-postage")
		if retry<2: hit(KEY_R)
	await save("07-replay-cn")
	hit(KEY_L)
	await save("07-replay-en")
	hit(KEY_ENTER)
	check(m.limit==6 and m.left==6 and m.undo_left==5,"initial bonus")
	hit(KEY_R)
	fly("RDLRU")
	check(g.offer_open and m.one_flight_from_home(),"one away")
	await save("07-continue-en")
	hit(KEY_L)
	await save("07-continue-cn")
	hit(KEY_ESCAPE)
	hit(KEY_R)
	for t in range(5):
		hit(KEY_RIGHT)
		hit(KEY_Z)
	fly("RDLRU")
	await save("08-no-undo")
	hit(KEY_Z)
	check(g.offer_open and m.undo_left==0,"no bonus loophole")
	hit(KEY_ENTER)
	hit(KEY_RIGHT)
	check(m.phase=="sent" and m.undo_left==0 and g.records[0]==1,"assist earns standard")
	hit(KEY_R)
	for lang in range(2):
		if lang==1: hit(KEY_L)
		check(g.cn==(lang==0) or not g.supports_zh(),"language")
		for i in range(16):
			var suffix="-cn" if lang==0 else "-en"
			check(m.level==i and m.left==BUDGET[i] and m.undo_left==UNDO[i],"reset route "+str(i))
			if i==8 or i==12: await save(("09-gate" if i==8 else "13-dial")+suffix)
			var seq=SOLUTIONS[i]
			for k in range(seq.length()):
				var d=seq[k]
				var left=m.left
				hit(KEY_H)
				check(g.clue!="" and g.guide().length()==seq.length()-k and left==m.left,"hint")
				d=g.clue
				if i==3 and k==0 and lang==0: await save("03-windleaf")
				if i==5 and k==0 and lang==0: await save("03-honey")
				if i==7 and k==0 and lang==1: await save("04-last-light-en")
				if (i==8 or i==12) and k==0: await save(("09-flight" if i==8 else "13-turn")+suffix)
				if i==11 and k==10: await save("12-bend"+suffix)
				if i==15 and k==13: await save("16-return"+suffix)
				hit(K[d])
				if (i==12 or i==14) and k==0: await save(("13-after" if i==12 else "15-blocked")+suffix)
				if k<UNDO[i]:
					hit(KEY_Z)
					check(m.undo_left==UNDO[i]-k-1 and m.left==left and m.phase=="flying","undo")
					hit(K[d])
				else:
					var count=m.logbook.size()
					hit(KEY_Z)
					check(m.undo_left==0 and m.logbook.size()==count and m.left==left-1,"full cap")
			check(m.phase=="sent" and m.left==BUDGET[i]-seq.length() and not g.offer_open,"sent")
			if i in [8,12]: await save(("09-ways" if i==8 else "13-ways")+suffix)
			if i==15 and lang==1: await save("05-complete-en")
			if i==15 and lang==0: await save("16-complete-cn")
			hit(KEY_R)
			fly(seq)
			check(m.phase=="sent" and g.records[i]==2 and g.perfect(),"gold")
			if i==15: await save("16-gold"+suffix)
			hit(KEY_ENTER)
			check(g.failures==0 and not g.offer_open,"advance")
		print("16 circuits completed with hints and clean, Chinese=",g.cn)
	hit(KEY_L)
	hit(KEY_2)
	hit(KEY_RIGHT)
	hit(KEY_RIGHT)
	hit(KEY_Z)
	await save("17-before")
	var sig=m.flown()
	var amount=g.found[8].size()
	g.free()
	g=SCENE.instantiate()
	g.test_profile=name_
	root.add_child(g)
	await process_frame
	m=g.mail
	check(g.ledger.notice=="resumed" and m.level==8 and m.flown()==sig and m.undo_left==2,"resume midflight")
	check(g.found[8].size()==amount and g.records[8]==2,"resume collection")
	await save("17-after")
	hit(KEY_L)
	await save("17-after-en")
	for i in range(2):
		check(DirAccess.remove_absolute(g.ledger.filename(i))==OK,"remove test save")
	print("ATLAS ",n," checks, errors=",errors)
	quit(1 if errors else 0)
