extends SceneTree

## DÖRT KÖŞE bake'i (küçük arena, 2026-11-29): res://harita/dort_kose.tmx (tools/dort_kose/gen_dort_kose.py --write üretir) -> YATI ->
## res://scenes/dort_kose_baked.tscn. Harita ana haritanın karolarıyla ve katman ADLARIYLA kurulu: her katman ana haritanın
## (scenes/harita_baked.tscn) AYNI yoldaki düğümünün materyalini + görünüm özelliklerini alır (zemin, plato, çiçek / ot sallanması);
## ana haritada olmayan "Dış orman 5/6" "Dış orman 1"inkini alır. Görünmez engel karosu (341) "Orman parçaları"nda kaya yamaçla aynı
## katmanda (saydam karo: çizimde görünmez, hücre sorgusunda dolu), katman görünür kalır.
## Kullanım: Godot --headless --path . -s tools/dort_kose/bake_dort_kose.gd

const TMX_PATH := "res://harita/dort_kose.tmx"
const OUT_PATH := "res://scenes/dort_kose_baked.tscn"
const MAIN_BAKED := "res://scenes/harita_baked.tscn"
const CARRY_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask", "modulate", "self_modulate"]


func _init() -> void:
	var creator: RefCounted = (preload("res://addons/YATI/TilemapCreator.gd") as GDScript).new()
	var root: Node = creator.create(TMX_PATH) as Node
	if root == null:
		printerr("Dört Köşe bake başarısız: TilemapCreator boş döndü")
		quit(1)
		return
	root.name = "Harita"
	var main_root: Node = (load(MAIN_BAKED) as PackedScene).instantiate()
	var carried := 0
	## gruplar (Node2D) + katmanlar: aynı yol ana haritada varsa onunki
	for n: Node in root.find_children("*", "", true, false):
		var path := String(root.get_path_to(n))
		var src: Node = main_root.get_node_or_null(path)
		if src == null and path.begins_with("Orman parçaları/Dış orman"):
			src = main_root.get_node_or_null("Orman parçaları/Dış orman 1")
		carried += _carry(src, n)
	for l: Node in root.find_children("*", "TileMapLayer", true, false):
		(l as TileMapLayer).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main_root.free()
	_set_owner(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	root.free()
	if err != OK:
		printerr("Dört Köşe bake başarısız: pack %s" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, OUT_PATH)
	if err != OK:
		printerr("Dört Köşe bake başarısız: kayıt %s" % err)
		quit(1)
		return
	print("Dört Köşe bake tamamlandı: %s (ana haritadan taşınan materyal: %d)" % [OUT_PATH, carried])
	quit(0)


func _carry(src: Node, dst: Node) -> int:
	if src == null or dst == null:
		return 0
	var n := 0
	if ("material" in src) and src.material != null:
		dst.material = (src.material as Material).duplicate()
		dst.use_parent_material = false
		n += 1
	for p: String in CARRY_PROPS:
		if (p in src) and (p in dst):
			dst.set(p, src.get(p))
	return n


func _set_owner(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_owner(c, owner_node)
