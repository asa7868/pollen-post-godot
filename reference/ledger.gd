extends RefCounted
# Never serialize engine objects or import a save as code. Two checked copies
# leave a complete snapshot even if one write is interrupted.
const Mail = preload("res://mail.gd")
const SCHEMA := 1
const MAX_BYTES := 65536
const HEADS = [0,8,12,16]
var prefix := "user://wind-atlas-v1-"
var generation := 0
var last_body := ""
var notice := "fresh"
var chosen := 0

func _init(test_profile: String = ""):
	if test_profile != "":
		prefix = "user://test-"+test_profile+"-"

func filename(slot: int) -> String:
	return prefix + ("a" if slot==0 else "b") + ".json"

static func integer(n,lo:int,hi:int) -> bool:
	return (typeof(n)==TYPE_INT or typeof(n)==TYPE_FLOAT) and n>=lo and n<=hi and n==int(n)

func read_copy(slot:int) -> Dictionary:
	var f = FileAccess.open(filename(slot),FileAccess.READ)
	if f==null: return {}
	if f.get_length()>MAX_BYTES:
		f.close()
		return {}
	var raw = f.get_as_text()
	f.close()
	var parser=JSON.new()
	if parser.parse(raw)!=OK: return {}
	var data=parser.data
	if not data is Dictionary or data.get("schema")!=SCHEMA or not integer(data.get("generation"),1,1000000000): return {}
	if not data.get("marks") is Array or data.marks.size()!=16: return {}
	if not data.get("ways") is Array or data.ways.size()!=16: return {}
	if not data.get("chapters") is Array or data.chapters.size()!=3: return {}
	if not data.get("cn") is bool or not integer(data.get("last"),0,2): return {}
	for i in range(16):
		if not integer(data.marks[i],0,2) or not data.ways[i] is Array or data.ways[i].size()>4: return {}
		for s in data.ways[i]:
			if not s is String or s.length()>36 or not s.is_valid_int(): return {}
	for part in data.chapters:
		if not part is Dictionary: return {}
	return data

func latest() -> Dictionary:
	var a = read_copy(0)
	var b = read_copy(1)
	chosen = 1 if b.get("generation",0)>a.get("generation",0) else 0
	return b if chosen==1 else a

func merge_awards(g, data: Dictionary):
	# Take the best mark and the union of discovered paths. An older game
	# window cannot demote gold or replace a larger set with a smaller one.
	for i in range(16):
		var grade = int(data.marks[i])
		if grade == 0: continue
		g.records[i] = maxi(grade,g.records.get(i,0))
		g.unlocked[i] = true
		g.unlocked[(i+1)%16] = true
		if i<8 or data.ways[i].is_empty(): continue
		if not g.paths.has(i):
			var sample=Mail.new()
			sample.open(i)
			g.paths[i]=sample.shortest_variants()
		if not g.found.has(i): g.found[i]={}
		for sig in data.ways[i]:
			if g.paths[i].has(sig): g.found[i][sig]=true

func snapshot(g) -> Dictionary:
	var m = g.mail
	var directions = ""
	for entry in m.logbook: directions += entry[4]
	return {"level":m.level, "flights":directions, "extra":m.limit>Mail.Routes.ALL[m.level][2],
		"undos":m.undo_left,"hinted":g.used_hint,"clue":g.clue,"no_hint":g.cannot_hint,
		"failures":g.failures,"counted":g.loss_counted,"offer":g.offer_open}

func restore_run(g, part:Dictionary, ch:int) -> bool:
	if not integer(part.get("level"),HEADS[ch],HEADS[ch+1]-1): return false
	var level=int(part.level)
	if not g.unlocked.has(level): return false
	for field in ["extra","hinted","no_hint","counted","offer"]:
		if not part.get(field) is bool: return false
	if not part.get("flights") is String or part.flights.length()>16: return false
	if not integer(part.get("undos"),0,Mail.UNDO[level]) or not integer(part.get("failures"),0,3): return false
	if not part.get("clue") in ["","U","D","L","R"]: return false
	var rebuilt=Mail.new()
	rebuilt.open(level)
	if part.extra:
		rebuilt.limit+=1
		rebuilt.left+=1
	# Replay validated headings on a separate board to reconstruct the trail,
	# the postmark count, changed wind, remaining postage and undo history.
	for d in part.flights:
		if not rebuilt.fly(d): return false
	if part.offer and (rebuilt.phase!="empty" or not part.counted or part.extra or part.failures<3): return false
	if rebuilt.phase=="sent" and (not g.records.has(level) or part.failures!=0): return false
	if rebuilt.phase=="empty" and not part.counted: return false
	if part.clue!="" and (not part.hinted or rebuilt.phase!="flying" or rebuilt.trace(rebuilt.here,rebuilt.stamped,part.clue).is_empty()): return false
	rebuilt.undo_left=int(part.undos)
	g.mail=rebuilt
	g.used_hint=part.hinted
	g.clue=part.clue
	g.cannot_hint=part.no_hint
	g.failures=int(part.failures)
	g.loss_counted=part.counted
	g.offer_open=part.offer
	return true

func resume(g, requested:int):
	var data=latest()
	var ch=maxi(0,requested)
	if data.is_empty():
		if FileAccess.file_exists(filename(0)) or FileAccess.file_exists(filename(1)):
			notice="damaged"
		g.mail.open(HEADS[ch])
		return
	generation=int(data.generation)
	merge_awards(g,data)
	g.cn=data.cn and g.supports_zh()
	if requested<0: ch=int(data.last)
	var part:Dictionary = data.chapters[ch]
	if restore_run(g,part,ch):
		notice="resumed"
	else:
		g.mail.open(HEADS[ch])
		notice="resumed" if part.is_empty() else "recovered"
	if read_copy(1-chosen).is_empty(): notice="recovered"
	if int(data.last)==ch and notice=="resumed": last_body=JSON.stringify(snapshot(g))+str(g.cn)

func write_copy(slot:int, contents:String) -> bool:
	var f=FileAccess.open(filename(slot),FileAccess.WRITE)
	if f==null: return false
	var ok=f.store_string(contents)
	f.flush()
	ok=ok and f.get_error()==OK
	f.close()
	if not ok: return false
	return FileAccess.get_file_as_string(filename(slot))==contents

func commit(g):
	var run=snapshot(g)
	var changed=JSON.stringify(run)+str(g.cn)
	if changed==last_body: return
	var data=latest()
	if data.is_empty():
		if FileAccess.file_exists(filename(0)) or FileAccess.file_exists(filename(1)):
			notice="damaged"
			return
		data={"schema":SCHEMA,"marks":[],"ways":[],"chapters":[{},{},{}]}
	elif int(data.generation)>generation:
		merge_awards(g,data)
	var marks=[]
	var ways=[]
	for i in range(16):
		marks.append(g.records.get(i,0))
		ways.append(g.found.get(i,{}).keys())
	data.marks=marks
	data.ways=ways
	data.cn=g.cn
	data.last=g.chapter(g.mail.level)
	data.chapters[data.last]=run
	data.generation=maxi(generation,int(data.get("generation",0)))+1
	var contents=JSON.stringify(data)
	# Replace the inactive copy first. Never truncate the last good copy
	# before the new one has been flushed and read back in full.
	if not write_copy(1-chosen,contents):
		notice="error"
		return
	var mirrored=write_copy(chosen,contents)
	generation=int(data.generation)
	last_body=changed if mirrored else ""
	notice="saved" if mirrored else "single"
