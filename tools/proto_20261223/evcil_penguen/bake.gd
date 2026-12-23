extends SceneTree

const FX := preload("res://tools/proto_20261223/evcil_penguen/kayak_fx.gd")
const DIRS := {"e": Vector2(1, 0), "se": Vector2(1, 1), "s": Vector2(0, 1), "ne": Vector2(1, -1), "n": Vector2(0, -1)}
const LEN := 192.0
var _out: String = OS.get_environment("EV_DIR").replace("\\", "/")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	for d: String in OS.get_environment("EV_DIRS").split(","):
		var fx := Node2D.new()
		fx.set_script(FX)
		world.add_child(fx)
		var u: Vector2 = Vector2.RIGHT if d == "halka" else (DIRS[d] as Vector2).normalized()
		fx.kind = "A"
		fx.from = Vector2(400, 300)
		fx.to = fx.from + u * LEN * FX.TEXEL
		fx.start(world)
		var n: int = 68
		if d == "halka":
			n = 20
			fx._next = 1.0e9
			fx._hits[world] = [0.0, Vector2(168, 168), 0.3]
		for f in n:
			for z in 2:
				fx.step(1.0 / 60.0)
			await process_frame
			await RenderingServer.frame_post_draw
			for g: String in ["ice", "haze", "smoke", "top"]:
				(fx._pen[g].get_parent() as SubViewport).get_texture().get_image().save_png("%s/%s_%s_%02d.png" % [_out, d, g, f])
		fx.pet.queue_free()
		fx.queue_free()
		await process_frame
	print("SHOT bitti")
	quit(0)
