extends SceneTree
# Compare against author/expect.py, which reads only the prompt map literals.
# Each coordinate + stamp-count pair is reached by one shortest prefix.
const Mail = preload("res://mail.gd")
const DIR = "LRUD"
var faults := 0
var states := 0
var inputs := 0
var rejected := 0
var no_route := 0

func check(ok: bool, i: int, route: String, tag: String):
	if not ok:
		faults += 1
		if faults<=6:
			print("FAIL level=",i+1," route=",route," ",tag)

func cell(m) -> int:
	return m.here.y*7 + m.here.x

func snapshot(m) -> Array:
	return [cell(m),m.stamped,m.left,m.logbook.size(),m.phase,m.trail.duplicate()]

func _init():
	var cases = JSON.parse_string(FileAccess.get_file_as_string("res://checks/expected.json"))
	if cases == null or cases.size()!=16:
		printerr("Missing or broken expected.json")
		quit(2)
		return
	var m = Mail.new()
	for i in range(cases.size()):
		for sample in cases[i]:
			states += 1
			m.open(i)
			var route: String = sample[0]
			for d in route:
				check(m.fly(d),i,route,"cannot reach fixture")
			check(cell(m)==int(sample[1]) and m.stamped==int(sample[2]) and m.left==m.limit-route.length() and m.phase=="flying",i,route,"position")
			var before = snapshot(m)
			var hint = m.hint()
			check(hint.length()==int(sample[3]) and before==snapshot(m),i,route,"hint distance")
			if hint == "": no_route += 1
			for index in range(4):
				# Each input starts a distinct trial. Restoring a flight spends a real undo.
				m.open(i)
				for d in route: m.fly(d)
				inputs += 1
				var dest = sample[4][index]
				var command = DIR[index]
				var accepted = m.fly(command)
				if dest == null:
					rejected += 1
					check(not accepted and before==snapshot(m),i,route+command,"invalid flight changed state")
				else:
					check(accepted and cell(m)==int(dest[0]) and m.stamped==int(dest[1]) and m.phase==dest[2] and m.left==before[2]-1,i,route+command,"edge result")
				if accepted:
					check(m.undo() and m.undo_left==m.undo_limit-1 and snapshot(m)==before,i,route+command,"restore edge")
			if hint != "":
				for d in hint:
					check(m.fly(d),i,route,"hint not executable")
				check(m.phase=="sent",i,route,"hint does not deliver")
	check(states==655 and inputs==2620,0,"","fixture count")
	print("GRAPH   states=",states," inputs=",inputs," blocked=",rejected," no_hint=",no_route," failures=",faults)
	quit(1 if faults else 0)
