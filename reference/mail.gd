extends RefCounted

const Routes = preload("res://routes.gd")
const DELTA = {"L":Vector2i.LEFT, "R":Vector2i.RIGHT, "U":Vector2i.UP, "D":Vector2i.DOWN}
const WIND = {"<":"L", ">":"R", "^":"U", "v":"D"}
const BOUNDS = Rect2i(0,0,7,6)
var level := 0
var map: Array
var total := 0
var limit := 0
var here := Vector2i.ZERO
var stamped := 0
var left := 0
var phase := "flying"
var logbook := []
var trail: Array[Vector2i] = []

func _init():
	open(0)

func open(index: int):
	level = index
	load_map(Routes.ALL[level][3], Routes.ALL[level][2])

func load_map(rows: Array, stamps: int):
	map = rows.duplicate()
	total = 0
	for y in range(6):
		for x in range(7):
			var glyph = map[y][x]
			if glyph == "B":
				here = Vector2i(x,y)
			if glyph in "1234":
				total += 1
	limit = stamps
	left = stamps
	stamped = 0
	phase = "flying"
	logbook = []
	trail = [here]

func tile(p: Vector2i) -> String:
	if not BOUNDS.has_point(p):
		return "#"
	return map[p.y][p.x]

# A single transition for preview, play and hint search. No mutation here.
func trace(start: Vector2i, done: int, direction: String) -> Dictionary:
	if not DELTA.has(direction):
		return {}
	var at := start
	var line: Array[Vector2i] = [at]
	var visited := {}
	var heading := direction
	while true:
		var next: Vector2i = at + DELTA[heading]
		var glyph := tile(next)
		if glyph == "#":
			break
		# The same cell and heading twice imply an endless circulation.
		var visit := Vector3i(at.x,at.y,DELTA.keys().find(heading))
		if visited.has(visit):
			return {}
		visited[visit] = true
		at = next
		line.append(at)
		if glyph == str(done + 1):
			done += 1
			break
		if glyph == "H" and done == total:
			break
		if WIND.has(glyph):
			heading = WIND[glyph]
	if at == start:
		return {}
	return {"to":at, "count":done, "line":line, "mail":done == total and tile(at) == "H"}

func fly(direction: String) -> bool:
	if phase != "flying":
		return false
	var trip := trace(here, stamped, direction)
	if trip.is_empty():
		return false
	logbook.append([here, stamped, left, trail])
	here = trip.to
	stamped = trip.count
	trail = trip.line
	left -= 1
	if trip.mail:
		phase = "sent"
	elif left == 0:
		phase = "empty"
	return true

func undo() -> bool:
	if logbook.is_empty():
		return false
	var before = logbook.pop_back()
	here = before[0]
	stamped = before[1]
	left = before[2]
	trail = before[3]
	phase = "flying"
	return true

func advance() -> bool:
	if phase != "sent":
		return false
	open((level + 1) % Routes.ALL.size())
	return true

# Breadth-first search on (cell, stamped). Cost of each flight is one.
# Ignore any revisits with the same or smaller remaining budget.
func hint() -> String:
	if phase != "flying":
		return ""
	var queue := [[here,stamped,""]]
	var visited := {Vector3i(here.x,here.y,stamped):true}
	var idx := 0
	while idx < queue.size():
		var item = queue[idx]
		idx += 1
		if item[2].length() >= left:
			continue
		for d in DELTA:
			var result := trace(item[0],item[1],d)
			if result.is_empty():
				continue
			var route: String = item[2] + d
			if result.mail:
				return route
			var key := Vector3i(result.to.x,result.to.y,result.count)
			if not visited.has(key):
				visited[key] = true
				queue.append([result.to,result.count,route])
	return ""
