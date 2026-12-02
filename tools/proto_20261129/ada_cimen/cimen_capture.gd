extends SceneTree
## DÖRT KÖŞE ADASI ÇİMEN PROTOTİPLERİ yakalaması (2026-11-29, oyuna bağlı DEĞİL): adada verilen hücrelerde çimen desenini sırayla
## ŞU AN / A / B / C / D yapıp gerçek çizici görüntüsü alır. Varyant = cimen_<V>.gdshaderinc; "çimen yaprak.gdshader" (Zemin Çimen +
## kıyı "Su ayrıntılar 2") ve "orman_parcalari_doku.gdshader" (plato tepeleri) kaynaklarında cimen_desen include satırı varyantınkiyle
## değiştirilir -> zemin ve plato aynı desende, dikişsiz. Değerler oyundaki malzemeden kopyalanır (harita rengi, kıyı toprağı ...).
## Çıktı tools/proto_20261129/ada_cimen/out/<nokta>_<varyant>.png (merkez 960x540) + _yakin (merkez 240x135, 4x).
## Gizli masaüstünde: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/proto_20261129/ada_cimen/cimen_capture.gd
## AC_NOKTALAR="ad:x,y;..." (hücre) ve AC_VARYANT="A,B" ile değiştirilebilir.

const POINTS := [["orta", Vector2i(74, 47)], ["plato_bati", Vector2i(66, 40)], ["plato_kuzey", Vector2i(84, 31)], ["guney", Vector2i(70, 55)]]
const VARIANTS := ["su_an", "tutam", "cicek", "esinti", "kenar"] ## ilk tur (A-D) için AC_VARYANT="su_an,A,B,C,D"
const DIR := "res://tools/proto_20261129/ada_cimen/"
const LAYERS := ["Yer/Zemin Çimen", "Su/Su ayrıntılar 2", "Orman parçaları/Orman parçaları 2", "Yer/Zemin Toprak"]
const INC := "#include \"res://shaders/cimen_desen.gdshaderinc\""
const TINC := "#include \"res://shaders/toprak_desen.gdshaderinc\"" ## toprak_<V>.gdshaderinc varsa o da değişir (madde 825)

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _points() -> Array:
	var spec: String = OS.get_environment("AC_NOKTALAR")
	if spec == "":
		return POINTS
	var out: Array = []
	for item: String in spec.split(";", false):
		var kv: PackedStringArray = item.split(":")
		var xy: PackedStringArray = kv[1].split(",")
		out.append([kv[0], Vector2i(int(xy[0]), int(xy[1]))])
	return out


## "sus_dolu_tutam" -> çimen "tutam"; "sus_hafif" -> "su_an"; diğerleri kendisi
## SU RENGİ prototipleri (madde 832): "su_A".."su_D" -> harita_renk.gdshaderinc hr_su_ayar (ton, doygunluk x, parlaklık x, güç) yalnız su
## katmanlarına. Çimen oyunun kendi hâli.
const SU_RENK := {
	"su_A": Vector4(0.515, 1.00, 0.85, 1.0), ## Derin Teal: çimenin teal'ine yakın, koyu camgöbeği
	"su_B": Vector4(0.600, 0.95, 0.72, 1.0), ## Gece Laciverti: daha derin, serin mavi
	"su_C": Vector4(0.500, 1.10, 1.02, 1.0), ## Turkuaz Lagün: açık, canlı turkuaz
	"su_D": Vector4(0.555, 0.60, 0.88, 1.0), ## Puslu Deniz: az doygun gri-mavi, sakin
}
const SU_KATMAN := ["Su/Su", "Su/Su ayrıntılar 2", "Su/Su ayrıntılar 3"]


func _cimen_of(v: String) -> String:
	if SU_RENK.has(v):
		return "su_an"
	if v.contains("@"): ## "ornekB2@60" -> çimen ornekB2, yeşil uyumu 0.60 (madde 827)
		return v.split("@")[0]
	if v == "golge":
		return "su_an"
	if not v.begins_with("sus_"):
		return v
	var p: PackedStringArray = v.split("_")
	return p[2] if p.size() > 2 else "su_an"


func _sus_of(v: String) -> String:
	return v.split("_")[1] if v.begins_with("sus_") else ""


func _variants() -> Array:
	var spec: String = OS.get_environment("AC_VARYANT")
	return VARIANTS if spec == "" else Array(spec.split(",", false))


## Oyundaki malzemenin shader'ını varyant include'uyla yeniden derler, tüm değerleri kopyalar.
func _variant_mat(orig: ShaderMaterial, v: String, cache: Dictionary) -> ShaderMaterial:
	if orig == null or orig.shader == null:
		return null
	var tfile: String = "%stoprak_%s.gdshaderinc" % [DIR, v]
	var has_t: bool = FileAccess.file_exists(tfile) and orig.shader.code.contains(TINC)
	if not orig.shader.code.contains(INC) and not has_t:
		return null
	var key: String = orig.shader.resource_path + "|" + v
	var sh: Shader = cache.get(key)
	if sh == null:
		sh = Shader.new()
		sh.code = orig.shader.code.replace(INC, "#include \"%scimen_%s.gdshaderinc\"" % [DIR, v])
		if has_t:
			sh.code = sh.code.replace(TINC, "#include \"%s\"" % tfile)
		cache[key] = sh
	var m := ShaderMaterial.new()
	m.shader = sh
	for u: Dictionary in orig.shader.get_shader_uniform_list():
		var n: String = u["name"]
		var val: Variant = orig.get_shader_parameter(n)
		if val != null:
			m.set_shader_parameter(n, val)
	return m


func _run() -> void:
	_out = ProjectSettings.globalize_path(DIR + "out")
	DirAccess.make_dir_recursive_absolute(_out)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_kills", 1) ## ev açılışı (koltukta oturma + iç mekan ışığı) başlamasın: house_interior.gd _intro_wanted
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(3.0)
	## Oyuncu evin İÇİNDE başlar (HouseInterior._ready -> _do_enter_house): dışarı ışınlamak yetmez, iç mekan ışığı / oturma pozu kalır.
	## Evden düzgün çık, kararma perdesi geçene kadar bekle (ilk prototip çekimi bu yüzden karanlıktı, 2026-11-29).
	var p0: Node = main.get_node("Player")
	var hi: Node = main.get_node_or_null("HouseInterior")
	if hi != null and bool(p0.get("is_indoors")):
		hi.call("_do_exit_house")
	if "intro_seat_face" in p0:
		p0.set("intro_seat_face", "")
	print("CAP iceride=%s" % str(p0.get("is_indoors")))
	await _wait(5.0)
	var atmo: Node = main.get_node_or_null("Atmosphere")
	if atmo:
		atmo.set("cycle_time", 150.0) ## öğle: gün ışığı rengi nötr
	var harita: Node = main.get_node("Harita")
	var layers: Array[TileMapLayer] = []
	var originals: Array = []
	for path: String in LAYERS:
		var l := harita.get_node_or_null(path) as TileMapLayer
		layers.append(l)
		originals.append(l.material if l != null else null)
		print("CAP katman %s: %s" % [path, (l.material as ShaderMaterial).shader.resource_path if l != null and l.material is ShaderMaterial else "-"])
	var variants: Array = _variants()
	var cache: Dictionary = {}
	var mats: Dictionary = {}
	var sus: Dictionary = {} ## yoğunluk -> süs katmanları (ada_sus/sus.gd; "sus_<yoğunluk>[_<çimen varyantı>]")
	for v: String in variants:
		var cv: String = _cimen_of(v)
		if cv != "su_an" and not mats.has(cv):
			var arr: Array = []
			for i in range(layers.size()):
				arr.append(_variant_mat(originals[i] as ShaderMaterial, cv, cache))
			mats[cv] = arr
		var sy: String = _sus_of(v)
		if sy != "" and not sus.has(sy):
			sus[sy] = load("res://tools/proto_20261129/ada_sus/sus.gd").kur(harita, sy)
	_kenar_dokusu(harita, mats.get("kenar", []))
	## "golge" varyantı (madde 822): AC_GOLGE_PNG'deki pişmiş harita gölgesi map_shadows.gd malzemesiyle zemin+su üstüne (oyunda kapalı, madde 484)
	var golge: Sprite2D = null
	if variants.has("golge"):
		var MS = load("res://scripts/map_shadows.gd")
		golge = Sprite2D.new()
		golge.texture = ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("AC_GOLGE_PNG")))
		golge.centered = false
		golge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		golge.material = MS.shadow_material()
		golge.visible = false
		harita.add_child(golge)
		var idx: int = 0
		for n: String in MS.AFTER_NODES:
			var c: Node = harita.get_node_or_null(n)
			if c != null:
				idx = maxi(idx, c.get_index() + 1)
		harita.move_child(golge, idx)
	var p: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	var sv: Node = p.get_node_or_null("ShieldVisual")
	for pt: Array in _points():
		var cell: Vector2i = pt[1]
		p.global_position = Vector2(cell.x * 16 + 8, cell.y * 16 + 8)
		p.reset_physics_interpolation()
		for e in get_nodes_in_group("enemies"):
			if is_instance_valid(e):
				(e as Node).queue_free()
		await _wait(2.0)
		if sv is CanvasItem:
			(sv as CanvasItem).visible = false
		for v: String in variants:
			for sy: String in sus:
				for kl: TileMapLayer in sus[sy]:
					kl.visible = sy == _sus_of(v)
			if golge != null:
				golge.visible = v == "golge"
			var cv: String = _cimen_of(v)
			for i in range(layers.size()):
				if layers[i] == null:
					continue
				var m: Variant = originals[i] if cv == "su_an" else mats[cv][i]
				if m != null:
					layers[i].material = m
			for sp: String in (SU_KATMAN if SU_RENK.has(v) else []): ## yalnız su varyantı yazar (oyunun kendi değeri ezilmesin, madde 829 dersi)
				var sl := harita.get_node_or_null(sp) as TileMapLayer
				if sl != null and sl.material is ShaderMaterial:
					(sl.material as ShaderMaterial).set_shader_parameter("hr_su_ayar", SU_RENK[v])
			## "@" yoksa DOKUNMA (oyunun kendi değeri kalsın; ilk sürüm "su_an"da 0 yazıp oyundaki uyumu gizliyordu - madde 829)
			if v.contains("@"):
				var uy: float = float(v.split("@")[1]) / 100.0
				for tl: Node in harita.find_children("*", "TileMapLayer", true, false):
					var tm := (tl as TileMapLayer).material as ShaderMaterial
					if tm != null:
						tm.set_shader_parameter("hr_yesil_uyum", uy)
			await _wait(0.35)
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			var mid: Image = img.get_region(Rect2i(w / 2 - 480, h / 2 - 300, 960, 540))
			mid.save_png(_out.path_join("%s_%s.png" % [pt[0], v]))
			var z: Image = img.get_region(Rect2i(w / 2 + 40, h / 2 - 120, 240, 135))
			z.resize(960, 540, Image.INTERPOLATE_NEAREST)
			z.save_png(_out.path_join("%s_%s_yakin.png" % [pt[0], v]))
			if v == "esinti": ## hareketli: yakın görüntüden 16 kare (0.25 s) -> ozet.py GIF yapar
				for k in range(16):
					await _wait(0.25)
					await RenderingServer.frame_post_draw
					var fr: Image = root.get_texture().get_image()
					var fz: Image = fr.get_region(Rect2i(fr.get_width() / 2 - 240, fr.get_height() / 2 - 135, 480, 270))
					fz.resize(960, 540, Image.INTERPOLATE_NEAREST)
					fz.save_png(_out.path_join("%s_esinti_kare%02d.png" % [pt[0], k]))
		print("CAP %s tamam" % pt[0])
	quit(0)


## "kenar" varyantı için engele yakınlık dokusu (karo başına 1 texel, 0..1): ağaç / çalı / çiçek karosu / kaya-uçurum / ev / su-kıyı /
## görünen patika (çimensiz toprak) karoları 1, 4 karoda 0'a iner. Oyuna alınırsa bu iş bake aracına taşınır.
func _kenar_dokusu(harita: Node, arr: Array) -> void:
	if arr.is_empty():
		return
	## Su ve "Orman parçaları" adanın / platonun ALTINI da kaplıyor (ilk denemede her yer kenar çıktı): engel = çimen karosu (zemin ya da
	## plato tepesi) OLMAYAN karo + üstünde süs/yapı karosu olan karo + plato tepesi olmayan uçurum karosu.
	var cim := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var plato := harita.get_node("Orman parçaları/Orman parçaları 2") as TileMapLayer
	var orman := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var engel: Dictionary = {}
	for path: String in ["Su/Su ayrıntılar 2", "Su/Su ayrıntılar 3", "Orman parçaları/Orman parçaları 3",
			"ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar",
			"Shader Eklenecek/Animasyonsuz çalılar", "Shader Eklenecek/Ağaç 0"]:
		var l := harita.get_node_or_null(path) as TileMapLayer
		if l == null:
			continue
		for c: Vector2i in l.get_used_cells():
			engel[c] = true
	var r: Rect2i = cim.get_used_rect().grow(4)
	for y in range(r.size.y):
		for x in range(r.size.x):
			var c := Vector2i(r.position.x + x, r.position.y + y)
			var ust: bool = plato.get_cell_source_id(c) != -1
			if (cim.get_cell_source_id(c) == -1 and not ust) or (orman.get_cell_source_id(c) != -1 and not ust):
				engel[c] = true
	var img := Image.create(r.size.x, r.size.y, false, Image.FORMAT_L8)
	var R: int = 4
	for y in range(r.size.y):
		for x in range(r.size.x):
			var c := Vector2i(r.position.x + x, r.position.y + y)
			var best: float = 99.0
			for dy in range(-R, R + 1):
				for dx in range(-R, R + 1):
					if engel.has(c + Vector2i(dx, dy)):
						best = minf(best, Vector2(dx, dy).length())
			img.set_pixel(x, y, Color.from_hsv(0, 0, clampf(1.0 - best / float(R), 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	for m: Variant in arr:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("ac_kenar", tex)
			(m as ShaderMaterial).set_shader_parameter("ac_kenar_koken", Vector2(r.position))
			(m as ShaderMaterial).set_shader_parameter("ac_kenar_boyut", Vector2(r.size))
	img.save_png(_out.path_join("kenar_dokusu.png"))
	print("CAP kenar dokusu %s, engel %d karo" % [str(r), engel.size()])
