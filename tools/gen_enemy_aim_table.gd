extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var rows: Dictionary = {}
	for f in DirAccess.get_files_at("res://scenes/creatures"):
		if not f.ends_with(".tscn"):
			continue
		var e: Node = (load("res://scenes/creatures/" + f) as PackedScene).instantiate()
		var spr: Sprite2D = e.get_node_or_null("Sprite2D") as Sprite2D
		if spr != null and "cell_size" in e:
			e.set("frame_sprite", spr)
			var tex: Texture2D = e.get("walk_texture") if e.get("walk_texture") else spr.texture
			if tex != null and tex.resource_path != "":
				e.call("_visual_bounds")
				var key: String = "%s|%d" % [tex.resource_path, int(e.get("cell_size"))]
				var used: Rect2i = (e.get("_visual_bounds_cache") as Dictionary).get(key, Rect2i())
				if used.size.x > 0:
					rows[key] = Vector2i(used.position.y, used.end.y)
		e.free()
	var keys: Array = rows.keys()
	keys.sort()
	var s: String = "extends RefCounted\n\n\nconst ROWS := {\n"
	for k: String in keys:
		s += "\t\"%s\": Vector2i(%d, %d),\n" % [k, rows[k].x, rows[k].y]
	s += "}\n"
	var out := FileAccess.open("res://scripts/enemy_aim_table.gd", FileAccess.WRITE)
	out.store_string(s)
	out.close()
	print("YAZILDI ", rows.size())
	quit()
