extends SceneTree

## Her karakterin idle_down klibinin TÜM karelerindeki dolu piksel kutusu (sanat px) - seçim ekranı vitrin ölçeği için.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var chars: GDScript = load("res://scripts/characters.gd")
	var defs: Dictionary = chars.get("DEFS")
	for id in defs:
		var def: Dictionary = defs[id]
		var fr := load(str(def.get("frames", ""))) as SpriteFrames
		if fr == null:
			continue
		var anim: StringName = &"idle_down"
		var u := Rect2i()
		var first := Rect2i()
		var fs := Vector2.ZERO
		for i in fr.get_frame_count(anim):
			var t: Texture2D = fr.get_frame_texture(anim, i)
			fs = t.get_size()
			var r: Rect2i = t.get_image().get_used_rect()
			if i == 0:
				first = r
				u = r
			else:
				u = u.merge(r)
		print("OLC %d %s kare=%s klip=%d birlesik=%s ilk=%s" % [id, def.get("name"), fs, fr.get_frame_count(anim), u, first])
	print("BITTI")
	quit(0)
