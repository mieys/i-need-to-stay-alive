extends SceneTree

## Dünya noktasında (main.tscn'deki gibi Harita (-2, 21) ofsetiyle) hangi TileMapLayer'ın hangi karoyu çizdiğini yazar.
## Kullanım: Godot --headless --path . -s tools/harita_tarama/nokta_sorgu.gd -- [sahne=res://scenes/harita_baked.tscn] x,y x,y ...

func _initialize() -> void:
	var scene_path := "res://scenes/harita_baked.tscn"
	var pts: Array[Vector2] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("sahne="):
			scene_path = a.substr(6)
		elif a.contains(","):
			var p := a.split(",")
			pts.append(Vector2(float(p[0]), float(p[1])))
	var harita: Node2D = (load(scene_path) as PackedScene).instantiate()
	if scene_path.ends_with("harita_baked.tscn"):
		harita.position = Vector2(-2, 21)
	root.add_child(harita)
	for w: Vector2 in pts:
		print("== nokta ", w)
		for n: Node in harita.find_children("*", "TileMapLayer", true, false):
			var l := n as TileMapLayer
			var c: Vector2i = l.local_to_map(l.to_local(w))
			var sid := l.get_cell_source_id(c)
			if sid == -1:
				continue
			var src_name := ""
			var s := l.tile_set.get_source(sid)
			if s is TileSetAtlasSource and (s as TileSetAtlasSource).texture:
				src_name = (s as TileSetAtlasSource).texture.resource_path.get_file()
			print("  %s hucre %s kaynak %d (%s) atlas %s alt %d z %d mat %s" % [harita.get_path_to(l), c, sid, src_name, l.get_cell_atlas_coords(c), l.get_cell_alternative_tile(c), l.z_index, l.material.get_class() if l.material else "-"])
	quit()
