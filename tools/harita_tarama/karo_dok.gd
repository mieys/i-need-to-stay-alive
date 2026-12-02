extends SceneTree
## Katmandaki hücrenin karo görüntüsünü (pişmiş sahnedeki gömülü dokudan) out/karo_<i>.png'ye yazar + renk özeti. Argüman: "katman" x,y ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var h: Node = (load("res://scenes/harita_baked.tscn") as PackedScene).instantiate()
	var l := h.get_node(a[0]) as TileMapLayer
	for i in range(1, a.size()):
		var p := a[i].split(",")
		var c := Vector2i(int(p[0]), int(p[1]))
		var sid := l.get_cell_source_id(c)
		var src := l.tile_set.get_source(sid) as TileSetAtlasSource
		var co := l.get_cell_atlas_coords(c)
		var img := src.texture.get_image()
		if img.is_compressed():
			img.decompress()
		var r := src.get_tile_texture_region(co)
		var t := img.get_region(r)
		t.save_png(ProjectSettings.globalize_path("res://tools/harita_tarama/out/karo_%d.png" % i))
		print("KARO ", c, " src ", sid, " ", src.texture.resource_path, " atlas ", co, " region ", r, " px00 ", t.get_pixel(0, 0), " px88 ", t.get_pixel(8, 8), " tex ", img.get_size())
	quit()
