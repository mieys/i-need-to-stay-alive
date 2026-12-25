extends SceneTree
## `--headless --fixed-fps 20` ile koş. Saldırı sahnesindeki her kukla yaratık için: en uzun yerinde sayma, en uzun aynı kare ve ayak yüksekliği. 0.4 sn'yi geçen "DONDU" yazar.

const LIMIT := 0.4


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	load("res://scripts/meta_progress.gd").call("set_path_override", "user://donma_meta.cfg")
	load("res://scripts/house_intro.gd").set("story_override", 1)
	load("res://scripts/story/story_dort_kose.gd").set("only", PackedStringArray(["dawn"]))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_char_id", 1)
	gm.set("run_record_suppressed", true)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	while not bool(gm.get("story_active")):
		await process_frame
	var d: Node = main.find_child("StoryDirector*", true, false)
	if d == null:
		for n: Node in root.find_children("*", "", true, false):
			if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("story_director.gd"):
				d = n
	print("yonetmen ", d)
	var log: Dictionary = {}
	var dt: float = 0.05
	var feet: Dictionary = {}
	var clock: float = 0.0
	while bool(gm.get("story_active")) and clock < 60.0 and is_instance_valid(d):
		paused = false
		clock += dt
		for p: Variant in d.get("_waders"):
			if not is_instance_valid(p) or not (p as Node2D).is_inside_tree():
				continue
			var id: int = p.get_instance_id()
			var body: Node = p.get("body") if p.get("body") != null else p.get("frames")
			var tex: Texture2D = p.get("tex_walk")
			var kind: String = tex.resource_path.get_file() if tex != null else "anim"
			var r: Dictionary = log.get(id, {"kind": kind, "t0": clock, "pos": p.position, "f": -1, "ps": 0.0, "fs": 0.0, "pm": 0.0, "fm": 0.0, "from": p.position})
			r["ps"] = r["ps"] + dt if (r["pos"] as Vector2).distance_to(p.position) < 0.05 else 0.0
			r["fs"] = r["fs"] + dt if int(body.get("frame")) == int(r["f"]) else 0.0
			r["pm"] = maxf(r["pm"], r["ps"])
			r["fm"] = maxf(r["fm"], r["fs"])
			r["pos"] = p.position
			r["f"] = int(body.get("frame"))
			r["t1"] = clock
			log[id] = r
			if not feet.has(kind) and tex != null:
				var img: Image = tex.get_image()
				if img.is_compressed():
					img.decompress()
				var c: int = p.get("cell")
				var u: Rect2i = img.get_region(Rect2i(0, c * 2, c, c)).get_used_rect()
				var b: Sprite2D = body
				feet[kind] = (b.position.y + (b.offset.y + u.end.y - c * 0.5) * b.scale.y) * p.scale.y
		await process_frame
	for id: int in log:
		var r: Dictionary = log[id]
		print("DONDU " if r["pm"] > LIMIT or r["fm"] > LIMIT else "iyi   ", r["kind"], " sure %.1f-%.1f  yer %.2f  kare %.2f  %s -> %s" % [r["t0"], r["t1"], r["pm"], r["fm"], (r["from"] as Vector2).round(), (r["pos"] as Vector2).round()])
	print("AYAK ", feet)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://donma_meta.cfg"))
	quit()
