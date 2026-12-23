extends SceneTree

const FX := preload("res://tools/proto_20261223/evcil_fok/dalga_fx.gd")
const DIRS := {"e": Vector2(1, 0), "se": Vector2(1, 1), "s": Vector2(0, 1), "ne": Vector2(1, -1), "n": Vector2(0, -1)}
const FRAMES := 35
const SIZE := 160
var fx: Node2D
var mode := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_environment("EV_DIR").replace("\\", "/")
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var pen := Node2D.new()
	vp.add_child(pen)
	fx = Node2D.new()
	fx.set_script(FX)
	fx.kind = "A"
	fx._len = 192.0
	pen.draw.connect(_paint.bind(pen))
	for d: String in DIRS:
		fx._u = (DIRS[d] as Vector2).normalized()
		fx._n = Vector2(-fx._u.y, fx._u.x)
		for m: String in ["wave", "foot"]:
			mode = m
			for f in FRAMES:
				fx.t = 0.44 + (f + 0.5) / 30.0
				fx._o = Vector2(SIZE, SIZE) * 0.5 - fx._u * fx._head()
				await _grab(vp, pen, "%s/%s_%s_%02d.png" % [out, m, d, f])
	mode = "splash"
	for f in 10:
		fx.t = 0.44 + (f + 0.5) / 30.0
		await _grab(vp, pen, "%s/splash_x_%02d.png" % [out, f])
	print("SHOT bitti")
	fx.free()
	quit(0)


func _grab(vp: SubViewport, pen: Node2D, path: String) -> void:
	pen.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)


func _paint(pen: Node2D) -> void:
	if mode == "splash":
		fx._crown(pen, Vector2(SIZE, SIZE) * 0.5, 12.0, (fx.t - 0.44) / 0.34, 1.0)
	elif mode != "":
		fx._breaker(pen, mode == "foot")
