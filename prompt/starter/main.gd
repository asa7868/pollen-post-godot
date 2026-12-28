extends "res://meadow.gd"
const Routes = preload("res://routes.gd")
var route_index := 0

func _ready():
	setup_fonts()

func _input(event: InputEvent):
	# Browsing the authored maps is only for the starter. Replace this with
	# the requirements in BRIEF.md when implementing the actual controls.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			route_index = posmod(route_index + (1 if event.keycode == KEY_RIGHT else -1),Routes.ALL.size())
			queue_redraw()
		elif event.keycode == KEY_L and supports_zh():
			cn = not cn
			queue_redraw()

func _draw():
	var entry = Routes.ALL[route_index]
	var rows = entry[3]
	var origin = Vector2i.ZERO
	var count = 0
	for y in range(6):
		for x in range(7):
			if rows[y][x]=="B": origin=Vector2i(x,y)
			if rows[y][x] in "1234": count+=1
	landscape(route_index)
	masthead(route_index)
	board_base(route_index)
	things(rows,origin,0,count)
	rect(Vector2(872,103),Vector2(435,673),24,CREAM,INK,3)
	middle(Vector2(1090,165),"S T A R T E R    /    %02d" % (route_index+1),22,MINT,370,true)
	middle(Vector2(1090,230),entry[0] if cn else entry[1],39,INK,360)
	bee(Vector2(1090,348),2.15)
	middle(Vector2(1090,504),lang("起始工程 · 仅供查看地图","Map viewer only"),23,MINT,380)
	middle(Vector2(1090,563),lang("左右键浏览 16 关，L 切换语言。","Left / Right: 16 layouts. L: language."),19,INK,390)
	middle(Vector2(1090,599),lang("需要根据 BRIEF.md 实现投递规则。","Implement flight rules per BRIEF.md."),19,INK,390)
	middle(Vector2(1090,682),lang("邮票 %d    /    花朵 %d","Stamps %d    /    Blooms %d") % [entry[2],count],21,SKY_INK,380)
