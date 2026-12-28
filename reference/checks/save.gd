extends SceneTree
# Each phase must run in a fresh engine process. Never use the player's paths.
const ENTRY = preload("res://main.tscn")
const WITNESS = ["RUR","ULRDL","ULRDLU","LRURD","LRLLDLR","LURLURLLU","RDRDLDLUDR","DDRUDLRURDUR"]
const COUNTS = [4,4,3,2,4,3,2,2]
var g
var m
var checks := 0
var errors := 0

func _initialize():
	run.call_deferred()

func check(ok:bool, tag:String):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",tag)

func fly(path:String):
	for d in path:
		g.command(d)

func check_collection():
	check(g.records.size()==16 and g.unlocked.size()==16,"all routes")
	for i in range(16):
		check(g.records.get(i)==2,"gold "+str(i+1))
		if i>=8:
			check(g.found.get(i,{}).size()==COUNTS[i-8],"ways "+str(i+1))
			for signature in g.found.get(i,{}):
				check(g.paths.get(i,{}).has(signature),"signature verified against map")

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or not args[0].begins_with("qa_") or not args[0].is_valid_identifier() or args[0].length()!=35:
		printerr("Use verify.ps1 to supply a unique test profile.")
		quit(2)
		return
	var phase=args[1]
	g=ENTRY.instantiate()
	g.test_profile=args[0]
	root.add_child(g)
	await process_frame
	m=g.mail
	if g.ledger==null or not g.ledger.prefix.begins_with("user://test-qa_"):
		printerr("Not a disposable profile")
		quit(2)
		return
	match phase:
		"write":
			check(g.records.is_empty() and g.ledger.notice=="fresh","clean start")
			var routes=JSON.parse_string(FileAccess.get_file_as_string("res://checks/paths.json"))
			for i in range(16):
				var solutions = [WITNESS[i]] if i<8 else routes[i-8].solutions
				for path in solutions:
					if m.phase=="sent": g.command("restart")
					fly(path)
					check(m.level==i and m.phase=="sent","finish "+str(i+1))
				if i<15: g.command("next")
			check_collection()
			check(g.ledger.notice=="saved","mirrored")
		"resume":
			check_collection()
			check(g.ledger.notice=="resumed" and m.level==15 and m.phase=="sent" and m.left==0,"final screen")
			g.command("restart")
			g.command("hint")
			g.command(g.clue)
			g.command("undo")
			g.command("hint")
			g.command(g.clue)
			check(m.undo_left==0 and g.used_hint and m.logbook.size()==1,"midflight")
			if g.supports_zh(): g.command("language")
		"recover":
			check_collection()
			check(m.level==15 and g.used_hint and m.undo_left==0 and m.logbook.size()==1 and m.left==14,"restore partial")
			check(not g.cn,"language")
			for i in range(14):
				g.command("hint")
				g.command(g.clue)
			check(m.phase=="sent" and not g.perfect() and g.records[15]==2,"assisted replay keeps gold")
			var f=FileAccess.open(g.ledger.filename(0),FileAccess.WRITE)
			f.store_string("{")
			f.close()
		"mirror":
			check(g.ledger.notice=="recovered" and m.level==15 and m.phase=="sent","valid second copy")
			check_collection()
			g.command("next")
			g.command("R")
			check(g.ledger.notice=="saved","repair")
		"chapter":
			check(m.level==11 and m.phase=="sent","previous advanced checkpoint")
			check_collection()
			check(g.ledger.read_copy(0)==g.ledger.read_copy(1),"both copies repaired")
			for i in range(2):
				check(DirAccess.remove_absolute(g.ledger.filename(i))==OK,"remove test slot")
		_:
			printerr("Unknown phase")
			quit(2)
			return
	print("SAVE ",phase," ",checks-errors," / ",checks," failures=",errors)
	quit(1 if errors else 0)
