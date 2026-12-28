extends SceneTree
const SCENE = preload("res://main.tscn")
var game
var folder: String
var errors := 0

func _initialize():
	run.call_deferred()

func save(label: String):
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var target = folder.path_join(label+".png")
	var err = image.save_png(target)
	if err != OK: errors += 1
	print(label," ",image.get_size()," saved=",err==OK)

func run():
	var args = OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]) or DisplayServer.get_name()=="headless":
		printerr("Use a graphical session and pass -- <absolute output directory>")
		quit(2)
		return
	folder = args[0]
	game = SCENE.instantiate()
	root.add_child(game)
	await process_frame
	print("supports Chinese ",game.supports_zh())
	await save("01-clover")
	game.command("R")
	game.command("hint")
	await save("02-hint")
	game.mail.open(3)
	game.command("hint")
	await save("03-windleaf")
	game.mail.open(5)
	game.command("hint")
	await save("03-honey")
	game.mail.open(7)
	game.cn=false
	game.queue_redraw()
	await save("04-last-light-en")
	for d in "DDRUDLRURDUR": game.command(d)
	await save("05-complete-en")
	game.cn = game.supports_zh()
	game.mail.open(0)
	for d in "UDUDUD": game.command(d)
	await save("06-postage")
	quit(1 if errors else 0)
