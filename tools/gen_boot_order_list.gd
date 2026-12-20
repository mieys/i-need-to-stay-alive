extends SceneTree


const OUT := "res://scripts/boot_order_list.gd"
const SKIP: Array[String] = ["res://scripts/boot_screen.gd", "res://scripts/boot_art.gd", "res://scripts/boot_order_list.gd"]
const NO_DEP_EXT: Array[String] = ["png", "jpg", "webp", "svg", "wav", "mp3", "ogg", "ttf", "otf", "gdshader", "gdshaderinc"]


func _initialize() -> void:
	var data: PackedStringArray = data_paths()
	var f: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("extends RefCounted\n\n\nconst PATHS: Array[String] = [\n")
	for p: String in data:
		f.store_string("\t\"%s\",\n" % p)
	f.store_string("]\n")
	f.close()
	print("boot_order_list: ", data.size())
	quit()


static func data_paths() -> PackedStringArray:
	var boot: GDScript = load("res://scripts/boot_screen.gd")
	var seen: Dictionary = {}
	var order: PackedStringArray = PackedStringArray()
	for root_path: String in boot.boot_paths():
		var stack: Array = [[root_path, false]]
		while not stack.is_empty():
			var e: Array = stack.pop_back()
			var path: String = e[0]
			if e[1]:
				order.append(path)
				continue
			if seen.has(path) or SKIP.has(path) or not ResourceLoader.exists(path):
				continue
			seen[path] = true
			stack.append([path, true])
			if NO_DEP_EXT.has(path.get_extension().to_lower()):
				continue
			for dp: String in _deps(path):
				if dp != "" and not seen.has(dp):
					stack.append([dp, false])
	var data: PackedStringArray = PackedStringArray()
	for p: String in order:
		if not _needs_script(p, {}):
			data.append(p)
	return data


static func _needs_script(path: String, seen: Dictionary) -> bool:
	var ext: String = path.get_extension().to_lower()
	if ext == "gd":
		return true
	if NO_DEP_EXT.has(ext) or seen.has(path):
		return false
	seen[path] = true
	for dp: String in _deps(path):
		if dp != "" and _needs_script(dp, seen):
			return true
	return false


static func _deps(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if path.get_extension() != "gd":
		for d: String in ResourceLoader.get_dependencies(path):
			out.append(_dep_path(d))
		return out
	var src: String = FileAccess.get_file_as_string(path)
	var pre := RegEx.create_from_string("(?:preload\\(\\s*|extends\\s+)\"((?:res|uid)://[^\"]+)\"")
	for m: RegExMatch in pre.search_all(src):
		out.append(_dep_path(m.get_string(1)))
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\\n]|\\\\.)*\"")
	var code: String = strings.sub(src, "\"\"", true)
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var word := RegEx.create_from_string("\\b%s\\b" % c["class"])
		if str(c["path"]) != path and word.search(code):
			out.append(str(c["path"]))
	return out


static func _dep_path(d: String) -> String:
	var parts: PackedStringArray = d.split("::")
	var p: String = parts[parts.size() - 1] if parts.size() >= 3 else parts[0]
	if p.begins_with("uid://"):
		var id: int = ResourceUID.text_to_id(p)
		p = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
	return p
