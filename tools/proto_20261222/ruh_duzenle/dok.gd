extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	(load("res://scripts/localization.gd") as GDScript).call("apply", "tr")
	var MU: GDScript = load("res://scripts/meta_upgrades.gd")
	var TV: GDScript = load("res://scripts/ruh_tree_view.gd")
	var SI: GDScript = load("res://scripts/stat_icon.gd") if ResourceLoader.exists("res://scripts/stat_icon.gd") else TV.get_script_constant_map()["StatIconRef"]
	var out: Dictionary = {"rows": [], "cards": {}, "icons": {}}
	for i in MU.PATH_ROWS.size():
		out["rows"].append({"lv": MU.path_row_level(i), "cards": MU.PATH_ROWS[i]["nodes"]})
	for n: Dictionary in MU.nodes():
		var id: String = str(n["id"])
		if id == "root":
			continue
		var desc: String = MU.path_text(id)
		var stat: String = str(n.get("stat", ""))
		if desc == "" and stat == "":
			var parts: Array = []
			for l: Array in MU.line_texts(id):
				parts.append(str(l[1]))
			desc = ". ".join(parts) + "."
		var nn: Dictionary = MU.node(id)
		out["cards"][id] = {"icon": str(nn.get("icon", "")), "name": str(nn.get("name", "")), "desc": desc, "stat": stat,
				"val": MU.format_value(stat, MU.stat_at(id, MU.max_rank(id))) if stat != "" else ""}
	var names: Array = (SI.get_script_constant_map()["ICON_PATHS"] as Dictionary).keys()
	names.append("soul")
	for ic: String in names:
		var t: Texture2D = TV.icon_texture(ic)
		if t != null:
			var im: Image = t.get_image()
			if im.is_compressed():
				im.decompress()
			out["icons"][ic] = Marshalls.raw_to_base64(im.save_png_to_buffer())
	var f := FileAccess.open(OS.get_environment("DOK_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("DOK ", out["cards"].size(), " ", out["icons"].size())
	quit()
