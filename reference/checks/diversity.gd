extends SceneTree
const ENTRY = preload("res://main.tscn")
const K = {"U":KEY_UP,"D":KEY_DOWN,"L":KEY_LEFT,"R":KEY_RIGHT}
var checks := 0
var fails := 0
var g
var m

func _initialize():
	run.call_deferred()

func verify(ok: bool, note: String):
	checks += 1
	if not ok:
		if fails<10: print("FAIL ",note," district ",m.level+1)
		fails += 1

func key(k):
	var ev = InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)

func run():
	var cases = JSON.parse_string(FileAccess.get_file_as_string("res://checks/paths.json"))
	g=ENTRY.instantiate()
	root.add_child(g)
	await process_frame
	m=g.mail
	var total = 0
	for pass_no in range(2):
		if pass_no:
			g.free()
			g=ENTRY.instantiate()
			root.add_child(g)
			await process_frame
			m=g.mail
			key(KEY_L)
		key(KEY_2)
		for i in range(8,16):
			var fixture=cases[i-8]
			var ways=int(fixture.count)
			verify(m.level==i and ways>=2,"minimum two")
			g.prepare_paths()
			verify(g.paths[i].size()==ways and g.found[i].size()==0,"calculated target")
			if pass_no==0:
				total += ways
				var seen = {}
				for route in fixture.solutions:
					for d in route: key(K[d])
					verify(m.phase=="sent" and m.left==0 and m.undo_left==m.undo_limit,"valid ordinary delivery")
					seen[m.flown()]=true
					verify(g.found[i].size()==seen.size(),"different landings only")
					verify(g.records[i]==2,"unassisted gold")
					key(KEY_R)
				verify(g.found[i].size()==ways and seen.size()==ways,"all variants")
				for d in fixture.solutions[0]: key(K[d])
				verify(g.found[i].size()==ways,"identical run cannot inflate collection")
				print("MAP ",i+1," ",ways," landing sequences")
			else:
				for j in range(ways):
					for k in range(m.limit):
						var before=m.left
						key(KEY_H)
						verify(g.clue!="" and m.left==before,"valid hint")
						if g.clue=="": break
						key(K[g.clue])
					verify(m.phase=="sent" and g.found[i].size()==j+1,"hint prefers new route")
					verify(g.records.get(i,0)==1,"hint earns regular seal")
					if j<ways-1: key(KEY_R)
			key(KEY_ENTER)
		verify(m.level==0 and g.records.size()==8,"finish only selected chapters")
	print("PATHS   ",checks-fails," / ",checks," unique=",total," failures=",fails)
	quit(1 if fails else 0)
