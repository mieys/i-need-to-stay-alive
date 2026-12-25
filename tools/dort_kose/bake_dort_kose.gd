extends SceneTree

## DÖRT KÖŞE bake'i (küçük arena, 2026-11-29): res://harita/dort_kose.tmx (tools/dort_kose/gen_dort_kose.py --write üretir) -> YATI ->
## res://scenes/dort_kose_baked.tscn. Harita ana haritanın karolarıyla ve katman ADLARIYLA kurulu: her katman ana haritanın
## (scenes/harita_baked.tscn) AYNI yoldaki düğümünün materyalini + görünüm özelliklerini alır (zemin, plato, çiçek / ot sallanması);
## ana haritada olmayan "Dış orman 5/6" "Dış orman 1"inkini alır. Görünmez engel karosu (341) "Orman parçaları"nda kaya yamaçla aynı
## katmanda (saydam karo: çizimde görünmez, hücre sorgusunda dolu), katman görünür kalır.
## Kullanım: Godot --headless --path . -s tools/dort_kose/bake_dort_kose.gd

var TMX_PATH := "res://harita/dort_kose.tmx"
var OUT_PATH := "res://scenes/dort_kose_baked.tscn"
const MAIN_BAKED := "res://scenes/harita_baked.tscn"
## üst çimen katmanı (madde 1540, cimen_patika.py): zemin çimeninin malzemesi, ton hafif koyu (ton derecesi, doygunluk, parlaklık)
const UST_CIMEN := "Yer/Zemin Çimen 2"
const UST_CIMEN_TON := Vector3(1.0, 0.99, 0.95)
## yaprak tutamları + filizler (yalnız ada): açık yeşili zemine yaklaştırır (NÖTR gri olmalı: renkli çarpan tonu hr_yesil_uyum aralığından çıkarır, yaprak kahve / adaçayı olur)
const YAPRAK_TON := {"Orman parçaları/Orman parçaları 3": Color(0.70, 0.70, 0.70), "Shader Eklenecek/Çalılar": Color(0.72, 0.72, 0.72)}
const CARRY_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask", "modulate", "self_modulate"]


func _init() -> void:
	if OS.get_cmdline_user_args().has("iki_ada"):
		TMX_PATH = "res://harita/iki_ada.tmx"
		OUT_PATH = "res://scenes/iki_ada_baked.tscn"
	elif OS.get_cmdline_user_args().has("kale_vadisi"):  ## Kale Kuşatması haritası (tools/kale_vadisi/gen_kale_vadisi.py)
		TMX_PATH = "res://harita/kale_vadisi.tmx"
		OUT_PATH = "res://scenes/kale_vadisi_baked.tscn"
	elif OS.get_cmdline_user_args().has("antrenman"):  ## karakter seçimi önizlemesinin antrenman alanı (tools/antrenman/gen_antrenman.py)
		TMX_PATH = "res://harita/antrenman.tmx"
		OUT_PATH = "res://scenes/antrenman_baked.tscn"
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
		if path == UST_CIMEN:
			src = main_root.get_node_or_null("Yer/Zemin Çimen")
		carried += _carry(src, n)
		if path == UST_CIMEN:
			((n as TileMapLayer).material as ShaderMaterial).set_shader_parameter("cim_renk_donus", UST_CIMEN_TON)
		if YAPRAK_TON.has(path) and TMX_PATH.ends_with("/dort_kose.tmx"):
			(n as TileMapLayer).self_modulate = YAPRAK_TON[path]
	for l: Node in root.find_children("*", "TileMapLayer", true, false):
		(l as TileMapLayer).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if TMX_PATH.ends_with("/antrenman.tmx"):
		_grow_ground(root)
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


const ANTRENMAN_PAY := Rect2i(-16, -12, 72, 48)


## Önizleme kamerası karaktere kilitli (2026-12-23): karakter alanın kenarına sıçrayınca kadrajın dışı boş kalmasın.
## Yalnız düz çimen; oynanan alan değişmez (map_profiles.gd "oyun_alani").
func _grow_ground(root: Node) -> void:
	for path: String in ["Yer/Zemin Toprak", "Yer/Zemin Çimen"]:
		var l := root.get_node(path) as TileMapLayer
		var inner: Rect2i = l.get_used_rect()
		var sid: int = l.get_cell_source_id(inner.position)
		var at: Vector2i = l.get_cell_atlas_coords(inner.position)
		for y in range(ANTRENMAN_PAY.position.y, ANTRENMAN_PAY.end.y):
			for x in range(ANTRENMAN_PAY.position.x, ANTRENMAN_PAY.end.x):
				if not inner.has_point(Vector2i(x, y)):
					l.set_cell(Vector2i(x, y), sid, at)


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
