extends SceneTree
## Pişmiş haritada kaynağında karşılığı olmayan (çizilmeyen) hücreler: kaynak yok / atlas karosu yok.
func _initialize() -> void:
	var h: Node = (load("res://scenes/harita_baked.tscn") as PackedScene).instantiate()
	for n: Node in h.find_children("*", "TileMapLayer", true, false):
		var l := n as TileMapLayer
		var bad := []
		for c: Vector2i in l.get_used_cells():
			var sid := l.get_cell_source_id(c)
			var s := l.tile_set.get_source(sid) as TileSetAtlasSource if l.tile_set.has_source(sid) else null
			if s == null or not s.has_tile(l.get_cell_atlas_coords(c)):
				bad.append([c, sid, l.get_cell_atlas_coords(c)])
		if not bad.is_empty():
			print("BOS ", h.get_path_to(l), " ", bad.size(), " ", bad.slice(0, 12))
	quit()
