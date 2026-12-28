extends SceneTree
const Mail = preload("res://mail.gd")
const WITNESS = ["RUR", "ULRDL", "ULRDLU", "LRURD", "LRLLDLR", "LURLURLLU", "RDRDLDLUDR", "DDRUDLRURDUR"]
const BUDGET = [6,7,8,7,9,10,11,12]
var faults := 0
var n := 0

func require(ok: bool, tag: String):
	n += 1
	if not ok:
		faults += 1
		print("FAIL ",tag)

func snapshot(m):
	return [m.here, m.stamped, m.left, m.phase, m.logbook.size(), m.trail.duplicate()]

func _init():
	var m = Mail.new()
	require(m.Routes.ALL.size() == WITNESS.size(),"route count")
	for i in range(WITNESS.size()):
		m.open(i)
		var route: String = WITNESS[i]
		var initial = snapshot(m)
		require(m.left == BUDGET[i],"stamp allowance")
		require(m.hint() == route, "shortest solution %d" % (i+1))
		require(snapshot(m) == initial,"hint side effects")
		require(not m.advance() and not m.undo(), "locked next and empty undo")
		var step := 0
		for d in route:
			require(m.fly(d),"route %d flight %d" % [i+1,step+1])
			step += 1
			require(m.left == BUDGET[i]-step, "one stamp per flight")
			if step < route.length():
				require(m.phase == "flying", "no early win")
		require(m.stamped == m.total and m.phase == "sent" and m.tile(m.here)=="H","delivery %d" % (i+1))
		var sent = snapshot(m)
		require(not m.fly("U") and snapshot(m)==sent,"no post-win movement")
		for k in range(route.length()):
			require(m.undo(),"undo all")
		require(snapshot(m)==initial,"restored start and trail")
		for d in route: m.fly(d)
		require(m.advance() and m.level == (i+1)%8 and m.logbook.is_empty(),"go to next district")
		print("ROUTE ",i+1," ",route,"  ",step," / ",BUDGET[i],"  audit errors so far ",faults)
	m.open(0)
	var first = snapshot(m)
	require(not m.fly("L") and not m.fly("?") and snapshot(m)==first,"boundary and invalid heading")
	m.fly("R")
	require(m.here == Vector2i(3,4) and m.stamped==1,"correct stamp stops flight")
	m.fly("L")
	require(m.here == Vector2i(0,4),"return left")
	m.fly("R")
	require(m.here == Vector2i(6,4) and m.stamped==1,"already stamped flower is transparent")
	m.open(1)
	m.fly("U")
	require(m.here == Vector2i(6,0) and m.stamped==0,"future blossom ignored")
	m.open(2)
	m.fly("U")
	m.fly("L")
	m.fly("R")
	require(m.here == Vector2i(6,1) and m.phase=="flying" and m.stamped==2,"early hive is transparent")
	m.open(3)
	m.fly("L")
	require(m.here == Vector2i(0,4) and m.stamped==1 and m.left==6 and m.trail.size()==11, "wind travel on one stamp")
	m.open(0)
	m.fly("U")
	m.fly("D")
	m.fly("U")
	m.fly("D")
	require(m.left==2 and m.hint().is_empty(),"insufficient stamps yield no hint")
	m.fly("U")
	m.fly("D")
	require(m.phase=="empty" and m.left==0,"postage exhausted")
	require(not m.advance() and not m.fly("R"),"locked loss")
	m.undo()
	require(m.phase=="flying" and m.left==1,"undo loss")
	m.open(0)
	require(snapshot(m)==first,"restart")
	m.load_map(["B>v....", ".^<....", ".......", "..1....", ".......", "......H"],5)
	var before = snapshot(m)
	require(not m.fly("R") and snapshot(m)==before,"endless wind loop rejected")
	print("RULES   ",n-faults," / ",n,"   failures=",faults)
	quit(1 if faults else 0)
