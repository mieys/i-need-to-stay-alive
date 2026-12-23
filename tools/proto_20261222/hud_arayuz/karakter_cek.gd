extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var dir: String = OS.get_environment("HUDA_DIR").path_join("karakter")
	DirAccess.make_dir_recursive_absolute(dir)
	var chars: GDScript = load("res://scripts/characters.gd")
	for id in [2, 0, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]:
		var fr: SpriteFrames = load(str((chars.call("get_def", id) as Dictionary).get("frames", ""))) as SpriteFrames
		if id == 2:
			print("KAR ANIM ", fr.get_animation_names())
		for an in fr.get_animation_names():
			if not (str(an).begins_with("idle") or str(an).begins_with("walk") or str(an).begins_with("run")):
				continue
			for i in fr.get_frame_count(an):
				var img: Image = fr.get_frame_texture(an, i).get_image()
				if img.is_compressed():
					img.decompress()
				img.save_png(dir.path_join("%d_%s_%d.png" % [id, an, i]))
	print("BITTI")
	quit(0)
