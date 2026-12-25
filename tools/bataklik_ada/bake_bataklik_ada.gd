extends SceneTree

## BATAKLIK (bataklik_ada) bake'i (2026-12-04): res://harita/bataklik_ada.tmx (tools/bataklik_ada/gen_bataklik_ada.py --write üretir) -> YATI ->
## res://scenes/bataklik_ada_baked.tscn. Kara Bataklık bake'i (tools/bataklik/bake_bataklik.gd) + adanın EV grubu (çöl yarımadası gibi ana
## haritadan aynı yolla):
##  - "Yer/Zemin Toprak": scenes/bataklik_zemin.gdshader (Kara Bataklık'ın tabanlarıyla) + camur_dokulu: çamur = kullanıcının çamur dokusu
##    (assets/map/bataklik_ada_camur.png, tools/bataklik_ada/camur_doku.py; ton "U1 hafif umbra");
##  - "Yer/Zemin Çimen" + kıyı "Su/Su ayrıntılar 2": scenes/bataklik_ada_cimen.gdshader = ADANIN (Dört Köşe) çimen deseni "Örnek çayır"
##    bataklık tonunda ("G3 koyu zeytin"); kıyının su pikselleri bulanık su (water_fx.gd parametreleri yazar); "Yer/Leke" + "Orman parçaları/
##    Saklanma Çalılığı" da aynı malzeme (renkleri aynı palete);
##  - "Su/Su": ana haritanın scenes/su.gdshader'ı, sabit renk = profilin "su_doku"su (madde 714);
##  - "Çit/Çit": shaders/bataklik_cit.gdshader (ıslak koyu ahşap + bölgesel rastgele yosun, madde 965);
##  - ağaç / ot / çiçek katmanları + "Shader Eklenecek" grubu + "ev" grubu: ana haritanın aynı adlı düğümlerinden (materyal + görünüm);
##  - "Orman parçaları/Orman parçaları" (herkese engel) + "Orman parçaları/Sis ormanı" (yalnız oyuncuya engel, profil "ormandan_gelir"):
##    görünmez (saydam karolar, hücre sorguları çalışır).
## Kullanım: Godot --headless --path . -s tools/bataklik_ada/bake_bataklik_ada.gd   (önce yeni PNG'ler için --headless --import)

const TMX_PATH := "res://harita/bataklik_ada.tmx"
const OUT_PATH := "res://scenes/bataklik_ada_baked.tscn"
const MAIN_BAKED := "res://scenes/harita_baked.tscn"
const PROFILE_ID := "bataklik_ada"
const GROUND_SHADER := "res://scenes/bataklik_zemin.gdshader"
const GRASS_SHADER := "res://scenes/bataklik_ada_cimen.gdshader"
const MUD_TEXTURE := "res://assets/map/bataklik_ada_camur.png"
## çimen rengi: adanın "Örnek çayır" paleti -> bataklık (YIQ ton derece, doygunluk, parlaklık; çöl yarımadası madde 949 gibi). Kullanıcı
## 2026-12-04 prototipten "G3" seçti (G1 = bataklık çimeninin kendi tonu 77/0,75/1,61, G2 yosun 85/0,58/1,3).
const CIM_RENK := Vector3(92.0, 0.5, 1.08)
const FENCE_SHADER := "res://shaders/bataklik_cit.gdshader"
const CARRY_FROM_MAIN: PackedStringArray = ["Shader Eklenecek", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar",
	"Shader Eklenecek/Çalılar1", "Shader Eklenecek/Animasyonsuz çalılar", "Orman parçaları/Saklanma Çalılığı"]
const HOUSE_FROM_MAIN: PackedStringArray = ["ev", "ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1"]
const CARRY_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask"]
const HOUSE_PROPS: PackedStringArray = ["y_sort_enabled", "z_index", "z_as_relative", "texture_filter", "light_mask", "modulate", "self_modulate"]
const HIDDEN: PackedStringArray = ["Orman parçaları/Orman parçaları", "Orman parçaları/Sis ormanı"]
## Kara Bataklık zemin tabanları (bake_bataklik.gd ile aynı: aynı karolar)
const GRASS_BASE := Color8(144, 163, 71)
const MUD_BASE := Color8(124, 117, 56)


func _init() -> void:
	var creator: RefCounted = (preload("res://addons/YATI/TilemapCreator.gd") as GDScript).new()
	var root: Node = creator.create(TMX_PATH) as Node
	if root == null:
		printerr("Bataklık (ada) bake başarısız: TilemapCreator boş döndü")
		quit(1)
		return
	root.name = "Harita"
	var main_root: Node = (load(MAIN_BAKED) as PackedScene).instantiate()
	var carried := 0
	for path: String in CARRY_FROM_MAIN:
		carried += _carry(main_root.get_node_or_null(path), root.get_node_or_null(path), CARRY_PROPS)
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
	gm.set_shader_parameter("cim_taban", GRASS_BASE)
	gm.set_shader_parameter("camur_taban", MUD_BASE)
	gm.set_shader_parameter("camur_dokulu", true)
	gm.set_shader_parameter("camur_doku", load(MUD_TEXTURE))
	var mud := root.get_node_or_null("Yer/Zemin Toprak") as TileMapLayer
	if mud != null:
		mud.material = gm
		mud.use_parent_material = false
	var cm := ShaderMaterial.new()
	cm.shader = load(GRASS_SHADER)
	cm.set_shader_parameter("cim_stil", 1)
	cm.set_shader_parameter("cim_zeytin", true)
	cm.set_shader_parameter("cim_taban", GRASS_BASE)
	cm.set_shader_parameter("cim_renk_donus", CIM_RENK)
	## yosun lekeleri + saklanma çalılığı (eğrelti yatağı) da: malzemesizken ham karo = eski açık bataklık yeşili, koyu zeytin çimende soluk kare
	## yama gibi duruyordu (kullanıcı "uydur"); stil 1 bütün yeşilleri parlaklık sırasıyla aynı palete taşır (desen / gölge korunur). Çalılığın
	## malzemesini oyunda hide_brush_visual.gd (sallanma) ezer, cim_* ayarlarını buradan alır (saklanma_calilik.gdshader cim_renk_esle)
	for path: String in ["Yer/Zemin Çimen", "Su/Su ayrıntılar 2", "Yer/Leke", "Orman parçaları/Saklanma Çalılığı"]:
		var l := root.get_node_or_null(path) as TileMapLayer
		if l != null:
			l.material = cm
			l.use_parent_material = false
		else:
			printerr("UYARI: çimen katmanı yok: %s" % path)
	var water := root.get_node_or_null("Su/Su") as TileMapLayer
	if water != null:
		## madde 714: ana haritanın su shader'ı; renkler profilin "su_doku"sundan (water_fx.gd burada yüklenemez -> make_material'ın aynısı)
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
	## madde 965: bataklık çiti (ıslak koyu ahşap + bölgesel rastgele yosun; kullanıcı prototipten "E2: bölgesel" seçti)
	var fm := ShaderMaterial.new()
	fm.shader = load(FENCE_SHADER)
	for path: String in ["Çit/Çit", "Çit/Çit taşan"]:
		var fence := root.get_node_or_null(path) as TileMapLayer
		if fence == null:
			printerr("UYARI: çit katmanı yok: %s" % path)
		else:
			fence.material = fm
			fence.use_parent_material = false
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
		printerr("Bataklık (ada) bake başarısız: pack %s" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, OUT_PATH)
	if err != OK:
		printerr("Bataklık (ada) bake başarısız: kayıt %s" % err)
		quit(1)
		return
	print("Bataklık (ada) bake tamamlandı: %s (ana haritadan taşınan materyal/özellik: %d)" % [OUT_PATH, carried])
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
