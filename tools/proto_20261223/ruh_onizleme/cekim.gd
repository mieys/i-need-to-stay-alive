extends SceneTree

## Ruh Magazasi onizleme denetimi: ana menu -> magaza; RUH_PLAN ("char:3,weapon:yay,sk:2,page:keys") adimlari, her adimda ekran + olcum.

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/proto_20261223/ruh_onizleme/out")


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void:
		print("RUH zaman_asimi")
		quit(1))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var mp: GDScript = load("res://scripts/meta_progress.gd")
	mp.call("set_path_override", "user://ruh_cekim.cfg")
	mp.call("set_unlock_all", false)
	for _i in range(4):
		mp.call("grant_victory")
	var tag: String = OS.get_environment("RUH_TAG")
	var menu: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await _wait(1.0)
	var gm: Node = root.get_node("GameManager")
	var before: Dictionary = _snap(gm)
	menu.call("_on_soul_shop_pressed")
	var shop: CanvasLayer = null
	for c: Node in menu.get_children():
		if c is CanvasLayer and c.has_signal("closed"):
			shop = c
	await _wait(1.0)
	var i: int = 0
	for step: String in OS.get_environment("RUH_PLAN").split(",", false):
		var p: PackedStringArray = step.split(":")
		match p[0]:
			"page":
				shop.call("_on_tab_pressed", p[1])
			"sk":
				for b: Node in shop.find_children("*", "Button", true, false):
					if b.has_meta("sid") and str(b.get_meta("sid")) == "sk:" + p[1]:
						(b as Button).pressed.emit()
						break
			_:
				if str(shop.get("_page")) != p[0]:
					shop.call("_on_tab_pressed", p[0])
				for it: Dictionary in shop.call("_items"):
					if str(it["kind"]) == p[0] and str(it["key"]) == p[1]:
						shop.call("_select", it)
						break
		await _wait(float(p[2]) if p.size() > 2 else 3.0)
		var sc: Variant = shop.get("_showcase")
		if sc is Control and is_instance_valid(sc):
			print("RUH %s gorunur=%s hazir=%s demo=%s rect=%s" % [step, sc.is_visible_in_tree(), sc.call("is_ready_world"), sc.get("_running"), sc.get_global_rect()])
		await _shot("%s_%02d_%s" % [tag, i, step.replace(":", "-")])
		i += 1
	shop.call("_on_close_pressed")
	await _wait(0.5)
	var after: Dictionary = _snap(gm)
	var diff: Array = []
	for k: String in before:
		if typeof(before[k]) != typeof(after[k]) or before[k] != after[k]:
			diff.append("%s: %s -> %s" % [k, str(before[k]).left(60), str(after[k]).left(60)])
	print("RUH kapandi current_scene=%s fark=%s" % [current_scene, diff])
	print("RUH kok=%s" % [root.get_children().map(func(n: Node) -> String: return str(n.name)).slice(-6)])
	await _shot(tag + "_99_menu")
	quit(0)


func _snap(o: Object) -> Dictionary:
	var out: Dictionary = {}
	for prop: Dictionary in o.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = o.get(prop["name"])
		out[prop["name"]] = v.duplicate(true) if v is Array or v is Dictionary else v
	return out
