extends SceneTree

## Fragman "Evde aile" sahnesi (madde 793, tools/fragman/sahneler/ev_aile.tscn) yakalama: KAP_DIR/aile_<n>.png (1920x1080, 3 kare,
## kovalamaca hareketi görünsün diye aralıklı). Gizli masaüstünde: ev_run.ps1 -Script ev_aile_capture.gd -Label aile

var _dir: String = OS.get_environment("KAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var scene: Node = (load("res://tools/fragman/sahneler/ev_aile.tscn") as PackedScene).instantiate()
	vp.add_child(scene)
	await _wait(2.0)
	for i in 3:
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(_dir.path_join("aile_%d.png" % i))
		await _wait(0.7)
	print("KAP aile tamam")
	quit(0)
