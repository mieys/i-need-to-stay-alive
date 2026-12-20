extends SceneTree


func _init() -> void:
	var map: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	var region := Rect2i(124, 88, 27, 16)
	var out: Array = []
	var stack: Array = [map]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		var kids: Array = n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.push_front(kids[i])
		if not n is TileMapLayer or not (n as TileMapLayer).visible:
			continue
		var l := n as TileMapLayer
		var ts: TileSet = l.tile_set
		for c: Vector2i in l.get_used_cells():
			if not region.has_point(c):
				continue
			var sid: int = l.get_cell_source_id(c)
			var src := ts.get_source(sid) as TileSetAtlasSource
			if src == null:
				continue
			var at: Vector2i = l.get_cell_atlas_coords(c)
			var r: Rect2i = src.get_tile_texture_region(at)
			var alt: int = l.get_cell_alternative_tile(c)
			var td: TileData = src.get_tile_data(at, alt & 0xFFF)
			var o: Vector2i = td.texture_origin if td != null else Vector2i.ZERO
			out.append({"layer": str(map.get_path_to(l)), "c": [c.x, c.y], "tex": src.texture.resource_path,
				"r": [r.position.x, r.position.y, r.size.x, r.size.y], "o": [o.x, o.y], "alt": alt, "z": l.z_index})
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify({"region": [region.position.x, region.position.y, region.size.x, region.size.y], "tiles": out}))
	f.close()
	map.free()
	quit()
