extends SceneTree
# Hand-written micro-boards. No solution list, search output or route files
# supply the expected landings. Coordinates in trail assertions are x,y.
const Mail = preload("res://mail.gd")
const E = "......."
var checks := 0
var errors := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		errors += 1
		print("FAIL ",label)

func state(m):
	return [m.here, m.stamped, m.left, m.phase, m.trail.duplicate(),
		m.logbook.duplicate(true), m.map.duplicate(), m.limit]

func invalid(m, d: String, label: String):
	var initial = state(m)
	var available = m.undo_left
	check(m.trace(m.here,m.stamped,d).is_empty(),label+" preview")
	check(not m.fly(d),label+" invalid flight")
	check(state(m)==initial and m.undo_left==available,label+" no side effects")

func gates(m):
	# The first move passes a future flower, then follows a green vane.
	m.load_map(["BO.....",E,"..O2.v.","....H1.",E,E],4)
	var origin = state(m)
	var expected = [Vector2i(0,0),Vector2i(1,0),Vector2i(2,2),
		Vector2i(3,2),Vector2i(4,2),Vector2i(5,2),Vector2i(5,3)]
	var pred = m.trace(m.here,0,"R")
	check(pred.get("line",[])==expected,"preview includes entrance and exit")
	check(pred.get("count",0)==1 and state(m)==origin,"no future stamp or preview mutation")
	check(m.fly("R") and m.trail==expected and m.here==expected[-1],"gate, wind and next bloom")
	check(m.stamped==1 and m.left==3 and m.logbook.size()==1,"one charge for gate and turn")
	check(m.undo() and state(m)==origin and m.undo_left==m.undo_limit-1,"undo entire gate flight")
	# The second door is blocked ahead. Leaving the exit does not warp again.
	m.load_map(["BO.....",E,"..O#...","..1....","..H....",E],3)
	origin=state(m)
	check(m.hint()=="RDD" and state(m)==origin,"plan through blocked exit")
	check(m.fly("R") and m.here==Vector2i(2,2) and m.left==2,"land on blocked exit")
	invalid(m,"R","blocked departure")
	check(m.fly("D") and m.here==Vector2i(2,3) and m.stamped==1,"leave door without retrigger")
	check(m.fly("D") and m.left==0 and m.phase=="sent","delivery with final ticket")
	# Reverse the order of the two doors in the map. The second is entered first.
	m.load_map([".1.O...",".H.....",E,"....O.B",E,E],2)
	check(m.hint()=="LD","reverse pair direction in search")
	check(m.fly("L") and m.stamped==1 and m.here==Vector2i(1,0),"reverse pair in flight")
	check(m.fly("D") and m.phase=="sent","execute reverse route")
	# Traverse the very same pair twice, with different headings, all in one move.
	m.load_map(["B.O.<..",E,"H1O.^..",E,E,E],2)
	expected=[Vector2i(0,0),Vector2i(1,0),Vector2i(2,0),Vector2i(2,2),
		Vector2i(3,2),Vector2i(4,2),Vector2i(4,1),Vector2i(4,0),
		Vector2i(3,0),Vector2i(2,0),Vector2i(2,2),Vector2i(1,2)]
	check(m.hint()=="RL","different headings are not a cycle")
	check(m.fly("R") and m.trail==expected and m.left==1 and m.stamped==1,"two legal warps in one flight")
	check(m.fly("L") and m.phase=="sent","finish after repeated gate")
	m.load_map(["B1.O...",E,"..O.H..",E,E,E],1)
	check(m.hint()=="" and m.fly("R") and m.phase=="empty","budget excludes second flight")
	check(m.one_flight_from_home(),"one more stamp enables portal delivery")
	check(m.undo() and m.left==1 and m.stamped==0 and m.phase=="flying","rewind failed delivery")

func cycles(m):
	m.load_map(["..1H...",".OB.O..",E,E,E,E],2)
	invalid(m,"R","aligned gate loop right")
	invalid(m,"L","aligned gate loop left")
	check(m.hint()=="UR","search ignores both gate cycles")
	check(m.fly("U") and m.fly("R") and m.phase=="sent","non-looping alternative")
	m.load_map(["B>O...1","......H","....Ov.",E,".^...<.",E],4)
	invalid(m,"R","wind loop across relay")
	m.load_map([".OB....",E,"..^O...","....1.H",E,E],4)
	invalid(m,"L","returns to start facing a different direction")
	m.load_map(["Bbc....",".ad....",E,"....1.H",E,E],4)
	invalid(m,"R","four orange vanes cycle")

func rotor_table(m):
	# Enter the center vane from the left. All four edge positions are clear.
	var ends=[Vector2i(3,0),Vector2i(6,2),Vector2i(3,5),Vector2i(0,2)]
	for kind in ["abcd","^>v<"]:
		for i in range(4):
			m.load_map(["123..4H",E,"..B"+kind[i]+"...",E,E,E],4)
			var initial = state(m)
			for done in range(5):
				var result = m.trace(m.here,done,"R")
				var k = (i+done)%4 if kind=="abcd" else i
				check(result.get("to",null)==ends[k] and result.get("count",-1)==done,
					"vane %s with %d stamps" % [kind[i],done])
			check(state(m)==initial,"pure vane preview "+kind[i])

func combined(m):
	# The first bloom changes 'a' from up to right. The fixed green arrow then
	# steers the bee up to bloom two. The final flight reaches the hive.
	m.load_map(["B1.....",".O...H.","..O..2.","..a..^.",E,E],3)
	var origin = state(m)
	var probe = Vector2i(1,3)
	var before = m.trace(probe,m.stamped,"R")
	check(before.get("to",null)==Vector2i(1,0),"unturned vane before collection")
	check(m.hint()=="RDU" and state(m)==origin,"plan with future rotation")
	check(m.fly("R") and m.stamped==1 and m.left==2,"stamp once")
	var first = state(m)
	check(m.trace(probe,m.stamped,"R").get("to",null)==Vector2i(5,2),"new heading after collection")
	check(m.hint()=="DU" and state(m)==first,"hint recomputed without mutation")
	var expected = [Vector2i(1,0),Vector2i(1,1),Vector2i(2,2),Vector2i(2,3),
		Vector2i(3,3),Vector2i(4,3),Vector2i(5,3),Vector2i(5,2)]
	check(m.trace(m.here,m.stamped,"D").get("line",[])==expected,"combined preview")
	check(m.fly("D") and m.trail==expected and m.left==1 and m.stamped==2,"combined flight")
	var second = state(m)
	check(m.fly("U") and m.phase=="sent" and m.left==0,"final stamp spent on delivery")
	check(m.undo() and state(m)==second,"undo to second bloom with previous trail")
	check(m.undo() and state(m)==first and m.hint()=="DU","rewind first rotation")
	check(m.undo() and state(m)==origin and m.trace(probe,m.stamped,"R")==before,"restore initial orientation")
	check(m.undo_left==m.undo_limit-3,"one undo per restored flight")
	check(m.fly("R") and m.fly("D") and m.fly("U") and m.phase=="sent","replay after undo")

func _init():
	var m = Mail.new()
	gates(m)
	cycles(m)
	rotor_table(m)
	combined(m)
	print("GATES  ",checks-errors," / ",checks," failures=",errors)
	quit(1 if errors else 0)
