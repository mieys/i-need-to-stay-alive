extends SceneTree

## AYAZ ZİRVESİ (kis_ada) bake'i (2026-12-05): res://harita/kis_ada.tmx (tools/kis_ada/gen_kis_ada.py --write üretir) -> YATI ->
## res://scenes/kis_ada_baked.tscn. Ayaz Dağı bake'i (tools/kis/bake_kis.gd) + adaların EV grubu (bake_bataklik_ada.gd gibi ana haritadan):
##  - "Yer/Kar 0..1" (düzlük + dağın tepesi) + "Yer/Kar ayak 1" (duvar dibindeki kar yığını) + "Yer/Leke" + "Yer/Kar süsleri":
##    scenes/kis_zemin.gdshader (madde 630; Ayaz Dağı'nın karı);
##  - "Yer/Uçurum 0..1" (türetilmiş Flying Islands yüzü, harita/kis/k_ucurum.png): malzemesiz (oyunda map_color_grade düz renk ayarını takar);
##  - ağaç / ot / çiçek / y-sıralı nesne katmanları + "Shader Eklenecek" grubu + "ev" grubu: ana haritanın aynı adlı düğümlerinden
##    (materyal + görünüm); "Ağaç 1..7" ana haritanın "Ağaç 0"ınkini, "Kayalar 1..3" "Animasyonsuz çalılar"ınkini alır;
##  - "Orman parçaları/Orman parçaları" (herkese engel: uçurumun altı) + "Orman parçaları/Sis ormanı" (yalnız oyuncuya engel: uçurum yüzü +
##    dağ, profil "ormandan_gelir"): görünmez (saydam karolar, hücre sorguları çalışır).
## Boş hücrelerde karo yok: arkada scripts/gok_arka.gd'nin göğü görünür.
## Kullanım: Godot --headless --path . -s tools/kis_ada/bake_kis_ada.gd   (önce yeni PNG'ler için --headless --import)

const TMX_PATH := "res://harita/kis_ada.tmx"
const OUT_PATH := "res://scenes/kis_ada_baked.tscn"
const MAIN_BAKED := "res://scenes/harita_baked.tscn"
const GROUND_SHADER := "res://scenes/kis_zemin.gdshader"
## dağ TEK dik duvar (kullanıcı 2026-12-05: "katman katman artışı sevmedim"): yalnız düzlük (0) + dağın tepesi (1)
const GROUND_LAYERS: PackedStringArray = ["Yer/Kar 0", "Yer/Kar 1", "Yer/Kar ayak 1", "Yer/Leke", "Yer/Kar süsleri"]
const CARRY_FROM_MAIN: PackedStringArray = ["Shader Eklenecek", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar",
	"Shader Eklenecek/Çalılar1", "Shader Eklenecek/Animasyonsuz çalılar"]
const OBJECT_EXTRA: PackedStringArray = ["Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3"]
const HOUSE_FROM_MAIN: PackedStringArray = ["ev", "ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1"]
const CARRY_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask"]
const HOUSE_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask", "modulate", "self_modulate"]
const HIDDEN: PackedStringArray = ["Orman parçaları/Orman parçaları", "Orman parçaları/Sis ormanı"]


func _init() -> void:
	var creator: RefCounted = (preload("res://addons/YATI/TilemapCreator.gd") as GDScript).new()
	var root: Node = creator.create(TMX_PATH) as Node
	if root == null:
		printerr("Ayaz Zirvesi bake başarısız: TilemapCreator boş döndü")
		quit(1)
		return
	root.name = "Harita"
	var main_root: Node = (load(MAIN_BAKED) as PackedScene).instantiate()
	var carried := 0
	for path: String in CARRY_FROM_MAIN:
		carried += _carry(main_root.get_node_or_null(path), root.get_node_or_null(path), CARRY_PROPS)
	var obj_src: Node = main_root.get_node_or_null("Shader Eklenecek/Animasyonsuz çalılar")
	for path: String in OBJECT_EXTRA:
		carried += _carry(obj_src, root.get_node_or_null(path), CARRY_PROPS)
	for path: String in HOUSE_FROM_MAIN:
		if root.get_node_or_null(path) == null:
			printerr("UYARI: ev düğümü yok: %s" % path)
		carried += _carry(main_root.get_node_or_null(path), root.get_node_or_null(path), HOUSE_PROPS)
	var tree_src: Node = main_root.get_node_or_null("Shader Eklenecek/Ağaç 0")
	var trees := root.get_node_or_null("Shader Eklenecek")
	if trees != null:
		for child in trees.get_children():
			if String(child.name).begins_with("Ağaç"):
				carried += _carry(tree_src, child, CARRY_PROPS)
	var gm := ShaderMaterial.new()
	gm.shader = load(GROUND_SHADER)
	for path: String in GROUND_LAYERS:
		var l := root.get_node_or_null(path) as TileMapLayer
		if l == null:
			printerr("UYARI: kar katmanı yok: %s" % path)
			continue
		l.material = gm
		l.use_parent_material = false
	for path: String in HIDDEN:
		var wall := root.get_node_or_null(path) as TileMapLayer
		if wall == null:
			printerr("UYARI: engel katmanı yok: %s" % path)
		else:
			wall.visible = false
	for l: Node in root.find_children("*", "TileMapLayer", true, false):
		(l as TileMapLayer).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main_root.free()
	_set_owner(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	root.free()
	if err != OK:
		printerr("Ayaz Zirvesi bake başarısız: pack %s" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, OUT_PATH)
	if err != OK:
		printerr("Ayaz Zirvesi bake başarısız: kayıt %s" % err)
		quit(1)
		return
	print("Ayaz Zirvesi bake tamamlandı: %s (ana haritadan taşınan materyal/özellik: %d)" % [OUT_PATH, carried])
	quit(0)


func _carry(src: Node, dst: Node, props: PackedStringArray) -> int:
	if src == null or dst == null:
		return 0
	var n := 0
	if ("material" in src) and src.material != null:
		dst.material = (src.material as Material).duplicate()
		dst.use_parent_material = false
		n += 1
	for p: String in props:
		if (p in src) and (p in dst):
			dst.set(p, src.get(p))
	return n


func _set_owner(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_owner(c, owner_node)
