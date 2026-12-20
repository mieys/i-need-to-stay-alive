extends SceneTree

## Karakter ayak ölçümü (2026-12-10): her karakterin yürüme/durma karelerinde görünen EN ALT opak satırın (ayak tabanı) oyuncu düğümüne göre
## dünya y'sini ölçer ve derinlik sisteminin sabit ayak noktasıyla (depth_occluders FEET_OFFSET) karşılaştırır.
## Kullanım: Godot --headless --path . -s res://tools/derinlik/karakter_ayak_olcum.gd


func _initialize() -> void:
	var chars: GDScript = load("res://scripts/characters.gd")
	var es: GDScript = load("res://scripts/entity_scale.gd")
	var size: float = float(es.get_script_constant_map()["SIZE"])
	var feet_off: float = float((load("res://scripts/depth_occluders.gd") as GDScript).get_script_constant_map()["FEET_OFFSET"])
	var defs: Dictionary = chars.get_script_constant_map()["DEFS"]
	print("AYAK FEET_OFFSET=%.2f SIZE=%.4f" % [feet_off, size])
	for id: int in defs:
		var def: Dictionary = chars.call("get_def", id)
		var sf := load(String(def.get("frames", ""))) as SpriteFrames
		if sf == null:
			continue
		var sc: Vector2 = Vector2(def.get("scale", Vector2(1, 1))) * size
		var off: Vector2 = def.get("offset", Vector2(0, -1.8))
		var worst: float = -1.0e9
		var med: Array[float] = []
		for an: StringName in sf.get_animation_names():
			var a: String = String(an)
			if not (a.begins_with("idle") or a.begins_with("walk") or a.begins_with("run")):
				continue
			for f in sf.get_frame_count(an):
				var tex: Texture2D = sf.get_frame_texture(an, f)
				if tex == null:
					continue
				var img: Image = tex.get_image()
				if img == null or img.is_empty():
					continue
				if img.is_compressed():
					img.decompress()
				var used: Rect2i = img.get_used_rect()
				var bottom: float = float(used.end.y) - float(img.get_height()) * 0.5
				var feet_y: float = (off.y + bottom) * sc.y
				worst = maxf(worst, feet_y)
				med.append(feet_y)
		if med.is_empty():
			continue
		med.sort()
		var m: float = med[med.size() / 2]
		print("AYAK id=%d ad=%s görünen_ayak(medyan)=%.2f en_alt=%.2f fark(medyan-FEET)=%+.2f gölge_y=%s" % [id, def.get("name", "?"), m, worst,
			m - feet_off, str(def.get("ground_shadow_y", "-"))])
	quit()
