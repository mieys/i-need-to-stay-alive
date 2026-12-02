extends RefCounted
## DÖRT KÖŞE ADASI SÜS SERPİŞTİRME prototipi (2026-11-29, kullanıcı: "çim assetlerini çalıları v.s de kullan haritada sadece shader
## yapmak zorunda değilsin"; oyuna bağlı DEĞİL). Haritanın KENDİ tileset sanatından küçük parçaları (damga_bul.py -> damgalar.json)
## çalışma anında yeni katmanlara serper: yaprak/ot filizi (spots_lianas), küçük çiçek kümeleri (Flowers), küçük çalı + taş (Objects).
## Kural: düz çimen karosu, engelden (ağaç/çalı/ev/kıyı/uçurum/patika) uzak değil ama üstünde değil; kenara yakın daha sık.
## Beğenilirse kalıcı hâli TMX'e (Tiled'da düzenlenebilir katman) yazılır - md5 kapısıyla.

const DIR := "res://tools/proto_20261129/ada_sus/"

## Seçilen damgalar (damgalar.png'den, tsx baş harfi + karo no)
const FILIZ := ["s502", "s516", "s518", "s520", "s536", "s542", "s537", "s554", "s569", "s567", "s584", "s595", "s609", "s633",
	"s646", "s662", "s670", "s653", "s689"]
const CICEK := ["F84", "F85", "F102", "F103", "F114", "F115", "F118", "F119", "F121", "F120", "F110", "F108", "F109", "F52", "F53",
	"F51", "F116", "F117"]
const CALI := ["O125", "O123", "O245", "O249", "O243"]
const TAS := ["O555", "O601", "O631", "O665", "O659", "O693", "O695", "O723", "O751", "O752"]

## yoğunluk: [filiz taban, filiz kenar, çiçek kümesi, çalı (kenar), taş taban, taş kenar]
const YOGUNLUK := {
	"hafif": [0.08, 0.15, 0.012, 0.0, 0.0, 0.0], ## ilk çekim 0.03/0.10/0.006: neredeyse görünmüyordu
	"dolu": [0.10, 0.25, 0.02, 0.04, 0.008, 0.02],
}

const PNG := {"F": "Flowers.png", "s": "spots_lianas.png", "O": "Objects.png"}


static func _damgalar() -> Dictionary:
	var f := FileAccess.open(DIR + "damgalar.json", FileAccess.READ)
	var arr: Array = JSON.parse_string(f.get_as_text())
	var out: Dictionary = {}
	for d: Dictionary in arr:
		out[String(d["tsx"]).left(1) + str(int(d["id"]))] = d
	return out


## tsx görseli -> haritanın TileSet'indeki kaynak no (aynı dokuyu kullanan atlas)
static func _kaynaklar(ts: TileSet) -> Dictionary:
	var out: Dictionary = {}
	for i in range(ts.get_source_count()):
		var sid: int = ts.get_source_id(i)
		var src := ts.get_source(sid) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		var p: String = src.texture.resource_path.get_file()
		for k: String in PNG:
			if p == PNG[k] and not out.has(k):
				out[k] = sid
	return out


## Engel karoları: çimen olmayan + üstünde süs/yapı olan + plato tepesi olmayan uçurum (cimen_capture.gd _kenar_dokusu ile aynı)
static func engel_karolari(harita: Node) -> Dictionary:
	var cim := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var plato := harita.get_node("Orman parçaları/Orman parçaları 2") as TileMapLayer
	var orman := harita.get_node("Orman parçaları/Orman parçaları") as TileMapLayer
	var engel: Dictionary = {}
	for path: String in ["Su/Su ayrıntılar 2", "Su/Su ayrıntılar 3", "Orman parçaları/Orman parçaları 3",
			"ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Çalılar",
			"Shader Eklenecek/Animasyonsuz çalılar", "Shader Eklenecek/Ağaç 0"]:
		var l := harita.get_node_or_null(path) as TileMapLayer
		if l != null:
			for c: Vector2i in l.get_used_cells():
				engel[c] = true
	var r: Rect2i = cim.get_used_rect().grow(4)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			var ust: bool = plato.get_cell_source_id(c) != -1
			if (cim.get_cell_source_id(c) == -1 and not ust) or (orman.get_cell_source_id(c) != -1 and not ust):
				engel[c] = true
	return engel


static func yakinlik(engel: Dictionary, c: Vector2i, R: int = 4) -> float:
	var best: float = 99.0
	for dy in range(-R, R + 1):
		for dx in range(-R, R + 1):
			if engel.has(c + Vector2i(dx, dy)):
				best = minf(best, Vector2(dx, dy).length())
	return clampf(1.0 - best / float(R), 0.0, 1.0)


## karo düz çimen mi (pikselleri cim_taban'a yakın) - map_color_grade.gd _is_flat_grass ölçüsüyle
static func _duz(layer: TileMapLayer, c: Vector2i, base: Color, cache: Dictionary) -> bool:
	var sid: int = layer.get_cell_source_id(c)
	if sid == -1:
		return false
	var ac: Vector2i = layer.get_cell_atlas_coords(c)
	var key := Vector3i(sid, ac.x, ac.y)
	if cache.has(key):
		return cache[key]
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	var img: Image = cache.get(sid)
	if img == null:
		img = src.texture.get_image()
		if img.is_compressed():
			img.decompress()
		cache[sid] = img
	var reg: Rect2i = src.get_tile_texture_region(ac)
	var ok: int = 0
	for y in range(reg.position.y, reg.end.y):
		for x in range(reg.position.x, reg.end.x):
			var p: Color = img.get_pixel(x, y)
			if p.a > 0.9 and Vector3(p.r - base.r, p.g - base.g, p.b - base.b).length() < 0.047:
				ok += 1
	var res: bool = float(ok) / float(reg.size.x * reg.size.y) >= 0.95
	cache[key] = res
	return res


static func _koy(layer: TileMapLayer, sid: int, d: Dictionary, at: Vector2i, dolu: Dictionary) -> void:
	var cols: int = int(d["cols"])
	for yy in range(int(d["h"])):
		for xx in range(int(d["w"])):
			layer.set_cell(at + Vector2i(xx, yy), sid, Vector2i(int(d["x"]) + xx, int(d["y"]) + yy))
			dolu[at + Vector2i(xx, yy)] = true


static func _yer_var(d: Dictionary, at: Vector2i, uygun: Dictionary, dolu: Dictionary, halka: int) -> bool:
	for yy in range(-halka, int(d["h"]) + halka):
		for xx in range(-halka, int(d["w"]) + halka):
			var c: Vector2i = at + Vector2i(xx, yy)
			var ic: bool = xx >= 0 and yy >= 0 and xx < int(d["w"]) and yy < int(d["h"])
			if dolu.has(c) or (ic and not uygun.has(c)):
				return false
	return true


## Süs katmanlarını kurar (görünmez başlar). Dönüş: [filiz katmanı, çiçek katmanı, çalı/taş katmanı]
static func kur(harita: Node, yogunluk: String, tohum: int = 1129) -> Array:
	var y: Array = YOGUNLUK[yogunluk]
	var dm: Dictionary = _damgalar()
	var cim := harita.get_node("Yer/Zemin Çimen") as TileMapLayer
	var plato := harita.get_node("Orman parçaları/Orman parçaları 2") as TileMapLayer
	var src: Dictionary = _kaynaklar(cim.tile_set)
	print("SUS kaynaklar %s" % str(src))
	var base: Color = Color(0.478, 0.678, 0.333)
	var gm := cim.material as ShaderMaterial
	if gm != null and gm.get_shader_parameter("cim_taban") is Color:
		base = gm.get_shader_parameter("cim_taban")
	var engel: Dictionary = engel_karolari(harita)
	var cache: Dictionary = {}
	var uygun: Dictionary = {}
	for c: Vector2i in cim.get_used_cells():
		if engel.has(c):
			continue
		var l: TileMapLayer = plato if plato.get_cell_source_id(c) != -1 else cim
		if _duz(l, c, base, cache):
			uygun[c] = yakinlik(engel, c)
	print("SUS uygun karo %d" % uygun.size())
	var katmanlar: Array = []
	for p: String in ["Orman parçaları/Orman parçaları 3", "Shader Eklenecek/Çiçekler 1", "Shader Eklenecek/Animasyonsuz çalılar"]:
		var orj := harita.get_node(p) as TileMapLayer
		var k := orj.duplicate() as TileMapLayer
		k.clear()
		k.name = "SUS_%s_%s" % [yogunluk, orj.name]
		k.collision_enabled = false
		k.visible = false
		orj.add_sibling(k)
		katmanlar.append(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var dolu: Dictionary = {}
	var hucreler: Array = uygun.keys()
	hucreler.sort()
	var n := [0, 0, 0, 0]
	# 1) çalı + taş (önce büyükler yer kapsın), 1 karo halka boşluk
	for c: Vector2i in hucreler:
		var k: float = uygun[c]
		if y[3] > 0.0 and k > 0.4 and rng.randf() < y[3] * k:
			var d: Dictionary = dm[CALI[rng.randi() % CALI.size()]]
			if _yer_var(d, c, uygun, dolu, 1):
				_koy(katmanlar[2], src["O"], d, c, dolu)
				n[2] += 1
				continue
		if rng.randf() < y[4] + y[5] * k:
			var d: Dictionary = dm[TAS[rng.randi() % TAS.size()]]
			if _yer_var(d, c, uygun, dolu, 1):
				_koy(katmanlar[2], src["O"], d, c, dolu)
				n[3] += 1
	# 2) çiçek kümeleri: aynı türden 2-4 tane, merkez çevresinde +-2 karo
	for c: Vector2i in hucreler:
		if rng.randf() >= y[2]:
			continue
		var d: Dictionary = dm[CICEK[rng.randi() % CICEK.size()]]
		for i in range(rng.randi_range(2, 4)):
			var at: Vector2i = c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
			if _yer_var(d, at, uygun, dolu, 0):
				_koy(katmanlar[1], src["F"], d, at, dolu)
				n[1] += 1
	# 3) yaprak / ot filizi: kenara yakın sık
	for c: Vector2i in hucreler:
		if rng.randf() < y[0] + y[1] * float(uygun[c]):
			var d: Dictionary = dm[FILIZ[rng.randi() % FILIZ.size()]]
			if _yer_var(d, c, uygun, dolu, 0):
				_koy(katmanlar[0], src["s"], d, c, dolu)
				n[0] += 1
	print("SUS %s: filiz %d, cicek %d, cali %d, tas %d" % [yogunluk, n[0], n[1], n[2], n[3]])
	return katmanlar
