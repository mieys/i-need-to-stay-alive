extends SceneTree
## `--headless --fixed-fps 20` ile koş (gerçek zamandan hızlı akar). Bütün hikayeyi oynatır; hikaye sürerken oyunun arka planda ürettiği düğümleri ve değişen sayaçları yazar.

func _init() -> void:
	_go.call_deferred()


func _snap(main: Node) -> Dictionary:
	var out: Dictionary = {}
	for path: String in [".", "Harita", "HUD"]:
		var n: Node = main.get_node_or_null(path)
		if n != null:
			for c: Node in n.get_children():
				out[c.get_instance_id()] = "%s/%s (%s)" % [path, c.name, (c.get_script() as Script).resource_path.get_file() if c.get_script() != null else c.get_class()]
	return out


func _go() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	load("res://scripts/meta_progress.gd").call("set_path_override", "user://sizinti_meta.cfg")
	load("res://scripts/house_intro.gd").set("story_override", 1)
	gm.set("selected_map", "dort_kose")
	gm.set("selected_char_id", 1)
	gm.set("run_record_suppressed", true)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	while not bool(gm.get("story_active")):
		await process_frame
	await process_frame
	var before: Dictionary = _snap(main)
	var seen: Dictionary = {}
	var g0: Array = [gm.get("gold"), gm.get("game_time")]
	var t0: int = Time.get_ticks_msec()
	while bool(gm.get("story_active")) and Time.get_ticks_msec() - t0 < 80000:
		paused = false
		var now: Dictionary = _snap(main)
		for id: int in now:
			if not before.has(id) and not seen.has(id):
				seen[id] = now[id]
				print("YENI ", now[id])
		await process_frame
	print("BITTI sure ", (Time.get_ticks_msec() - t0) / 1000.0, " acik=", gm.get("story_active"), " altin/zaman ", g0, " -> ", [gm.get("gold"), gm.get("game_time")])
	for i in 80:
		paused = false
		await process_frame
	var after: Dictionary = _snap(main)
	for id: int in seen:
		if after.has(id):
			print("KALDI ", after[id])
	print("KALAN TARAMASI BITTI")
	for s: Dictionary in main.get_node("WorldEventManager").get("_slots") if main.has_node("WorldEventManager") else []:
		print("GOREV ", s.get("state"), " ", s.get("timer"))
	var tm: Node = main.find_child("TravelingMerchant*", true, false)
	print("TUCCAR ", tm.get("_active") if tm != null else "yok", " ", tm.get("_cooldown_timer") if tm != null else "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sizinti_meta.cfg"))
	quit()
