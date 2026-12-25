extends SceneTree

## ÇÖL YARIMADASI bake'i (2026-12-03): res://harita/col_ada.tmx (tools/col_ada/gen_col_ada.py --write üretir) -> YATI -> res://scenes/col_ada_baked.tscn.
## Altın Kumlar bake'i (tools/col/bake_col.gd) + adanın EV grubu (tools/dort_kose/bake_dort_kose.gd gibi ana haritadan aynı yolla):
##  - "Yer/Zemin Toprak" + "Yer/Zemin Çimen" + kıyı "Su/Su ayrıntılar 2": scenes/col_zemin.gdshader;
##  - "Su/Su": ana haritanın scenes/su.gdshader'ı, sabit renk = profilin "su_doku"su (madde 714);
##  - ağaç / ot / çiçek / y-sıralı nesne katmanları + "Shader Eklenecek" grubu: ana haritanın AYNI adlı düğümlerinin materyali + görünüm
##    özellikleri; "Ağaç 1..7" ana haritanın "Ağaç 0"ınkini, "Kayalar 1..3" "Animasyonsuz çalılar"ınkini alır;
##  - "ev" grubu + dört katmanı: ana haritanın aynı yoldaki düğümlerinden (materyal + modulate dahil);
##  - "Orman parçaları/Orman parçaları" görünmez engel katmanı: visible = false.
##  - madde 945: zemin malzemesi kum_stil 1 (çapraz dalga şeritleri) + kum_taban = turuncu düz kum (karolar harita/col_ada_kum/ turuncu
##    kopyaları); aynı malzeme "Yer/Kum süsleri" + "Yer/Filiz"e de (karolarındaki düz kum pikselleri zeminle aynı şeritte, düz yama kalmasın).
##  - madde 948: "Yer/Zemin Çimen" (kıyı çimen yamaları, madde 947) = Dört Köşe ADASININ çimen malzemesi (ana haritanın "Yer/Zemin Çimen"i,
##    scenes/çimen yaprak.gdshader; stil 1 "Örnek çayır" profilin "cimen_stil"inden) + cim_taban = çöl setinin zeytin çimeni + cim_zeytin.
##  - "Çit/Çit" + "Çit/Kapı": shaders/col_cit.gdshader (madde 944: ana evin çiti çöl için kumlu kahve tonuna, yalnız ton döner).
## Kullanım: Godot --headless --path . -s tools/col_ada/bake_col_ada.gd   (önce yeni PNG'ler için --headless --import)

const TMX_PATH := "res://harita/col_ada.tmx"
const OUT_PATH := "res://scenes/col_ada_baked.tscn"
const MAIN_BAKED := "res://scenes/harita_baked.tscn"
const PROFILE_ID := "col_ada"
const GROUND_SHADER := "res://scenes/col_zemin.gdshader"
const FENCE_SHADER := "res://shaders/col_cit.gdshader"
const KUM_STIL := 1                                  ## shaders/col_desen.gdshaderinc: 1 = çapraz dalga (madde 945)
const KUM_TABAN := Color8(209, 151, 95)              ## tools/col_ada/gen_col_ada.py KUM_ACIK (turuncu düz kum)
const CIM_TABAN := Color8(175, 160, 70)              ## çöl setinin düz çimeni #afa046 (madde 948: adanın çimen shader'ının taban rengi)
## madde 949: adanın çimen rengi çöle uyarlanır (YIQ ton derece, doygunluk, parlaklık; ada tabanı #237b4b -> saman yeşili #9c9442, prototip C)
const CIM_RENK := Vector3(100.3253, 0.7866, 1.5463)
const CARRY_FROM_MAIN: PackedStringArray = ["Shader Eklenecek", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar",
	"Shader Eklenecek/Çalılar1", "Shader Eklenecek/Animasyonsuz çalılar", "Orman parçaları/Saklanma Çalılığı"]
const HOUSE_FROM_MAIN: PackedStringArray = ["ev", "ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1"]
const OBJECT_EXTRA: PackedStringArray = ["Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3"]
const CARRY_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask"]
const HOUSE_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask", "modulate", "self_modulate"]


func _init() -> void:
	var creator: RefCounted = (preload("res://addons/YATI/TilemapCreator.gd") as GDScript).new()
	var root: Node = creator.create(TMX_PATH) as Node
	if root == null:
		printerr("Çöl yarımadası bake başarısız: TilemapCreator boş döndü")
		quit(1)
		return
	root.name = "Harita"
	var main_root: Node = (load(MAIN_BAKED) as PackedScene).instantiate()
	var carried := 0
	for path: String in CARRY_FROM_MAIN:
		carried += _carry(main_root.get_node_or_null(path), root.get_node_or_null(path), CARRY_PROPS)
	for path: String in HOUSE_FROM_MAIN:
		var n := _carry(main_root.get_node_or_null(path), root.get_node_or_null(path), HOUSE_PROPS)
		if root.get_node_or_null(path) == null:
			printerr("UYARI: ev düğümü yok: %s" % path)
		carried += n
	var obj_src: Node = main_root.get_node_or_null("Shader Eklenecek/Animasyonsuz çalılar")
	for path: String in OBJECT_EXTRA:
		carried += _carry(obj_src, root.get_node_or_null(path), CARRY_PROPS)
	var tree_src: Node = main_root.get_node_or_null("Shader Eklenecek/Ağaç 0")
	var trees := root.get_node_or_null("Shader Eklenecek")
	if trees != null:
		for child in trees.get_children():
			if String(child.name).begins_with("Ağaç"):
				carried += _carry(tree_src, child, CARRY_PROPS)
	var gm := ShaderMaterial.new()
	gm.shader = load(GROUND_SHADER)
	gm.set_shader_parameter("kum_stil", KUM_STIL)
	gm.set_shader_parameter("kum_taban", KUM_TABAN)
	for path: String in ["Yer/Zemin Toprak", "Su/Su ayrıntılar 2", "Yer/Kum süsleri", "Yer/Filiz"]:
		var l := root.get_node_or_null(path) as TileMapLayer
		if l != null:
			l.material = gm
			l.use_parent_material = false
	var grass := root.get_node_or_null("Yer/Zemin Çimen") as TileMapLayer
	var grass_src := main_root.get_node_or_null("Yer/Zemin Çimen") as CanvasItem
	if grass != null and grass_src != null and grass_src.material is ShaderMaterial:
		var cm := (grass_src.material as ShaderMaterial).duplicate() as ShaderMaterial
		cm.set_shader_parameter("cim_taban", CIM_TABAN)
		cm.set_shader_parameter("cim_zeytin", true)
		cm.set_shader_parameter("cim_renk_donus", CIM_RENK)
		grass.material = cm
		grass.use_parent_material = false
		carried += 1
	else:
		printerr("UYARI: ana haritanın çimen malzemesi yok, kıyı çimeni adanın shader'ını alamadı")
	var fm := ShaderMaterial.new()
	fm.shader = load(FENCE_SHADER)
	for path: String in ["Çit/Çit", "Çit/Çit taşan", "Çit/Kapı"]:
		var l := root.get_node_or_null(path) as TileMapLayer
		if l != null:
			l.material = fm
			l.use_parent_material = false
	var water := root.get_node_or_null("Su/Su") as TileMapLayer
	if water != null:
		## madde 714: tüm sular ana haritanın su shader'ı (scenes/su.gdshader, sabit renk); renkler harita profilinin "su_doku"sundan.
		## water_fx.gd burada yüklenemez (bake _init'te, autoload'lardan önce) -> make_material'ın aynısı (bake_col.gd ile aynı)
		var prof: Dictionary = ((load("res://scripts/map_profiles.gd") as GDScript).get("PROFILES") as Dictionary)[PROFILE_ID]
		var cfg: Dictionary = prof.get("su_doku", {})
		var wm := ShaderMaterial.new()
		wm.shader = load("res://scenes/su.gdshader")
		if cfg.has("renk"):
			wm.set_shader_parameter("sabit_renk", true)
			wm.set_shader_parameter("su_rengi", cfg["renk"])
		if cfg.has("sirt"):
			wm.set_shader_parameter("sirt_renk", cfg["sirt"])
		water.material = wm
		water.use_parent_material = false
		water.modulate = Color.WHITE
		water.self_modulate = Color.WHITE
	var wall := root.get_node_or_null("Orman parçaları/Orman parçaları") as TileMapLayer
	if wall != null:
		wall.visible = false
	for l: Node in root.find_children("*", "TileMapLayer", true, false):
		(l as TileMapLayer).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	main_root.free()
	_set_owner(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	root.free()
	if err != OK:
		printerr("Çöl yarımadası bake başarısız: pack %s" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, OUT_PATH)
	if err != OK:
		printerr("Çöl yarımadası bake başarısız: kayıt %s" % err)
		quit(1)
		return
	print("Çöl yarımadası bake tamamlandı: %s (ana haritadan taşınan materyal/özellik: %d)" % [OUT_PATH, carried])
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
