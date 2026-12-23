extends SceneTree

## Eski _draw efekti (tools/fx_bake_src) ile yeni sprite sayfası kabuğunu YAN YANA aynı yaşta çizer, tek küçük PNG yazar.
## Ortam: CMP_PAIRS = "ad|eski_sahne|yeni_sahne~..." , CMP_AGES = "0.05,0.12,0.25" (sn), CMP_OUT = png yolu.
## Çalıştırma: tools/bake_draw_fx/run_hidden.ps1 -Script res://tools/bake_draw_fx/compare.gd -Extra "--fixed-fps 60" -Res 900x500

const FPS := 60.0

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var pairs: PackedStringArray = OS.get_environment("CMP_PAIRS").split("~", false)
	var ages: PackedStringArray = OS.get_environment("CMP_AGES").split(",", false)
	var out: String = OS.get_environment("CMP_OUT")
	var cell := 190.0
	var w: int = int(cell * ages.size() * 2.0)
	var h: int = int(cell * pairs.size())
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color8(86, 120, 70)
	bg.size = Vector2(w, h)
	vp.add_child(bg)
	var host := Node2D.new()
	host.scale = Vector2(2, 2)
	vp.add_child(host)
	var jobs: Array = []
	var max_f: int = 0
	for ai in range(ages.size()):
		max_f = maxi(max_f, int(round(float(ages[ai]) * FPS)))
	for pi in range(pairs.size()):
		var parts: PackedStringArray = pairs[pi].split("|")
		for ai in range(ages.size()):
			for side in range(2):
				var f: int = max_f - int(round(float(ages[ai]) * FPS))
				var pos := Vector2(cell * (float(ai * 2 + side) + 0.5), cell * (float(pi) + 0.5))
				jobs.append([f, parts[1 + side], pos])
	for fr in range(max_f + 1):
		for j in jobs:
			if j[0] == fr:
				var n: Node = (load(j[1]) as PackedScene).instantiate()
				host.add_child(n)
				(n as Node2D).position = j[2] * 0.5
		if fr < max_f:
			await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	print("CMP saved ", out)
	quit()
